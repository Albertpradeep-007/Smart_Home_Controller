//------------------------------------------------------------------------------
// File        : sensor_if.sv
// Project     : Smart Home Alarm Controller (SHAC) - Verification
// Simulator   : QuestaSim-64 10.6c (SystemVerilog-2012)
// Description : Asynchronous physical sensor interface matching
//               home_alarm_top.sv v1.1 and Verification Plan Sec 5.3.
//               NOTE: sensor_in is intentionally asynchronous to sensor_clk;
//               drv_cb is provided for sync reset waiting while raw sensor_in
//               allows async offset_ns delays in sensor_drv.
//------------------------------------------------------------------------------
interface sensor_if #(
  parameter int NUM_ZONES = 8
)(
  input logic sensor_clk,
  input logic sensor_reset_n
);
  timeunit 1ns;
  timeprecision 1ps;

  //----------------------------------------------------------------------------
  // Physical sensor bus (active-high, asynchronous)
  //----------------------------------------------------------------------------
  logic [NUM_ZONES-1:0] sensor_in;

  //----------------------------------------------------------------------------
  // Driver clocking block
  //----------------------------------------------------------------------------
  clocking drv_cb @(posedge sensor_clk);
    default input #1step output #1ns;
    output sensor_in;
  endclocking

  //----------------------------------------------------------------------------
  // Monitor clocking block (passive observer)
  //----------------------------------------------------------------------------
  clocking mon_cb @(posedge sensor_clk);
    default input #1step;
    input sensor_reset_n;
    input sensor_in;
  endclocking

  //----------------------------------------------------------------------------
  // Modports
  //----------------------------------------------------------------------------
  modport DRV (
    clocking drv_cb,
    output   sensor_in,
    input    sensor_clk,
    input    sensor_reset_n
  );

  modport MON (
    clocking mon_cb,
    input    sensor_clk,
    input    sensor_reset_n
  );

  modport DUT (
    input sensor_clk,
    input sensor_reset_n,
    input sensor_in
  );

endinterface : sensor_if
