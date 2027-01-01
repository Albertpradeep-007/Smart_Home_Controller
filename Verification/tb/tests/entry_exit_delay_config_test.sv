//------------------------------------------------------------------------------
// File        : entry_exit_delay_config_test.sv
// Description : Randomized exit-delay boundary test:
//                 1. Program exit delay with a random value.
//                 2. Read exit delay back from the DUT.
//                 3. Randomize sensor trigger offset in [-2 : +2] ticks
//                    around the read-back exit delay.
//                 4. Arm AWAY and pulse a MOTION zone at (rd_exit_delay + offset).
//                 5. Check whether the alarm triggered as expected:
//                      offset <  0  -> alarm_active must stay 0
//                      offset >= 0  -> alarm_active must become 1
//------------------------------------------------------------------------------
class exit_delay_cfg;
  rand int unsigned exit_delay;
  rand int          offset;
  rand int unsigned zone;

  // Keep values small so simulations finish fast while allowing -2..+2 ticks.
  constraint c_exit_delay { exit_delay inside {[5:12]}; }
  constraint c_offset     { offset     inside {[-2:2]}; }
  constraint c_zone       { zone       inside {[0:NUM_ZONES-1]}; }
endclass : exit_delay_cfg


class entry_delay_cfg;
  rand int unsigned          entry_delay;
  rand int                   offset;
  rand int unsigned          zone;
  rand logic [PIN_WIDTH-1:0] pin;

  constraint c_entry_delay { entry_delay inside {[5:12]}; }
  constraint c_offset      { offset      inside {[-2:2]}; }
  constraint c_zone        { zone        inside {[0:NUM_ZONES-1]}; }
  constraint c_pin         { pin         != '0; }
endclass : entry_delay_cfg


class entry_exit_delay_config_test extends base_test;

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
    exit_delay_cfg cfg;
    logic [31:0]   rd_exit_delay;
    logic [31:0]   alarm_status;
    logic          resp;
    int unsigned   trigger_tick;
    bit            exp_alarm;

    cfg = new();
    if (!cfg.randomize())
      $fatal(1, "[EXIT_DELAY_RAND] Randomization failed at iter=%0d", iter);

    // 1. Program exit delay with a random value
    ahb_write(REG_EXIT_DELAY, cfg.exit_delay, resp);
    check_eq($sformatf("iter%0d_wr_exit_resp", iter), resp, HRESP_OKAY);

    // 2. Read exit delay back from the DUT
    ahb_read(REG_EXIT_DELAY, rd_exit_delay, resp);
    check_eq($sformatf("iter%0d_rd_exit_resp", iter), resp, HRESP_OKAY);
    check_eq($sformatf("iter%0d_rd_exit_val",  iter), rd_exit_delay, cfg.exit_delay);

    // 3. Configure random zone as MOTION (immediate alarm once armed) & enable
    ahb_write(RTL_ADDR_ZONE_TYPE + 32'(4 * cfg.zone), ZONE_MOTION, resp);
    check_eq($sformatf("iter%0d_wr_ztype_resp", iter), resp, HRESP_OKAY);
    ahb_write(REG_ZONE_ENABLE, (32'h1 << cfg.zone), resp);
    check_eq($sformatf("iter%0d_wr_zen_resp", iter), resp, HRESP_OKAY);

    // Based on the read-back exit delay, compute trigger tick in [-2 : +2]
    trigger_tick = int'(rd_exit_delay) + cfg.offset;
    exp_alarm    = (cfg.offset >= 0);

    $display("------------------------------------------------------------");
    $display("[%0t] [EXIT_DELAY_RAND] iter=%0d zone=%0d rd_exit=%0d offset=%0d trigger_tick=%0d exp_alarm=%0b",
             $time, iter, cfg.zone, rd_exit_delay, cfg.offset, trigger_tick, exp_alarm);

    // 4. Align right after a tick so 0 ticks elapse during the ARM_AWAY write
    wait_ticks(1);
    ahb_write(REG_CONTROL, 32'h0000_0002, resp); // ARM_AWAY
    check_eq($sformatf("iter%0d_arm_away_resp", iter), resp, HRESP_OKAY);

    // Wait until (rd_exit_delay + offset) ticks after arming, then pulse sensor
    wait_ticks(trigger_tick);
    $display("[%0t] [EXIT_DELAY_RAND] iter=%0d pulsing sensor zone=%0d", $time, iter, cfg.zone);
    pulse_sensor(cfg.zone, DEBOUNCE_CYCLES + 2);

    // 5. Wait past exit delay (+ margin) so any alarm latches and check result
    if (cfg.offset < 0)
      wait_ticks((-cfg.offset) + 2);
    else
      wait_ticks(2);

    check_eq($sformatf("iter%0d_alarm_active(off=%0d)", iter, cfg.offset),
             alarm_vif.alarm_active, exp_alarm);

    // Cross-check REG_ALARM_STATUS bit 10 (alarm_active in RTL alarm_regs.sv)
    ahb_read(REG_ALARM_STATUS, alarm_status, resp);
    check_eq($sformatf("iter%0d_alm_stat_resp", iter), resp, HRESP_OKAY);
    check_eq($sformatf("iter%0d_alm_stat_active(off=%0d)", iter, cfg.offset),
             alarm_status[10], exp_alarm);
  endtask

  //----------------------------------------------------------------------------
  // Randomized entry-delay boundary test:
  //   1. Program REG_ENTRY_DELAY (and random PIN) and read back from the DUT.
  //   2. Arm AWAY (exit_delay=1 tick) and trigger an ENTRY zone.
  //   3. Randomize offset in [-2 : +2] ticks around the read-back entry delay:
  //        offset <  0  -> submit valid PIN before expiry -> must stay DISARMED
  //        offset >= 0  -> at/after expiry (no PIN yet)   -> ALARM must trigger
  //----------------------------------------------------------------------------
  task automatic run_entry_once(input int unsigned iter);
    entry_delay_cfg cfg;
    logic [31:0]    rd_entry_delay;
    logic [31:0]    alarm_status;
    logic [31:0]    sys_status;
    logic           resp;
    int unsigned    check_tick;
    bit             exp_alarm;

    cfg = new();
    if (!cfg.randomize())
      $fatal(1, "[ENTRY_DELAY_RAND] Randomization failed at iter=%0d", iter);

    // 1. Program random entry delay & PIN, then read entry delay back from DUT
    ahb_write(REG_ENTRY_DELAY, cfg.entry_delay, resp);
    check_eq($sformatf("entry_iter%0d_wr_entry_resp", iter), resp, HRESP_OKAY);

    ahb_read(REG_ENTRY_DELAY, rd_entry_delay, resp);
    check_eq($sformatf("entry_iter%0d_rd_entry_resp", iter), resp, HRESP_OKAY);
    check_eq($sformatf("entry_iter%0d_rd_entry_val",  iter), rd_entry_delay, cfg.entry_delay);

    ahb_write(REG_PIN_CONFIG, 32'(cfg.pin), resp);
    check_eq($sformatf("entry_iter%0d_wr_pin_resp", iter), resp, HRESP_OKAY);

    // Fast exit delay (1 tick) so DUT reaches ARMED_AWAY quickly
    ahb_write(REG_EXIT_DELAY, 32'd1, resp);
    check_eq($sformatf("entry_iter%0d_wr_exit_resp", iter), resp, HRESP_OKAY);

    // 2. Configure random zone as ENTRY & enable it
    ahb_write(RTL_ADDR_ZONE_TYPE + 32'(4 * cfg.zone), ZONE_ENTRY, resp);
    check_eq($sformatf("entry_iter%0d_wr_ztype_resp", iter), resp, HRESP_OKAY);
    ahb_write(REG_ZONE_ENABLE, (32'h1 << cfg.zone), resp);
    check_eq($sformatf("entry_iter%0d_wr_zen_resp", iter), resp, HRESP_OKAY);

    // Arm AWAY and wait until ARMED_AWAY
    wait_ticks(1);
    ahb_write(REG_CONTROL, 32'h0000_0002, resp);
    check_eq($sformatf("entry_iter%0d_arm_away_resp", iter), resp, HRESP_OKAY);
    wait_ticks(2);

    check_tick = int'(rd_entry_delay) + cfg.offset;
    exp_alarm  = (cfg.offset >= 0);

    $display("------------------------------------------------------------");
    $display("[%0t] [ENTRY_DELAY_RAND] iter=%0d zone=%0d pin=0x%04h rd_entry=%0d offset=%0d check_tick=%0d exp_alarm=%0b",
             $time, iter, cfg.zone, cfg.pin, rd_entry_delay, cfg.offset, check_tick, exp_alarm);

    // 3. Align right after a tick, then pulse ENTRY zone to start entry delay
    wait_ticks(1);
    pulse_sensor(cfg.zone, DEBOUNCE_CYCLES + 2);

    // 4. Wait (rd_entry_delay + offset) ticks, plus 1 sys_clk for FF update
    wait_ticks(check_tick);
    @(posedge alarm_vif.sys_clk);

    if (cfg.offset < 0) begin
      // Before expiry: valid PIN must disarm cleanly with no alarm
      send_pin(cfg.pin);
      wait_ticks((-cfg.offset) + 2);

      check_eq($sformatf("entry_iter%0d_alarm_active(off=%0d)", iter, cfg.offset),
               alarm_vif.alarm_active, 1'b0);

      ahb_read(REG_STATUS, sys_status, resp);
      check_eq($sformatf("entry_iter%0d_status_resp", iter), resp, HRESP_OKAY);
      check_eq($sformatf("entry_iter%0d_disarmed_state(off=%0d)", iter, cfg.offset),
               sys_status[2:0], ST_DISARMED);
    end else begin
      // At or after expiry: alarm must have triggered with RSN_ENTRY_TIMEOUT
      check_eq($sformatf("entry_iter%0d_alarm_active(off=%0d)", iter, cfg.offset),
               alarm_vif.alarm_active, 1'b1);

      ahb_read(REG_ALARM_STATUS, alarm_status, resp);
      check_eq($sformatf("entry_iter%0d_alm_stat_resp", iter), resp, HRESP_OKAY);
      check_eq($sformatf("entry_iter%0d_alm_stat_active(off=%0d)", iter, cfg.offset),
               alarm_status[10], 1'b1);
      check_eq($sformatf("entry_iter%0d_alm_reason(off=%0d)", iter, cfg.offset),
               alarm_status[2:0], RSN_ENTRY_TIMEOUT);
      check_eq($sformatf("entry_iter%0d_alm_zone(off=%0d)", iter, cfg.offset),
               alarm_status[7:3], 5'(cfg.zone));
    end
  endtask

endclass : entry_exit_delay_config_test
