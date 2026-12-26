//------------------------------------------------------------------------------
// File        : fifo_env_pkg.sv
// Project     : Smart Home Alarm Controller (SHAC) - Verification
// Simulator   : QuestaSim-64 10.6c (SystemVerilog-2012)
// Description : Package wrapper compiling all fifo_env classes in order.
//------------------------------------------------------------------------------
package fifo_env_pkg;
  import shac_defs_pkg::*;

  `include "fifo_txn.sv"
  `include "fifo_mon.sv"
  `include "fifo_ref.sv"
  `include "fifo_scb.sv"
  `include "fifo_env.sv"
endpackage : fifo_env_pkg
