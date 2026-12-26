//------------------------------------------------------------------------------
// File        : alarm_if.sv
// Project     : Smart Home Alarm Controller (SHAC) - Verification
// Simulator   : QuestaSim-64 10.6c (SystemVerilog-2012)
// Description : Passive Alarm output interface matching home_alarm_top.sv v1.1
//               (includes fire_alarm & panic_alarm) and Verification Plan Sec 7.3.
//------------------------------------------------------------------------------
interface alarm_if (
  input logic sys_clk,
  input logic sys_reset_n
);

  //----------------------------------------------------------------------------
  // Alarm output signals (from DUT in sys_clk domain)
  //----------------------------------------------------------------------------
  logic siren;
  logic strobe;
  logic alarm_active;
  logic fire_alarm;   // Latched fire indication (v1.1)
  logic panic_alarm;  // Latched panic indication (v1.1)

  //----------------------------------------------------------------------------
  // Monitor clocking block (passive observer)
  //----------------------------------------------------------------------------
  clocking mon_cb @(posedge sys_clk);
    default input #1step;
    input sys_reset_n;
    input siren;
    input strobe;
    input alarm_active;
    input fire_alarm;
    input panic_alarm;
  endclocking

  //----------------------------------------------------------------------------
  // Modports
  //----------------------------------------------------------------------------
  modport MON (
    clocking mon_cb,
    input    sys_clk,
    input    sys_reset_n
  );

  modport DUT (
    input  sys_clk,
    input  sys_reset_n,
    output siren,
    output strobe,
    output alarm_active,
    output fire_alarm,
    output panic_alarm
  );

endinterface : alarm_if
