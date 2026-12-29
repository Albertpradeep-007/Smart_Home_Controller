//------------------------------------------------------------------------------
// File        : cdc_if.sv
// Description : Passive CDC / reset probe interface. Bundles the 3 independent
//               clocks and 3 active-low resets so cdc_env can watch clock
//               relationships and reset assert/deassert behaviour.
//------------------------------------------------------------------------------
interface cdc_if (
  input logic sensor_clk,
  input logic sys_clk,
  input logic HCLK,
  input logic sensor_reset_n,
  input logic sys_reset_n,
  input logic HRESETn
);

  modport MON (
    input sensor_clk,
    input sys_clk,
    input HCLK,
    input sensor_reset_n,
    input sys_reset_n,
    input HRESETn
  );

endinterface : cdc_if
