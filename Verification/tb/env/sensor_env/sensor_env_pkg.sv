//------------------------------------------------------------------------------
// File        : sensor_env_pkg.sv
// Project     : Smart Home Alarm Controller (SHAC) - Verification
// Simulator   : QuestaSim-64 10.6c (SystemVerilog-2012)
// Description : Package wrapper compiling all sensor_env classes (including
//               Jasmeen's sensor_txn.sv and sensor_gen.sv) with shac_defs_pkg.
//------------------------------------------------------------------------------
package sensor_env_pkg;
  import shac_defs_pkg::*;

  `include "sensor_txn.sv"
  `include "sensor_gen.sv"
  `include "sensor_drv.sv"
  `include "sensor_mon.sv"
  `include "sensor_ref.sv"
  `include "sensor_scb.sv"
  `include "sensor_env.sv"
endpackage : sensor_env_pkg
