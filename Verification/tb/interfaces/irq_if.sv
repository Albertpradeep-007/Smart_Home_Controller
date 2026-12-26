//------------------------------------------------------------------------------
// File        : irq_if.sv
// Project     : Smart Home Alarm Controller (SHAC) - Verification
// Simulator   : QuestaSim-64 10.6c (SystemVerilog-2012)
// Description : Passive Interrupt interface matching home_alarm_top.sv v1.1
//               and Verification Plan Sec 9.3 (HCLK / HRESETn domain).
//------------------------------------------------------------------------------
interface irq_if (
  input logic HCLK,
  input logic HRESETn
);

  //----------------------------------------------------------------------------
  // Interrupt output signal
  //----------------------------------------------------------------------------
  logic irq;

  //----------------------------------------------------------------------------
  // Monitor clocking block (passive observer)
  //----------------------------------------------------------------------------
  clocking mon_cb @(posedge HCLK);
    default input #1step;
    input HRESETn;
    input irq;
  endclocking

  //----------------------------------------------------------------------------
  // Modports
  //----------------------------------------------------------------------------
  modport MON (
    clocking mon_cb,
    input    HCLK,
    input    HRESETn
  );

  modport DUT (
    input  HCLK,
    input  HRESETn,
    output irq
  );

endinterface : irq_if
