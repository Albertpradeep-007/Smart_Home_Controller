//------------------------------------------------------------------------------
// File        : irq_env_pkg.sv
// Project     : Smart Home Alarm Controller (SHAC) - Verification
// Simulator   : QuestaSim-64 10.6c (SystemVerilog-2012)
// Description : Package wrapper compiling all irq_env classes in order.
//------------------------------------------------------------------------------
package irq_env_pkg;
  import shac_defs_pkg::*;

  `include "irq_txn.sv"
  `include "irq_mon.sv"
  `include "irq_ref.sv"
  `include "irq_scb.sv"
  `include "irq_env.sv"
endpackage : irq_env_pkg
