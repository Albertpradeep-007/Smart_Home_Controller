//------------------------------------------------------------------------------
// File        : pin_if.sv
// Project     : Smart Home Alarm Controller (SHAC) - Verification
// Simulator   : QuestaSim-64 10.6c (SystemVerilog-2012)
// Description : Keypad PIN Authentication interface matching home_alarm_top.sv
//               v1.1 (includes pin_ready handshake) and Verification Plan Sec 6.3.
//------------------------------------------------------------------------------
interface pin_if #(
  parameter int PIN_WIDTH = 16
)(
  input logic sys_clk,
  input logic sys_reset_n
);
  timeunit 1ns;
  timeprecision 1ps;

  //----------------------------------------------------------------------------
  // Keypad PIN Signals
  //----------------------------------------------------------------------------
  logic                 pin_valid;
  logic [PIN_WIDTH-1:0] pin_code;
  logic                 pin_ready;

  //----------------------------------------------------------------------------
  // Driver clocking block (active keypad stimulus)
  //----------------------------------------------------------------------------
  clocking drv_cb @(posedge sys_clk);
    default input #1step output #1ns;
    output pin_valid;
    output pin_code;
    input  pin_ready;
  endclocking

  //----------------------------------------------------------------------------
  // Monitor clocking block (passive observer)
  //----------------------------------------------------------------------------
  clocking mon_cb @(posedge sys_clk);
    default input #1step;
    input sys_reset_n;
    input pin_valid;
    input pin_code;
    input pin_ready;
  endclocking

  //----------------------------------------------------------------------------
  // Modports
  //----------------------------------------------------------------------------
  modport DRV (
    clocking drv_cb,
    input    sys_clk,
    input    sys_reset_n
  );

  modport MON (
    clocking mon_cb,
    input    sys_clk,
    input    sys_reset_n
  );

  modport DUT (
    input  sys_clk,
    input  sys_reset_n,
    input  pin_valid,
    input  pin_code,
    output pin_ready
  );

endinterface : pin_if
