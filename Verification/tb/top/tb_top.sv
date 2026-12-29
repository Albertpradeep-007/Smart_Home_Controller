//------------------------------------------------------------------------------
// File        : tb_top.sv
// Project     : Smart Home Alarm Controller (SHAC) - Verification
// Simulator   : QuestaSim-64 2024.1 (SystemVerilog-2012)
// Description : Top-level testbench connecting:
//                 - 3 independent clocks & resets (sensor_clk, sys_clk, HCLK)
//                 - All 6 SV interfaces (ahb/sensor/pin/alarm/fifo_mon/irq)
//                 - DUT: ../../Design/home_alarm_top.sv
//                 - All 6 verification envs + global_ref + global_scb + RC
//                 - SVA assertions (shac_sva) & Functional coverage
//                 - Waveform dump (shac_waves.vcd + Questa WLF via .do script)
//               Runtime plusargs:
//                 +TEST=SMOKE | RAND | AHB_BASIC | SENSOR_BASIC | PIN_BASIC
//                 +NUM_TXNS=N  (default 10 for RAND)
//------------------------------------------------------------------------------
`timescale 1ns/1ps

module tb_top;

  import shac_defs_pkg::*;
  import ahb_env_pkg::*;
  import sensor_env_pkg::*;
  import pin_env_pkg::*;
  import alarm_env_pkg::*;
  import fifo_env_pkg::*;
  import irq_env_pkg::*;
  import global_env_pkg::*;
  import shac_cov_pkg::*;

  //============================================================================
  // 1. Three Independent Clocks & Active-Low Resets
  //============================================================================
  logic sensor_clk     = 1'b0;
  logic sys_clk        = 1'b0;
  logic HCLK           = 1'b0;

  logic sensor_reset_n = 1'b0;
  logic sys_reset_n    = 1'b0;
  logic HRESETn        = 1'b0;

  always #20 sensor_clk = ~sensor_clk;  // 25 MHz
  always #10 sys_clk    = ~sys_clk;     // 50 MHz (spec default)
  always #5  HCLK       = ~HCLK;        // 100 MHz

  //============================================================================
  // 2. Interfaces
  //============================================================================
  ahb_if      ahb_intf      (.HCLK(HCLK),             .HRESETn(HRESETn));
  sensor_if   #(.NUM_ZONES(NUM_ZONES))
              sensor_intf   (.sensor_clk(sensor_clk), .sensor_reset_n(sensor_reset_n));
  pin_if      #(.PIN_WIDTH(PIN_WIDTH))
              pin_intf      (.sys_clk(sys_clk),       .sys_reset_n(sys_reset_n));
  alarm_if    alarm_intf    (.sys_clk(sys_clk),       .sys_reset_n(sys_reset_n));
  fifo_mon_if #(.EVENT_WIDTH(EVENT_WIDTH))
              fifo_intf     (.wr_clk(sys_clk),        .rd_clk(HCLK),
                             .wr_reset_n(sys_reset_n),.rd_reset_n(HRESETn));
  irq_if      irq_intf      (.HCLK(HCLK),             .HRESETn(HRESETn));

  // Tie internal FIFO probes low until RTL exposes/binds internal FIFO signals
  assign fifo_intf.wr_en   = 1'b0;
  assign fifo_intf.rd_en   = 1'b0;
  assign fifo_intf.wr_data = '0;
  assign fifo_intf.rd_data = '0;
  assign fifo_intf.full    = 1'b0;
  assign fifo_intf.empty   = 1'b1;

  //============================================================================
  // 3. DUT Instantiation (Design/home_alarm_top.sv v1.1)
  //============================================================================
  home_alarm_top #(
    .NUM_ZONES        (NUM_ZONES),
    .PIN_WIDTH        (PIN_WIDTH),
    .TIMER_WIDTH      (TIMER_WIDTH),
    .EVENT_WIDTH      (EVENT_WIDTH),
    .EVENT_FIFO_DEPTH (EVENT_FIFO_DEPTH),
    .SYNC_STAGES      (SYNC_STAGES),
    .DEBOUNCE_CYCLES  (DEBOUNCE_CYCLES),
    .SYS_CLK_FREQ_HZ  (SYS_CLK_FREQ_HZ),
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
  // 4. SVA Assertions Module
  //============================================================================
  shac_sva #(
    .NUM_ZONES   (NUM_ZONES),
    .PIN_WIDTH   (PIN_WIDTH),
    .EVENT_WIDTH (EVENT_WIDTH)
  ) u_sva (
    .HCLK         (HCLK),
    .HRESETn      (HRESETn),
    .HSEL         (ahb_intf.HSEL),
    .HADDR        (ahb_intf.HADDR),
    .HTRANS       (ahb_intf.HTRANS),
    .HWRITE       (ahb_intf.HWRITE),
    .HSIZE        (ahb_intf.HSIZE),
    .HREADYOUT    (ahb_intf.HREADYOUT),
    .HRESP        (ahb_intf.HRESP),
    .sys_clk      (sys_clk),
    .sys_reset_n  (sys_reset_n),
    .pin_valid    (pin_intf.pin_valid),
    .pin_code     (pin_intf.pin_code),
    .pin_ready    (pin_intf.pin_ready),
    .alarm_active (alarm_intf.alarm_active),
    .siren        (alarm_intf.siren),
    .strobe       (alarm_intf.strobe),
    .fire_alarm   (alarm_intf.fire_alarm),
    .panic_alarm  (alarm_intf.panic_alarm),
    .fifo_wr_en   (fifo_intf.wr_en),
    .fifo_rd_en   (fifo_intf.rd_en),
    .fifo_full    (fifo_intf.full),
    .fifo_empty   (fifo_intf.empty),
    .irq          (irq_intf.irq)
  );

  //============================================================================
  // 5. Global Mailboxes & Environment Handles
  //============================================================================
  mailbox #(ahb_txn)    ahb2global_ref;
  mailbox #(ahb_txn)    ahb2global_scb;
  mailbox #(sensor_txn) sensor2global_ref;
  mailbox #(pin_txn)    pin2global_ref;
  mailbox #(alarm_txn)  alarm2global_scb;
  mailbox #(fifo_txn)   fifo2global_scb;
  mailbox #(irq_txn)    irq2global_scb;
  mailbox #(global_txn) ref2global_scb;

  ahb_env            ahb_e;
  sensor_env         sensor_e;
  pin_env            pin_e;
  alarm_env          alarm_e;
  fifo_env           fifo_e;
  irq_env            irq_e;
  global_ref         g_ref;
  global_scb         g_scb;
  result_collector   rc;
  shac_cov_collector cov;

  //============================================================================
  // 6. Waveform Dump (VCD for GTKWave / VS Code viewers)
  //============================================================================
  initial begin
    $dumpfile("shac_waves.vcd");
    $dumpvars(0, tb_top);
  end

  //============================================================================
  // 7. Main Test Flow
  //============================================================================
  string       test_name;
  int unsigned num_txns;

  initial begin
    test_name = "SMOKE";
    num_txns  = 10;
    void'($value$plusargs("TEST=%s", test_name));
    void'($value$plusargs("NUM_TXNS=%0d", num_txns));

    // Create global mailboxes
    ahb2global_ref    = new();
    ahb2global_scb    = new();
    sensor2global_ref = new();
    pin2global_ref    = new();
    alarm2global_scb  = new();
    fifo2global_scb   = new();
    irq2global_scb    = new();
    ref2global_scb    = new();

    // Build all 6 sub-environments
    ahb_e    = new(ahb_intf.DRV,    ahb_intf.MON,    num_txns, ahb2global_ref, ahb2global_scb);
    sensor_e = new(sensor_intf.DRV, sensor_intf.MON, num_txns, sensor2global_ref);
    pin_e    = new(pin_intf.DRV,    pin_intf.MON,    num_txns, 16'h1234, 3, pin2global_ref);
    alarm_e  = new(alarm_intf.MON,  alarm2global_scb);
    fifo_e   = new(ahb_intf,        fifo2global_scb);
    irq_e    = new(irq_intf.MON,    irq2global_scb);

    // Build global layer + coverage
    g_ref = new(ahb2global_ref, pin2global_ref, ref2global_scb,
                pin_e.ref_model, alarm_e.ref_model, irq_e.ref_model);
    g_scb = new(ref2global_scb, ahb2global_scb, alarm2global_scb,
                fifo2global_scb, irq2global_scb);
    rc    = new();
    cov   = new();

    // Start all drivers, monitors, ref models & scoreboards
    ahb_e.start_bg();
    sensor_e.start_bg();
    pin_e.start_bg();
    alarm_e.start_bg();
    fifo_e.start_bg();
    irq_e.start_bg();
    fork
      g_ref.run();
      g_scb.run();
    join_none

    // Hold resets low, then release synchronously per domain
    sensor_reset_n = 1'b0;
    sys_reset_n    = 1'b0;
    HRESETn        = 1'b0;

    repeat (5) @(posedge sensor_clk);
    sensor_reset_n = 1'b1;
    @(posedge sys_clk);
    sys_reset_n    = 1'b1;
    @(posedge HCLK);
    HRESETn        = 1'b1;

    $display("============================================================");
    $display("[TB_TOP] Starting TEST=%s (NUM_TXNS=%0d)", test_name, num_txns);
    $display("============================================================");

    // Run selected test (with bounded drain so empty DUT stub won't hang!)
    case (test_name.toupper())
      "AHB_BASIC": begin
        ahb_e.gen.send_write(REG_PIN_CONFIG,  32'h0000_1234);
        ahb_e.gen.send_write(REG_ZONE_ENABLE, 32'h0000_00FF);
        ahb_e.gen.send_read (REG_PIN_CONFIG);
        ahb_e.gen.send_read (REG_VERSION);
        repeat (40) @(posedge HCLK);
      end

      "SENSOR_BASIC": begin
        sensor_e.ref_model.set_zone_config(0, ZONE_ENTRY, 1'b1, 1'b0);
        sensor_e.ref_model.set_zone_config(1, ZONE_FIRE,  1'b1, 1'b1);
        sensor_e.gen.send(0, PULSE,  DEBOUNCE_CYCLES + 4, 5, 0);
        sensor_e.gen.send(1, GLITCH, 2,                   3, 0);
        sensor_e.gen.send(2, BOUNCE, DEBOUNCE_CYCLES + 2, 0, 3);
        repeat (60) @(posedge sensor_clk);
      end

      "PIN_BASIC": begin
        pin_e.gen.send_pin(16'h1234, 1'b1, 1);
        pin_e.gen.send_wrong_pins(16'h1234, 3, 1);
        repeat (40) @(posedge sys_clk);
      end

      "RAND": begin
        fork
          ahb_e.gen.run();
          sensor_e.gen.run();
          pin_e.gen.run();
        join
        repeat (num_txns * 15) @(posedge HCLK);
      end

      default: begin // SMOKE
        ahb_e.gen.send_write(REG_ENTRY_DELAY, 32'h0000_0010);
        ahb_e.gen.send_write(REG_EXIT_DELAY,  32'h0000_0020);
        ahb_e.gen.send_write(REG_PIN_CONFIG,  32'h0000_1234);
        ahb_e.gen.send_write(REG_ZONE_ENABLE, 32'h0000_000F);
        ahb_e.gen.send_write(REG_IRQ_ENABLE,  32'h0000_003F);
        ahb_e.gen.send_read (REG_VERSION);
        ahb_e.gen.send_read (REG_EVENT_STATUS);

        sensor_e.ref_model.set_zone_config(0, ZONE_ENTRY, 1'b1, 1'b0);
        sensor_e.ref_model.set_zone_config(2, ZONE_FIRE,  1'b1, 1'b0);
        sensor_e.gen.send(0, PULSE,  DEBOUNCE_CYCLES + 3, 4, 0);
        sensor_e.gen.send(1, GLITCH, 2,                   2, 0);
        sensor_e.gen.send(2, BOUNCE, DEBOUNCE_CYCLES + 2, 0, 3);

        pin_e.gen.send_pin(16'h1234, 1'b1, 1);
        repeat (80) @(posedge sys_clk);
      end
    endcase

    // Final reporting
    ahb_e.report();
    sensor_e.report();
    pin_e.report();
    alarm_e.report();
    fifo_e.report();
    irq_e.report();
    g_scb.report();
    cov.report();

    rc.set_local_result(ahb_e.scb.passed & sensor_e.scb.passed & pin_e.scb.passed &
                        alarm_e.scb.passed & fifo_e.scb.passed & irq_e.scb.passed);
    rc.set_global_result(g_scb.passed);
    rc.set_assertion_failures(u_sva.assert_fail_count);
    rc.set_completed(1'b1);
    void'(rc.evaluate_and_report(test_name));

    $display("[TB_TOP] Waveform written to shac_waves.vcd");
    $finish;
  end

endmodule : tb_top
