//------------------------------------------------------------------------------
// File        : sensor_zone_rand_test.sv
// Description : Randomized sensor_in test across zone_manager types/controls:
//                 - Randomizes zone (0..NUM_ZONES-1), zone_type (UNUSED, ENTRY,
//                   PERIMETER, MOTION, FIRE, PANIC), enabled, bypass, and
//                   armed vs disarmed state.
//                 - Checks bypass rejection for FIRE/PANIC (HRESP=ERROR).
//                 - Pulses sensor_in[zone] and verifies fire_alarm, panic_alarm,
//                   alarm_active, siren, strobe, and REG_ALARM_STATUS bitfields
//                   ([2:0]reason [7:3]zone [8]fire [9]panic [10]alarm_active).
//               NOTE: In RTL zone_manager.sv(18), bypass masks perim_open (arm
//                     fault) but NOT perim_active, so an armed PERIMETER zone
//                     still triggers ALARM even when bypassed.
//------------------------------------------------------------------------------
class sensor_zone_cfg;
  rand int unsigned zone;
  rand zone_type_e  ztype;
  rand bit          enabled;
  rand bit          bypass;
  rand bit          armed;

  constraint c_zone { zone inside {[0:NUM_ZONES-1]}; }
  constraint c_type {
    ztype dist {
      ZONE_FIRE      := 25,
      ZONE_PANIC     := 25,
      ZONE_PERIMETER := 15,
      ZONE_MOTION    := 15,
      ZONE_ENTRY     := 10,
      ZONE_UNUSED    := 10
    };
  }
  constraint c_en { enabled dist {1'b1 := 80, 1'b0 := 20}; }
endclass : sensor_zone_cfg


