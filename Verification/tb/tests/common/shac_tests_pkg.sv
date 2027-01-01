//------------------------------------------------------------------------------
// File        : shac_tests_pkg.sv
// Description : Package wrapper compiling all SHAC test classes in order.
//               Mark the `included files as "Do not compile" in QuestaSim.
//------------------------------------------------------------------------------
package shac_tests_pkg;
  import shac_defs_pkg::*;
  import pin_env_pkg::*;

  `include "base_test.sv"
  `include "../entry_exit_delay_config_test.sv"
  `include "../sensor_zone_rand_test.sv"
  `include "../pin_validity_test.sv"
endpackage : shac_tests_pkg
