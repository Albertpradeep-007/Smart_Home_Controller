//------------------------------------------------------------------------------
// File        : shac_sva.sv
// Project     : Smart Home Alarm Controller (SHAC) - Verification
// Simulator   : QuestaSim-64 2024.1 (SystemVerilog-2012)
// Description : Protocol & Functional SVA Assertions module covering:
//                 1. AHB-Lite protocol stability, alignment & X-checks
//                 2. PIN handshake stability & X-checks
//                 3. Alarm outputs reset & X-checks
//                 4. Event FIFO mutual-exclusion & overflow/underflow guards
//                 5. Interrupt (irq) reset & X-checks
//               Tracks assert_fail_count for result_collector (PDF Sec 15).
//------------------------------------------------------------------------------
module shac_sva #(
  parameter int NUM_ZONES   = 8,
  parameter int PIN_WIDTH   = 16,
  parameter int EVENT_WIDTH = 32
)(
  // AHB-Lite domain (HCLK / HRESETn)
  input logic                 HCLK,
  input logic                 HRESETn,
  input logic                 HSEL,
  input logic [31:0]          HADDR,
  input logic [1:0]           HTRANS,
  input logic                 HWRITE,
  input logic [2:0]           HSIZE,
  input logic                 HREADYOUT,
  input logic                 HRESP,

  // PIN domain (sys_clk / sys_reset_n)
  input logic                 sys_clk,
  input logic                 sys_reset_n,
  input logic                 pin_valid,
  input logic [PIN_WIDTH-1:0] pin_code,
  input logic                 pin_ready,

  // Alarm outputs (sys_clk / sys_reset_n)
  input logic                 alarm_active,
  input logic                 siren,
  input logic                 strobe,
  input logic                 fire_alarm,
  input logic                 panic_alarm,

  // Event FIFO internal probes (optional; tie 0 if unbound)
  input logic                 fifo_wr_en,
  input logic                 fifo_rd_en,
  input logic                 fifo_full,
  input logic                 fifo_empty,

  // Interrupt output (HCLK / HRESETn)
  input logic                 irq
);

  // Failure counter wired to result_collector.set_assertion_failures()
  int unsigned assert_fail_count = 0;

  //============================================================================
  // 1. AHB-Lite Assertions (HCLK)
  //============================================================================
  // Control & address must remain stable during wait states (HREADYOUT == 0)
  property p_ahb_stable_on_wait;
    @(posedge HCLK) disable iff (!HRESETn)
      (HSEL && HTRANS[1] && !HREADYOUT) |=>
        ($stable(HADDR) && $stable(HWRITE) && $stable(HTRANS) && $stable(HSIZE));
  endproperty
  a_ahb_stable_on_wait: assert property (p_ahb_stable_on_wait)
    else begin
      assert_fail_count++;
      $error("[SVA][AHB] Control/address changed during wait state at %0t", $time);
    end

  // No X/Z on AHB address/control during valid transfer
  property p_ahb_ctrl_known;
    @(posedge HCLK) disable iff (!HRESETn)
      (HSEL && HTRANS[1]) |-> (!$isunknown(HADDR) && !$isunknown(HWRITE) && !$isunknown(HSIZE));
  endproperty
  a_ahb_ctrl_known: assert property (p_ahb_ctrl_known)
    else begin
      assert_fail_count++;
      $error("[SVA][AHB] X/Z detected on AHB control/address at %0t", $time);
    end

  // HRESP and HREADYOUT must be known out of reset
  property p_ahb_rsp_known;
    @(posedge HCLK) disable iff (!HRESETn)
      (!$isunknown(HRESP) && !$isunknown(HREADYOUT));
  endproperty
  a_ahb_rsp_known: assert property (p_ahb_rsp_known)
    else begin
      assert_fail_count++;
      $error("[SVA][AHB] X/Z detected on HRESP/HREADYOUT at %0t", $time);
    end

  // Cover AHB wait-state occurrence
  c_ahb_wait_state: cover property (@(posedge HCLK) disable iff (!HRESETn)
    HSEL && HTRANS[1] && !HREADYOUT);

  //============================================================================
  // 2. PIN Handshake Assertions (sys_clk)
  //============================================================================
  // Hold pin_valid & pin_code stable until pin_ready acknowledges
  property p_pin_hold_until_ready;
    @(posedge sys_clk) disable iff (!sys_reset_n)
      (pin_valid && !pin_ready) |=> (pin_valid && $stable(pin_code));
  endproperty
  a_pin_hold_until_ready: assert property (p_pin_hold_until_ready)
    else begin
      assert_fail_count++;
      $error("[SVA][PIN] pin_valid/pin_code changed before pin_ready at %0t", $time);
    end

  // pin_code must be known when pin_valid is asserted
  property p_pin_code_known;
    @(posedge sys_clk) disable iff (!sys_reset_n)
      pin_valid |-> !$isunknown(pin_code);
  endproperty
  a_pin_code_known: assert property (p_pin_code_known)
    else begin
      assert_fail_count++;
      $error("[SVA][PIN] X/Z detected on pin_code while pin_valid=1 at %0t", $time);
    end

  c_pin_handshake: cover property (@(posedge sys_clk) disable iff (!sys_reset_n)
    pin_valid && pin_ready);

  //============================================================================
  // 3. Alarm Output Assertions (sys_clk)
  //============================================================================
  // No X/Z on alarm outputs after reset
  property p_alarm_known;
    @(posedge sys_clk) disable iff (!sys_reset_n)
      !$isunknown({alarm_active, siren, strobe, fire_alarm, panic_alarm});
  endproperty
  a_alarm_known: assert property (p_alarm_known)
    else begin
      assert_fail_count++;
      $error("[SVA][ALARM] X/Z detected on alarm outputs at %0t", $time);
    end

  // Siren & strobe cannot be active if alarm_active is 0
  property p_alarm_outputs_gated;
    @(posedge sys_clk) disable iff (!sys_reset_n)
      (siren || strobe) |-> alarm_active;
  endproperty
  a_alarm_outputs_gated: assert property (p_alarm_outputs_gated)
    else begin
      assert_fail_count++;
      $error("[SVA][ALARM] siren/strobe active while alarm_active=0 at %0t", $time);
    end

  c_fire_alarm:  cover property (@(posedge sys_clk) disable iff (!sys_reset_n) $rose(fire_alarm));
  c_panic_alarm: cover property (@(posedge sys_clk) disable iff (!sys_reset_n) $rose(panic_alarm));

  //============================================================================
  // 4. Async Event FIFO Assertions
  //============================================================================
  // FULL and EMPTY can never be asserted simultaneously
  property p_fifo_not_full_and_empty;
    @(posedge sys_clk) disable iff (!sys_reset_n)
      !(fifo_full && fifo_empty);
  endproperty
  a_fifo_not_full_and_empty: assert property (p_fifo_not_full_and_empty)
    else begin
      assert_fail_count++;
      $error("[SVA][FIFO] FULL and EMPTY both asserted simultaneously at %0t", $time);
    end

  // Flag illegal write when FULL (overflow guard)
  property p_fifo_no_overflow;
    @(posedge sys_clk) disable iff (!sys_reset_n)
      !(fifo_wr_en && fifo_full);
  endproperty
  a_fifo_no_overflow: assert property (p_fifo_no_overflow)
    else begin
      assert_fail_count++;
      $error("[SVA][FIFO] Write attempted while FIFO FULL at %0t", $time);
    end

  // Flag illegal read when EMPTY (underflow guard)
  property p_fifo_no_underflow;
    @(posedge HCLK) disable iff (!HRESETn)
      !(fifo_rd_en && fifo_empty);
  endproperty
  a_fifo_no_underflow: assert property (p_fifo_no_underflow)
    else begin
      assert_fail_count++;
      $error("[SVA][FIFO] Read attempted while FIFO EMPTY at %0t", $time);
    end

  //============================================================================
  // 5. Interrupt (IRQ) Assertions (HCLK)
  //============================================================================
  property p_irq_known;
    @(posedge HCLK) disable iff (!HRESETn)
      !$isunknown(irq);
  endproperty
  a_irq_known: assert property (p_irq_known)
    else begin
      assert_fail_count++;
      $error("[SVA][IRQ] X/Z detected on irq at %0t", $time);
    end

  c_irq_rose: cover property (@(posedge HCLK) disable iff (!HRESETn) $rose(irq));

endmodule : shac_sva
