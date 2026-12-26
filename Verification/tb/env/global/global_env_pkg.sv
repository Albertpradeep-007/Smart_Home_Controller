//------------------------------------------------------------------------------
// File        : global_env_pkg.sv
// Project     : Smart Home Alarm Controller (SHAC) - Verification
// Simulator   : QuestaSim-64 10.6c (SystemVerilog-2012)
// Description : Package wrapper compiling global_txn, global_ref, global_scb,
//               and result_collector.
//------------------------------------------------------------------------------
package global_env_pkg;
  import shac_defs_pkg::*;
  import ahb_env_pkg::*;
  import pin_env_pkg::*;
  import alarm_env_pkg::*;
  import fifo_env_pkg::*;
  import irq_env_pkg::*;

  `include "global_txn.sv"
  `include "global_ref.sv"
  `include "global_scb.sv"
  `include "result_collector.sv"
endpackage : global_env_pkg
