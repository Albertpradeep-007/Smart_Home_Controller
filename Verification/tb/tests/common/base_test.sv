//------------------------------------------------------------------------------
// File        : base_test.sv
// Description : Shared helper tasks for SHAC tests inside Verification/tb/tests/.
//------------------------------------------------------------------------------
class base_test;

  virtual ahb_if    ahb_vif;
  virtual sensor_if sensor_vif;
  virtual pin_if    pin_vif;
  virtual alarm_if  alarm_vif;
  virtual irq_if    irq_vif;
  mailbox #(bit)    tick_mb;

  int unsigned pass_cnt;
  int unsigned fail_cnt;

  function new(virtual ahb_if    ahb_vif,
               virtual sensor_if sensor_vif,
               virtual pin_if    pin_vif,
               virtual alarm_if  alarm_vif,
               virtual irq_if    irq_vif,
               mailbox #(bit)    tick_mb = null);
    this.ahb_vif    = ahb_vif;
    this.sensor_vif = sensor_vif;
    this.pin_vif    = pin_vif;
    this.alarm_vif  = alarm_vif;
    this.irq_vif    = irq_vif;
    this.tick_mb    = tick_mb;
    this.pass_cnt   = 0;
    this.fail_cnt   = 0;
  endfunction

  //----------------------------------------------------------------------------
  // Single non-pipelined AHB-Lite WRITE (properly waits for HREADYOUT == 1)
  //----------------------------------------------------------------------------
  task automatic ahb_write(input  logic [31:0] addr,
                           input  logic [31:0] data,
                           output logic        resp);
    @(ahb_vif.drv_cb);
    while (ahb_vif.drv_cb.HREADYOUT !== 1'b1) @(ahb_vif.drv_cb);

    // Address phase
    ahb_vif.drv_cb.HSEL      <= 1'b1;
    ahb_vif.drv_cb.HADDR     <= addr;
    ahb_vif.drv_cb.HTRANS    <= HTRANS_NONSEQ;
    ahb_vif.drv_cb.HWRITE    <= 1'b1;
    ahb_vif.drv_cb.HSIZE     <= HSIZE_WORD;
    ahb_vif.drv_cb.HBURST    <= HBURST_SINGLE;
    ahb_vif.drv_cb.HPROT     <= 4'b0011;
    ahb_vif.drv_cb.HMASTLOCK <= 1'b0;
    ahb_vif.drv_cb.HREADY    <= 1'b1;

    // Data phase
    @(ahb_vif.drv_cb);
    ahb_vif.drv_cb.HSEL      <= 1'b0;
    ahb_vif.drv_cb.HTRANS    <= HTRANS_IDLE;
    ahb_vif.drv_cb.HWDATA    <= data;

    // Wait until slave finishes DATA_PHASE / WAIT_RSP / ERR1
    @(ahb_vif.drv_cb);
    while (ahb_vif.drv_cb.HREADYOUT !== 1'b1) @(ahb_vif.drv_cb);

    resp = ahb_vif.drv_cb.HRESP;
  endtask

  //----------------------------------------------------------------------------
  // Single non-pipelined AHB-Lite READ (properly waits for HREADYOUT == 1)
  //----------------------------------------------------------------------------
  task automatic ahb_read(input  logic [31:0] addr,
                          output logic [31:0] rdata,
                          output logic        resp);
    @(ahb_vif.drv_cb);
    while (ahb_vif.drv_cb.HREADYOUT !== 1'b1) @(ahb_vif.drv_cb);

    // Address phase
    ahb_vif.drv_cb.HSEL      <= 1'b1;
    ahb_vif.drv_cb.HADDR     <= addr;
    ahb_vif.drv_cb.HTRANS    <= HTRANS_NONSEQ;
    ahb_vif.drv_cb.HWRITE    <= 1'b0;
    ahb_vif.drv_cb.HSIZE     <= HSIZE_WORD;
    ahb_vif.drv_cb.HBURST    <= HBURST_SINGLE;
    ahb_vif.drv_cb.HPROT     <= 4'b0011;
    ahb_vif.drv_cb.HMASTLOCK <= 1'b0;
    ahb_vif.drv_cb.HREADY    <= 1'b1;

    // Data phase
    @(ahb_vif.drv_cb);
    ahb_vif.drv_cb.HSEL      <= 1'b0;
    ahb_vif.drv_cb.HTRANS    <= HTRANS_IDLE;
    ahb_vif.drv_cb.HWDATA    <= 32'h0;

    // Wait until slave finishes DATA_PHASE / WAIT_RSP / ERR1
    @(ahb_vif.drv_cb);
    while (ahb_vif.drv_cb.HREADYOUT !== 1'b1) @(ahb_vif.drv_cb);

    rdata = ahb_vif.drv_cb.HRDATA;
    resp  = ahb_vif.drv_cb.HRESP;
  endtask

  //----------------------------------------------------------------------------
  // Drive one qualified active-high sensor pulse on sensor_in[zone]
  //----------------------------------------------------------------------------
  task automatic pulse_sensor(input int unsigned zone,
                              input int unsigned width_cycles = DEBOUNCE_CYCLES + 2);
    @(posedge sensor_vif.sensor_clk);
    sensor_vif.sensor_in[zone] <= 1'b1;
    repeat (width_cycles) @(posedge sensor_vif.sensor_clk);
    sensor_vif.sensor_in[zone] <= 1'b0;
  endtask

  //----------------------------------------------------------------------------
  // Submit one keypad PIN attempt (1 sys_clk cycle valid pulse)
  //----------------------------------------------------------------------------
  task automatic send_pin(input logic [PIN_WIDTH-1:0] code);
    @(pin_vif.drv_cb);
    pin_vif.drv_cb.pin_code  <= code;
    pin_vif.drv_cb.pin_valid <= 1'b1;
    @(pin_vif.drv_cb);
    pin_vif.drv_cb.pin_valid <= 1'b0;
    pin_vif.drv_cb.pin_code  <= '0;
  endtask

  //----------------------------------------------------------------------------
  // Wait for N DUT timer ticks (fed via bounded 1-entry mailbox from tb_top)
  //----------------------------------------------------------------------------
  task automatic wait_ticks(input int unsigned n);
    bit dummy;
    if (tick_mb == null)
      $fatal(1, "[BASE_TEST] tick_mb is null; cannot call wait_ticks()");
    while (tick_mb.try_get(dummy)); // clear any stale tick
    repeat (n) tick_mb.get(dummy);
  endtask

  //----------------------------------------------------------------------------
  // Pass/fail assertion helper
  //----------------------------------------------------------------------------
  function void check_eq(string name, logic [31:0] act, logic [31:0] exp);
    if (act === exp) begin
      pass_cnt++;
      $display("[PASS] %s: act=0x%08h exp=0x%08h", name, act, exp);
    end else begin
      fail_cnt++;
      $error("[FAIL] %s: act=0x%08h exp=0x%08h", name, act, exp);
    end
  endfunction

  function void report(string test_name);
    $display("============================================================");
    $display("[%s] SUMMARY: pass=%0d fail=%0d verdict=%s",
             test_name, pass_cnt, fail_cnt, (fail_cnt == 0) ? "PASS" : "FAIL");
    $display("============================================================");
  endfunction

endclass : base_test