class sensor_zone_rand_test extends base_test;

  // RTL zone-type base address (Design/rtl/rtl/alarm_pkg.sv: ADDR_ZONE_TYPE = 'h100)
  localparam logic [31:0] RTL_ADDR_ZONE_TYPE = 32'h0000_0100;

  function new(virtual ahb_if    ahb_vif,
               virtual sensor_if sensor_vif,
               virtual pin_if    pin_vif,
               virtual alarm_if  alarm_vif,
               virtual irq_if    irq_vif,
               mailbox #(bit)    tick_mb);
    super.new(ahb_vif, sensor_vif, pin_vif, alarm_vif, irq_vif, tick_mb);
  endfunction

  task automatic run_once(input int unsigned iter);
    sensor_zone_cfg cfg;
    logic [31:0]    alarm_status;
    logic [31:0]    sys_status;
    logic           resp;
    logic           exp_bypass_resp;
    bit             exp_fire, exp_panic, exp_alarm;
    alarm_reason_e  exp_reason;
    logic [4:0]     exp_zone;

    cfg = new();
    if (!cfg.randomize())
      $fatal(1, "[SENSOR_ZONE_RAND] Randomization failed at iter=%0d", iter);

    // 1. Configure random zone type, enable mask, bypass mask, and short delays
    ahb_write(RTL_ADDR_ZONE_TYPE + 32'(4 * cfg.zone), 32'(cfg.ztype), resp);
    check_eq($sformatf("iter%0d_ztype_resp", iter), resp, HRESP_OKAY);

    ahb_write(REG_ZONE_ENABLE, cfg.enabled ? (32'h1 << cfg.zone) : 32'h0, resp);
    check_eq($sformatf("iter%0d_zen_resp", iter), resp, HRESP_OKAY);

    // RTL alarm_regs.sv rejects bypassing FIRE or PANIC with HRESP=ERROR
    exp_bypass_resp = (cfg.bypass && (cfg.ztype == ZONE_FIRE || cfg.ztype == ZONE_PANIC))
                      ? HRESP_ERROR : HRESP_OKAY;
    ahb_write(REG_ZONE_BYPASS, cfg.bypass ? (32'h1 << cfg.zone) : 32'h0, resp);
    check_eq($sformatf("iter%0d_byp_resp(%s)", iter, cfg.ztype.name()), resp, exp_bypass_resp);

    // Fast exit delay (1 tick) and entry delay > check window (5 ticks)
    ahb_write(REG_EXIT_DELAY,  32'd1, resp);
    check_eq($sformatf("iter%0d_exit_resp", iter), resp, HRESP_OKAY);
    ahb_write(REG_ENTRY_DELAY, 32'd5, resp);
    check_eq($sformatf("iter%0d_entry_resp", iter), resp, HRESP_OKAY);

    // 2. Optionally arm AWAY and wait until ARMED_AWAY is reached
    if (cfg.armed) begin
      wait_ticks(1);
      ahb_write(REG_CONTROL, 32'h0000_0002, resp); // ARM_AWAY
      check_eq($sformatf("iter%0d_arm_resp", iter), resp, HRESP_OKAY);
      wait_ticks(2);
    end

    // 3. Compute expected outputs matching zone_manager + alarm_fsm + alarm_priority
    exp_fire   = 1'b0;
    exp_panic  = 1'b0;
    exp_alarm  = 1'b0;
    exp_reason = RSN_NONE;
    exp_zone   = 5'd0;

    if (cfg.enabled) begin
      case (cfg.ztype)
        ZONE_FIRE: begin
          // FIRE triggers immediately in ANY state (ignores bypass)
          exp_fire   = 1'b1;
          exp_alarm  = 1'b1;
          exp_reason = RSN_FIRE;
          exp_zone   = 5'(cfg.zone);
        end
        ZONE_PANIC: begin
          // PANIC triggers immediately in ANY state (ignores bypass)
          exp_panic  = 1'b1;
          exp_alarm  = 1'b1;
          exp_reason = RSN_PANIC;
          exp_zone   = 5'(cfg.zone);
        end
        ZONE_PERIMETER: begin
          // Per zone_manager.sv(18), bypass clears perim_open, not perim_active
          if (cfg.armed) begin
            exp_alarm  = 1'b1;
            exp_reason = RSN_PERIMETER;
            exp_zone   = 5'(cfg.zone);
          end
        end
        ZONE_MOTION: begin
          if (cfg.armed && !cfg.bypass) begin
            exp_alarm  = 1'b1;
            exp_reason = RSN_MOTION;
            exp_zone   = 5'(cfg.zone);
          end
        end
        default: ; // UNUSED or ENTRY (entry stays in ENTRY_DELAY during 2-tick window)
      endcase
    end

    $display("------------------------------------------------------------");
    $display("[%0t] [SENSOR_ZONE_RAND] iter=%0d zone=%0d type=%s en=%0b byp=%0b armed=%0b -> exp(fire=%0b panic=%0b alarm=%0b rsn=%s)",
             $time, iter, cfg.zone, cfg.ztype.name(), cfg.enabled, cfg.bypass, cfg.armed,
             exp_fire, exp_panic, exp_alarm, exp_reason.name());

    // 4. Drive qualified pulse on sensor_in[cfg.zone] and wait for CDC + FSM latch
    pulse_sensor(cfg.zone, DEBOUNCE_CYCLES + 2);
    wait_ticks(2);

    // 5. Check top-level alarm output pins
    check_eq($sformatf("iter%0d_fire_pin",   iter), alarm_vif.fire_alarm,   exp_fire);
    check_eq($sformatf("iter%0d_panic_pin",  iter), alarm_vif.panic_alarm,  exp_panic);
    check_eq($sformatf("iter%0d_alarm_pin",  iter), alarm_vif.alarm_active, exp_alarm);
    check_eq($sformatf("iter%0d_siren_pin",  iter), alarm_vif.siren,        exp_alarm);
    check_eq($sformatf("iter%0d_strobe_pin", iter), alarm_vif.strobe,       exp_alarm);

    // 6. Check REG_ALARM_STATUS (0x028): [2:0]reason [7:3]zone [8]fire [9]panic [10]alarm_active
    ahb_read(REG_ALARM_STATUS, alarm_status, resp);
    check_eq($sformatf("iter%0d_alm_stat_resp", iter), resp, HRESP_OKAY);
    check_eq($sformatf("iter%0d_alm_reason",    iter), alarm_status[2:0],  exp_reason);
    check_eq($sformatf("iter%0d_alm_zone",      iter), alarm_status[7:3],  exp_zone);
    check_eq($sformatf("iter%0d_alm_fire",      iter), alarm_status[8],    exp_fire);
    check_eq($sformatf("iter%0d_alm_panic",     iter), alarm_status[9],    exp_panic);
    check_eq($sformatf("iter%0d_alm_active",    iter), alarm_status[10],   exp_alarm);

    // Extra check for active non-bypassed ENTRY zone when armed: enters ST_ENTRY_DELAY
    if (cfg.enabled && cfg.armed && !cfg.bypass && cfg.ztype == ZONE_ENTRY) begin
      ahb_read(REG_STATUS, sys_status, resp);
      check_eq($sformatf("iter%0d_status_resp", iter), resp, HRESP_OKAY);
      check_eq($sformatf("iter%0d_entry_state", iter), sys_status[2:0], ST_ENTRY_DELAY);
    end
  endtask

  //----------------------------------------------------------------------------
  // SEN_07: Bypassed PERIMETER zone must NOT trigger an alarm when armed.
  //   Exposes RTL bug in Design/rtl/rtl/zone_manager.sv (L17-19):
  //     bypass_mask masks perim_open (arm fault) but NOT perim_active!
  //----------------------------------------------------------------------------
  task automatic run_sen07_bypassed_perimeter(input int unsigned zone = 1);
    logic [31:0] rd_val;
    logic [31:0] alarm_status;
    logic [31:0] sys_status;
    logic        resp;

    $display("------------------------------------------------------------");
    $display("[%0t] [SEN_07] Bypassed PERIMETER zone=%0d must NOT trigger alarm", $time, zone);

    // 1. Configure zone as PERIMETER, enabled, and BYPASSED
    ahb_write(RTL_ADDR_ZONE_TYPE + 32'(4 * zone), 32'(ZONE_PERIMETER), resp);
    check_eq("sen07_wr_ztype_resp", resp, HRESP_OKAY);

    ahb_write(REG_ZONE_ENABLE, (32'h1 << zone), resp);
    check_eq("sen07_wr_zen_resp", resp, HRESP_OKAY);

    ahb_write(REG_ZONE_BYPASS, (32'h1 << zone), resp);
    check_eq("sen07_wr_byp_resp", resp, HRESP_OKAY);

    ahb_read(REG_ZONE_BYPASS, rd_val, resp);
    check_eq("sen07_rd_byp_resp", resp, HRESP_OKAY);
    check_eq("sen07_rd_byp_val",  rd_val, (32'h1 << zone));

    // 2. Fast exit delay and arm AWAY (confirm clean arming with no fault)
    ahb_write(REG_EXIT_DELAY, 32'd1, resp);
    check_eq("sen07_wr_exit_resp", resp, HRESP_OKAY);

    wait_ticks(1);
    ahb_write(REG_CONTROL, 32'h0000_0002, resp); // ARM_AWAY
    check_eq("sen07_arm_away_resp", resp, HRESP_OKAY);
    wait_ticks(2);

    ahb_read(REG_STATUS, sys_status, resp);
    check_eq("sen07_stat_armed_resp", resp, HRESP_OKAY);
    check_eq("sen07_armed_away_state", sys_status[2:0], ST_ARMED_AWAY);

    // 3. Trigger the bypassed PERIMETER sensor
    $display("[%0t] [SEN_07] Pulsing bypassed PERIMETER sensor_in[%0d]", $time, zone);
    pulse_sensor(zone, DEBOUNCE_CYCLES + 2);
    wait_ticks(2);

    // 4. Spec expectation: bypassed zone must stay silent and remain ARMED_AWAY
    check_eq("sen07_alarm_pin_must_be_0",  alarm_vif.alarm_active, 1'b0);
    check_eq("sen07_siren_pin_must_be_0",  alarm_vif.siren,        1'b0);
    check_eq("sen07_strobe_pin_must_be_0", alarm_vif.strobe,       1'b0);

    ahb_read(REG_ALARM_STATUS, alarm_status, resp);
    check_eq("sen07_alm_stat_resp", resp, HRESP_OKAY);
    check_eq("sen07_alm_stat_active_0", alarm_status[10], 1'b0);

    ahb_read(REG_STATUS, sys_status, resp);
    check_eq("sen07_stat_post_resp", resp, HRESP_OKAY);
    check_eq("sen07_must_stay_armed_away", sys_status[2:0], ST_ARMED_AWAY);
  endtask

  //----------------------------------------------------------------------------
  // FSM_07: MOTION zone must NOT trigger an alarm in ARMED_STAY mode.
  //   Exposes RTL bug in Design/rtl/rtl/zone_manager.sv (L20-21):
  //     away_mode is never checked, so motion_active fires in ARMED_STAY too!
  //----------------------------------------------------------------------------
  task automatic run_fsm07_motion_in_stay(input int unsigned zone = 2);
    logic [31:0] alarm_status;
    logic [31:0] sys_status;
    logic        resp;

    $display("------------------------------------------------------------");
    $display("[%0t] [FSM_07] MOTION zone=%0d must NOT trigger alarm in ARMED_STAY", $time, zone);

    // 1. Configure zone as MOTION, enabled, NOT bypassed
    ahb_write(RTL_ADDR_ZONE_TYPE + 32'(4 * zone), 32'(ZONE_MOTION), resp);
    check_eq("fsm07_wr_ztype_resp", resp, HRESP_OKAY);

    ahb_write(REG_ZONE_ENABLE, (32'h1 << zone), resp);
    check_eq("fsm07_wr_zen_resp", resp, HRESP_OKAY);

    ahb_write(REG_ZONE_BYPASS, 32'h0, resp);
    check_eq("fsm07_wr_byp_resp", resp, HRESP_OKAY);

    // 2. Fast exit delay and arm STAY (REG_CONTROL bit 0)
    ahb_write(REG_EXIT_DELAY, 32'd1, resp);
    check_eq("fsm07_wr_exit_resp", resp, HRESP_OKAY);

    wait_ticks(1);
    ahb_write(REG_CONTROL, 32'h0000_0001, resp); // ARM_STAY
    check_eq("fsm07_arm_stay_resp", resp, HRESP_OKAY);
    wait_ticks(2);

    ahb_read(REG_STATUS, sys_status, resp);
    check_eq("fsm07_stat_armed_resp", resp, HRESP_OKAY);
    check_eq("fsm07_armed_stay_state", sys_status[2:0], ST_ARMED_STAY);

    // 3. Trigger the MOTION sensor while in ARMED_STAY
    $display("[%0t] [FSM_07] Pulsing MOTION sensor_in[%0d] in ARMED_STAY", $time, zone);
    pulse_sensor(zone, DEBOUNCE_CYCLES + 2);
    wait_ticks(2);

    // 4. Spec expectation: MOTION ignored in ARMED_STAY
    check_eq("fsm07_alarm_pin_must_be_0",  alarm_vif.alarm_active, 1'b0);
    check_eq("fsm07_siren_pin_must_be_0",  alarm_vif.siren,        1'b0);
    check_eq("fsm07_strobe_pin_must_be_0", alarm_vif.strobe,       1'b0);

    ahb_read(REG_ALARM_STATUS, alarm_status, resp);
    check_eq("fsm07_alm_stat_resp", resp, HRESP_OKAY);
    check_eq("fsm07_alm_stat_active_0", alarm_status[10], 1'b0);

    ahb_read(REG_STATUS, sys_status, resp);
    check_eq("fsm07_stat_post_resp", resp, HRESP_OKAY);
    check_eq("fsm07_must_stay_armed_stay", sys_status[2:0], ST_ARMED_STAY);
  endtask

endclass : sensor_zone_rand_test
