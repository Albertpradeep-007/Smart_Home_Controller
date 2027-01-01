//------------------------------------------------------------------------------
// File        : pin_validity_test.sv
// Description : Directed tests exposing the 3 real fail_limit / lockout corner
//               case bugs in Design/rtl/rtl/pin_auth.sv and alarm_regs.sv:
//                 Corner 1: Lowering ADDR_FAIL_LIMIT below current `failed`
//                           count (pin_auth.sv uses == instead of >=).
//                 Corner 2: Back-to-back valid PIN on the 1-cycle window right
//                           after the fail_limit-th wrong PIN (disarms AND
//                           locks simultaneously because lock_start is 1 cycle
//                           late).
//                 Corner 3: Programming ADDR_LOCK (0x040) = 0 silently
//                           disables lockout (HRESP=OKAY, locked stays 0).
//------------------------------------------------------------------------------
class pin_validity_test extends base_test;

  localparam logic [31:0]  RTL_ADDR_LOCK       = 32'h0000_0040;
  localparam logic [31:0]  RTL_ADDR_FAIL_LIMIT = 32'h0000_0044;
  localparam logic [15:0]  SECRET_PIN          = 16'h1234;
  localparam logic [15:0]  WRONG_PIN           = 16'h9999;

  pin_env pin_e;

  function new(virtual ahb_if    ahb_vif,
               virtual sensor_if sensor_vif,
               virtual pin_if    pin_vif,
               virtual alarm_if  alarm_vif,
               virtual irq_if    irq_vif,
               mailbox #(bit)    tick_mb,
               pin_env           pin_e);
    super.new(ahb_vif, sensor_vif, pin_vif, alarm_vif, irq_vif, tick_mb);
    this.pin_e = pin_e;
  endfunction

  local task automatic wait_pin_drv(input int unsigned target_count);
    while (pin_e.drv.drv_count < target_count)
      @(posedge alarm_vif.sys_clk);
    repeat (3) @(posedge alarm_vif.sys_clk);
  endtask

  //----------------------------------------------------------------------------
  // Corner Case 1: fail_limit = 5 -> 4 wrong PINs (failed=4) -> lower
  // fail_limit to 3 in DISARMED -> 1 more wrong PIN (failed=5).
  // Expected: MUST lock (5 >= 3). Current RTL checks (failed == fail_limit).
  //----------------------------------------------------------------------------
  task automatic run_corner1_lower_limit();
    logic [31:0] sys_status;
    logic        resp;
    int unsigned exp_drv;

    pin_e.ref_model.reset();
    pin_e.ref_model.set_configured_pin(SECRET_PIN);
    pin_e.ref_model.lockout_threshold = 5;

    $display("------------------------------------------------------------");
    $display("[%0t] [PIN_CORNER_1] Lowering fail_limit 5->3 after 4 wrong PINs", $time);

    ahb_write(REG_PIN_CONFIG,      32'(SECRET_PIN), resp);
    ahb_write(RTL_ADDR_FAIL_LIMIT, 32'd5,           resp);
    ahb_write(RTL_ADDR_LOCK,       32'd4,           resp);

    // 4 wrong PINs in DISARMED -> failed == 4 (< 5, not locked yet)
    exp_drv = pin_e.drv.drv_count + 4;
    pin_e.gen.send_wrong_pins(SECRET_PIN, 4, 1);
    wait_pin_drv(exp_drv);
    check_eq("c1_not_locked_at_4_of_5", pin_vif.pin_ready, 1'b1);

    // Lower fail_limit to 3 while DISARMED (failed stays 4 inside RTL)
    ahb_write(RTL_ADDR_FAIL_LIMIT, 32'd3, resp);
    check_eq("c1_lower_flim_resp", resp, HRESP_OKAY);
    pin_e.ref_model.lockout_threshold = 3;

    // 5th wrong PIN -> failed jumps 4 -> 5, skipping 3!
    exp_drv = pin_e.drv.drv_count + 1;
    pin_e.gen.send_pin(WRONG_PIN, 1'b1, 1);
    wait_pin_drv(exp_drv);

    ahb_read(REG_STATUS, sys_status, resp);
    check_eq("c1_must_lock_pin_ready_0", pin_vif.pin_ready, 1'b0);
    check_eq("c1_must_lock_status_bit1", sys_status[STAT_KEYPAD_LOCK_BIT], 1'b1);
  endtask

  //----------------------------------------------------------------------------
  // Corner Case 2: fail_limit = 3, armed AWAY. Send 2 wrong PINs, then drive
  // the 3rd wrong PIN on cycle T and the VALID PIN back-to-back on cycle T+1
  // (the 1-cycle window where lock_start == 1 but locked is still 0).
  // Expected: MUST stay ARMED_AWAY and lock; must NOT disarm + lock together.
  //----------------------------------------------------------------------------
  task automatic run_corner2_back2back_valid();
    logic [31:0] sys_status;
    logic        resp;
    int unsigned exp_drv;

    pin_e.ref_model.reset();
    pin_e.ref_model.set_configured_pin(SECRET_PIN);
    pin_e.ref_model.lockout_threshold = 3;

    $display("------------------------------------------------------------");
    $display("[%0t] [PIN_CORNER_2] Back-to-back valid PIN on cycle right after 3rd wrong PIN", $time);

    ahb_write(REG_PIN_CONFIG,      32'(SECRET_PIN), resp);
    ahb_write(RTL_ADDR_FAIL_LIMIT, 32'd3,           resp);
    ahb_write(RTL_ADDR_LOCK,       32'd4,           resp);
    ahb_write(REG_EXIT_DELAY,      32'd1,           resp);

    wait_ticks(1);
    ahb_write(REG_CONTROL, 32'h0000_0002, resp); // ARM_AWAY
    wait_ticks(2);

    // First 2 wrong PINs via pin_env (failed == 2)
    exp_drv = pin_e.drv.drv_count + 2;
    pin_e.gen.send_wrong_pins(SECRET_PIN, 2, 1);
    wait_pin_drv(exp_drv);

    // Direct back-to-back cycles (pin_drv inserts 1 idle cycle between entries):
    //   Cycle T   : 3rd wrong PIN  -> failed <= 3, auth_bad_r <= 1
    //   Cycle T+1 : valid PIN      -> hits exact cycle where lock_start==1 & pin_ready==1
    @(pin_vif.drv_cb);
    pin_vif.drv_cb.pin_valid <= 1'b1;
    pin_vif.drv_cb.pin_code  <= WRONG_PIN;
    @(pin_vif.drv_cb);
    pin_vif.drv_cb.pin_valid <= 1'b1;
    pin_vif.drv_cb.pin_code  <= SECRET_PIN;
    @(pin_vif.drv_cb);
    pin_vif.drv_cb.pin_valid <= 1'b0;
    pin_vif.drv_cb.pin_code  <= '0;
    repeat (2) @(posedge alarm_vif.sys_clk);

    ahb_read(REG_STATUS, sys_status, resp);
    $display("[%0t] [PIN_CORNER_2] After T+1 valid PIN: state=%0d locked=%0b pin_ready=%0b",
             $time, sys_status[2:0], sys_status[STAT_KEYPAD_LOCK_BIT], pin_vif.pin_ready);
    check_eq("c2_locked_after_3rd_wrong",   sys_status[STAT_KEYPAD_LOCK_BIT], 1'b1);
    check_eq("c2_must_not_disarm_on_tplus1", sys_status[2:0], ST_ARMED_AWAY);
  endtask

  //----------------------------------------------------------------------------
  // Corner Case 3: Write ADDR_LOCK (0x040) = 0, then hit fail_limit = 3.
  // Expected: either ADDR_LOCK=0 is rejected (HRESP=ERROR), or lockout still
  // activates (locked=1, pin_ready=0). Current RTL accepts 0 & never locks.
  //----------------------------------------------------------------------------
  task automatic run_corner3_zero_lock_cfg();
    logic [31:0] sys_status;
    logic        resp;
    int unsigned exp_drv;

    pin_e.ref_model.reset();
    pin_e.ref_model.set_configured_pin(SECRET_PIN);
    pin_e.ref_model.lockout_threshold = 3;

    $display("------------------------------------------------------------");
    $display("[%0t] [PIN_CORNER_3] ADDR_LOCK = 0 disables lockout", $time);

    ahb_write(REG_PIN_CONFIG,      32'(SECRET_PIN), resp);
    ahb_write(RTL_ADDR_FAIL_LIMIT, 32'd3,           resp);
    ahb_write(RTL_ADDR_LOCK,       32'd0,           resp);
    check_eq("c3_zero_lock_must_error", resp, HRESP_ERROR);

    // Hit fail_limit = 3 wrong PINs via pin_env
    exp_drv = pin_e.drv.drv_count + 3;
    pin_e.gen.send_wrong_pins(SECRET_PIN, 3, 1);
    wait_pin_drv(exp_drv);

    ahb_read(REG_STATUS, sys_status, resp);
    check_eq("c3_must_lock_pin_ready_0", pin_vif.pin_ready, 1'b0);
    check_eq("c3_must_lock_status_bit1", sys_status[STAT_KEYPAD_LOCK_BIT], 1'b1);
  endtask

endclass : pin_validity_test
