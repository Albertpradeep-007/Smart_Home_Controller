`timescale 1ns/1ps

module tb_top;

  import shac_defs_pkg::*;
  import pin_env_pkg::*;
  import shac_tests_pkg::*;

  // Edit here to change the default test & iterations (overridable via +TEST= / +NUM_ITERS=)
  // Options: "ALL" | "EXIT_DELAY" | "ENTRY_DELAY" | "SENSOR_ZONE" | "PIN_VALID" | "SEN_07" | "FSM_07" | "TOGGLE_BUG"
  // You can also combine any tests with commas, e.g. "ENTRY_DELAY,EXIT_DELAY"
  localparam string       DEFAULT_TEST      = "ALL";
  localparam int unsigned DEFAULT_NUM_ITERS = 20;

  // Sim-only clock frequency so 1 timer tick = 100 sys_clk cycles (2 us)
  // while remaining >> sensor debounce + CDC latency (~0.6 us).
  localparam int SIM_SYS_CLK_FREQ_HZ = 100_000;

  //============================================================================
  // 1. Clocks & Active-Low Resets
  //============================================================================
  logic sensor_clk     = 1'b0;
  logic sys_clk        = 1'b0;
  logic HCLK           = 1'b0;

  logic sensor_reset_n = 1'b0;
  logic sys_reset_n    = 1'b0;
  logic HRESETn        = 1'b0;

  always #20 sensor_clk = ~sensor_clk;  // 25 MHz
  always #10 sys_clk    = ~sys_clk;     // 50 MHz
  always #5  HCLK       = ~HCLK;        // 100 MHz

  //============================================================================
  // 2. Interfaces
  //============================================================================
  ahb_if    ahb_intf    (.HCLK(HCLK),             .HRESETn(HRESETn));
  sensor_if #(.NUM_ZONES(NUM_ZONES))
            sensor_intf (.sensor_clk(sensor_clk), .sensor_reset_n(sensor_reset_n));
  pin_if    #(.PIN_WIDTH(PIN_WIDTH))
            pin_intf    (.sys_clk(sys_clk),       .sys_reset_n(sys_reset_n));
  alarm_if  alarm_intf  (.sys_clk(sys_clk),       .sys_reset_n(sys_reset_n));
  irq_if    irq_intf    (.HCLK(HCLK),             .HRESETn(HRESETn));

  //============================================================================
  // 3. DUT Instantiation (Design/rtl/rtl/home_alarm_top.sv)
  //============================================================================
  home_alarm_top #(
    .NUM_ZONES        (NUM_ZONES),
    .PIN_WIDTH        (PIN_WIDTH),
    .TIMER_WIDTH      (TIMER_WIDTH),
    .EVENT_WIDTH      (EVENT_WIDTH),
    .EVENT_FIFO_DEPTH (EVENT_FIFO_DEPTH),
    .SYNC_STAGES      (SYNC_STAGES),
    .DEBOUNCE_CYCLES  (DEBOUNCE_CYCLES),
    .SYS_CLK_FREQ_HZ  (SIM_SYS_CLK_FREQ_HZ),
    .TIMER_TICK_HZ    (TIMER_TICK_HZ)
  ) dut (
    // Clocks & resets
    .sensor_clk     (sensor_clk),
    .sensor_reset_n (sensor_reset_n),
    .sys_clk        (sys_clk),
    .sys_reset_n    (sys_reset_n),
    .HCLK           (HCLK),
    .HRESETn        (HRESETn),

    // Physical sensors
    .sensor_in      (sensor_intf.sensor_in),

    // Keypad / PIN
    .pin_valid      (pin_intf.pin_valid),
    .pin_code       (pin_intf.pin_code),
    .pin_ready      (pin_intf.pin_ready),

    // AHB-Lite slave
    .HSEL           (ahb_intf.HSEL),
    .HADDR          (ahb_intf.HADDR),
    .HTRANS         (ahb_intf.HTRANS),
    .HWRITE         (ahb_intf.HWRITE),
    .HSIZE          (ahb_intf.HSIZE),
    .HBURST         (ahb_intf.HBURST),
    .HPROT          (ahb_intf.HPROT),
    .HMASTLOCK      (ahb_intf.HMASTLOCK),
    .HWDATA         (ahb_intf.HWDATA),
    .HREADY         (ahb_intf.HREADY),
    .HRDATA         (ahb_intf.HRDATA),
    .HREADYOUT      (ahb_intf.HREADYOUT),
    .HRESP          (ahb_intf.HRESP),

    // Alarm outputs
    .siren          (alarm_intf.siren),
    .strobe         (alarm_intf.strobe),
    .alarm_active   (alarm_intf.alarm_active),
    .fire_alarm     (alarm_intf.fire_alarm),
    .panic_alarm    (alarm_intf.panic_alarm),

    // Interrupt
    .irq            (irq_intf.irq)
  );

  //============================================================================
  // 4. Safe Defaults & Reset Sequence
  //============================================================================
  task automatic init_inputs();
    sensor_intf.sensor_in = '0;

    pin_intf.pin_valid    = 1'b0;
    pin_intf.pin_code     = '0;

    ahb_intf.HSEL         = 1'b0;
    ahb_intf.HADDR        = 32'h0;
    ahb_intf.HTRANS       = HTRANS_IDLE;
    ahb_intf.HWRITE       = 1'b0;
    ahb_intf.HSIZE        = HSIZE_WORD;
    ahb_intf.HBURST       = HBURST_SINGLE;
    ahb_intf.HPROT        = 4'b0011;
    ahb_intf.HMASTLOCK    = 1'b0;
    ahb_intf.HWDATA       = 32'h0;
    ahb_intf.HREADY       = 1'b1;
  endtask

  task automatic apply_reset();
    sensor_reset_n = 1'b0;
    sys_reset_n    = 1'b0;
    HRESETn        = 1'b0;
    init_inputs();

    repeat (5) @(posedge sensor_clk);
    sensor_reset_n = 1'b1;
    @(posedge sys_clk);
    sys_reset_n    = 1'b1;
    @(posedge HCLK);
    HRESETn        = 1'b1;

    // Wait for internal reset_sync pipelines in all 3 clock domains to release
    repeat (SYNC_STAGES + 2) @(posedge sensor_clk);
    repeat (SYNC_STAGES + 2) @(posedge sys_clk);
    repeat (SYNC_STAGES + 2) @(posedge HCLK);
  endtask

  //============================================================================
  // 5. Tick relay for test timing (bounded 1-entry mailbox, no memory growth)
  //============================================================================
  mailbox #(bit) tick_mb = new(1);

  always @(posedge sys_clk) begin
    if (dut.u_core.tick)
      void'(tick_mb.try_put(1'b1));
  end

  //============================================================================
  // 5b. Waveform Dump (VCD for GTKWave / VS Code viewers)
  //============================================================================
  initial begin
    $dumpfile("shac_waves.vcd");
    $dumpvars(0, tb_top);
  end

  //============================================================================
  // 6. Test Execution (+TEST=ALL | EXIT_DELAY | ENTRY_DELAY | SENSOR_ZONE | PIN_VALID, +NUM_ITERS=N)
  //============================================================================
  string                       test_name;
  int unsigned                 num_iters;
  entry_exit_delay_config_test t_exit;
  sensor_zone_rand_test        t_sensor;
  pin_validity_test            t_pin;
  pin_env                      pin_e;

  task automatic run_exit_delay(input int unsigned iters);
    t_exit = new(ahb_intf, sensor_intf, pin_intf, alarm_intf, irq_intf, tick_mb);
    for (int unsigned i = 0; i < iters; i++) begin
      apply_reset();
      t_exit.run_once(i);
    end
    t_exit.report("EXIT_DELAY_RAND");
  endtask

  task automatic run_entry_delay(input int unsigned iters);
    t_exit = new(ahb_intf, sensor_intf, pin_intf, alarm_intf, irq_intf, tick_mb);
    for (int unsigned i = 0; i < iters; i++) begin
      apply_reset();
      t_exit.run_entry_once(i);
    end
    t_exit.report("ENTRY_DELAY_RAND");
  endtask

  task automatic run_sensor_zone(input int unsigned iters);
    t_sensor = new(ahb_intf, sensor_intf, pin_intf, alarm_intf, irq_intf, tick_mb);
    for (int unsigned i = 0; i < iters; i++) begin
      apply_reset();
      t_sensor.run_once(i);
    end
    t_sensor.report("SENSOR_ZONE_RAND");
  endtask

  task automatic run_sen07();
    t_sensor = new(ahb_intf, sensor_intf, pin_intf, alarm_intf, irq_intf, tick_mb);
    apply_reset();
    t_sensor.run_sen07_bypassed_perimeter(1);
    t_sensor.report("SEN_07");
  endtask

  task automatic run_fsm07();
    t_sensor = new(ahb_intf, sensor_intf, pin_intf, alarm_intf, irq_intf, tick_mb);
    apply_reset();
    t_sensor.run_fsm07_motion_in_stay(2);
    t_sensor.report("FSM_07");
  endtask

  //----------------------------------------------------------------------------
  // TOGGLE_BUG: Exposes toggle_pulse_sync.sv(13):
  //   `dst_pulse = synced & ~previous` detects only 0->1 toggles and misses
  //   every 1->0 toggle (every even qualified sensor pulse!).
  //----------------------------------------------------------------------------
  task automatic run_toggle_bug();
    int unsigned zone = 0;
    int unsigned rise_cnt;

    t_sensor = new(ahb_intf, sensor_intf, pin_intf, alarm_intf, irq_intf, tick_mb);
    apply_reset();

    $display("------------------------------------------------------------");
    $display("[%0t] [TOGGLE_BUG] Sending 4 consecutive qualified pulses on sensor_in[%0d]", $time, zone);

    for (int unsigned p = 1; p <= 4; p++) begin
      rise_cnt = 0;
      fork
        begin
          t_sensor.pulse_sensor(zone, DEBOUNCE_CYCLES + 2);
          repeat (DEBOUNCE_CYCLES + 10) @(posedge sys_clk);
        end
        begin
          forever begin
            @(posedge sys_clk);
            if (dut.u_core.rises[zone]) rise_cnt++;
          end
        end
      join_any
      disable fork;

      $display("[%0t] [TOGGLE_BUG] pulse #%0d: toggle_event=%0b rises_seen=%0d",
               $time, p, dut.u_sensor.event_toggle[zone], rise_cnt);
      t_sensor.check_eq($sformatf("toggle_pulse%0d_rise_seen", p), rise_cnt, 32'd1);

      // Wait for debounced level to return low before next rising edge
      repeat (DEBOUNCE_CYCLES + 6) @(posedge sensor_clk);
    end

    t_sensor.report("TOGGLE_BUG");
  endtask

  task automatic run_pin_validity(input int unsigned iters);
    if (pin_e == null) begin
      pin_e = new(pin_intf.DRV, pin_intf.MON, iters, 16'h1234, 3);
      pin_e.start_bg();
    end
    t_pin = new(ahb_intf, sensor_intf, pin_intf, alarm_intf, irq_intf, tick_mb, pin_e);

    apply_reset();
    t_pin.run_corner1_lower_limit();

    apply_reset();
    t_pin.run_corner2_back2back_valid();

    apply_reset();
    t_pin.run_corner3_zero_lock_cfg();

    t_pin.report("PIN_CORNER_CASES");
  endtask

  task automatic run_selected_tests(input string test_list, input int unsigned iters);
    string s, tok;
    int    start_i, end_i;

    s = test_list.toupper();
    start_i = 0;
    while (start_i < s.len()) begin
      // Find next comma
      end_i = start_i;
      while (end_i < s.len() && s.getc(end_i) != ",") end_i++;

      // Trim spaces around token
      tok = s.substr(start_i, end_i - 1);
      while (tok.len() > 0 && tok.getc(0) == " ") tok = tok.substr(1, tok.len() - 1);
      while (tok.len() > 0 && tok.getc(tok.len() - 1) == " ") tok = tok.substr(0, tok.len() - 2);

      case (tok)
        "EXIT_DELAY":  run_exit_delay(iters);
        "ENTRY_DELAY": run_entry_delay(iters);
        "SENSOR_ZONE": run_sensor_zone(iters);
        "SEN_07":      run_sen07();
        "FSM_07":      run_fsm07();
        "TOGGLE_BUG":  run_toggle_bug();
        "PIN_VALID":   run_pin_validity(iters);
        "ALL": begin
          run_exit_delay(iters);
          run_entry_delay(iters);
          run_sensor_zone(iters);
          run_pin_validity(iters);
        end
        "": ;
        default: $error("[TB_TOP] Unknown test name '%s'", tok);
      endcase

      start_i = end_i + 1;
    end
  endtask

  initial begin
    test_name = DEFAULT_TEST;
    num_iters = DEFAULT_NUM_ITERS;
    void'($value$plusargs("TEST=%s", test_name));
    void'($value$plusargs("NUM_ITERS=%0d", num_iters));

    run_selected_tests(test_name, num_iters);

    $display("[TB_TOP] Waveform written to shac_waves.vcd");
    $finish;
  end

endmodule : tb_top
