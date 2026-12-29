//------------------------------------------------------------------------------
// File        : cdc_env_pkg.sv
// Description : Package wrapper for cdc_env classes.
//------------------------------------------------------------------------------
package cdc_env_pkg;
  import shac_defs_pkg::*;

  `include "cdc_txn.sv"
  `include "cdc_mon.sv"
  `include "cdc_scb.sv"
  `include "cdc_env.sv"
endpackage : cdc_env_pkg
