//------------------------------------------------------------------------------
// File        : clkrst_if.sv
// Description : Clock + reset generator interface. Owns the 3 independent
//               clocks and 3 active-low resets so tests can, via the
//               controller: change clock periods (CDC ratio sweeps) and
//               assert/release any ONE domain's reset mid-simulation.
//               Reset assertion is asynchronous (immediate); release is
//               synchronous to the domain's own clock edge.
//------------------------------------------------------------------------------
interface clkrst_if;
  timeunit 1ns;
  timeprecision 1ps;

  logic sensor_clk = 1'b0, sys_clk = 1'b0, HCLK = 1'b0;
  logic sensor_reset_n = 1'b0, sys_reset_n = 1'b0, HRESETn = 1'b0;

  // Clock periods in ns (changeable at run time; applied from the next half-cycle)
  real sensor_period = 40.0;   // 25 MHz
  real sys_period    = 20.0;   // 50 MHz
  real ahb_period    = 10.0;   // 100 MHz

  always #(sensor_period / 2.0) sensor_clk = ~sensor_clk;
  always #(sys_period    / 2.0) sys_clk    = ~sys_clk;
  always #(ahb_period    / 2.0) HCLK       = ~HCLK;

  task automatic set_clocks(input real s, input real y, input real a);
    sensor_period = s;
    sys_period    = y;
    ahb_period    = a;
  endtask

  // domain: 0 = sensor, 1 = sys, 2 = AHB
  task automatic reset_domain(input int unsigned domain, input int unsigned cycles);
    case (domain)
      0: begin sensor_reset_n = 1'b0; repeat (cycles) @(posedge sensor_clk); sensor_reset_n = 1'b1; end
      1: begin sys_reset_n    = 1'b0; repeat (cycles) @(posedge sys_clk);    sys_reset_n    = 1'b1; end
      default: begin HRESETn  = 1'b0; repeat (cycles) @(posedge HCLK);       HRESETn        = 1'b1; end
    endcase
  endtask

  task automatic reset_all(input int unsigned cycles);
    fork
      reset_domain(0, cycles);
      reset_domain(1, cycles);
      reset_domain(2, cycles);
    join
  endtask

endinterface : clkrst_if
