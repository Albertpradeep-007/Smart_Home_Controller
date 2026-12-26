//------------------------------------------------------------------------------
// File        : alarm_env_pkg.sv
// Project     : Smart Home Alarm Controller (SHAC) - Verification
// Simulator   : QuestaSim-64 10.6c (SystemVerilog-2012)
// Description : Package wrapper compiling all alarm_env classes in order.
//------------------------------------------------------------------------------
package alarm_env_pkg;
  import shac_defs_pkg::*;

  `include "alarm_txn.sv"
  `include "alarm_mon.sv"
  `include "alarm_ref.sv"
  `include "alarm_timer_chk.sv"
  `include "alarm_scb.sv"
  `include "alarm_env.sv"
endpackage : alarm_env_pkg
