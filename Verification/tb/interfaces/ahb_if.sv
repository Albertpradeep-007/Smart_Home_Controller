//------------------------------------------------------------------------------
// File        : ahb_if.sv
// Project     : Smart Home Alarm Controller (SHAC) - Verification
// Simulator   : QuestaSim-64 10.6c (SystemVerilog-2012)
// Description : AMBA AHB-Lite Slave interface matching home_alarm_top.sv v1.1
//               and Verification Plan Sec 4.3.
//               Includes clocking blocks to eliminate TB/DUT race conditions.
//------------------------------------------------------------------------------
interface ahb_if (
  input logic HCLK,
  input logic HRESETn
);
  timeunit 1ns;
  timeprecision 1ps;

  //----------------------------------------------------------------------------
  // AHB-Lite Signals (matching home_alarm_top.sv v1.1)
  //----------------------------------------------------------------------------
  logic        HSEL;
  logic [31:0] HADDR;
  logic [1:0]  HTRANS;
  logic        HWRITE;
  logic [2:0]  HSIZE;
  logic [2:0]  HBURST;
  logic [3:0]  HPROT;
  logic        HMASTLOCK;
  logic [31:0] HWDATA;
  logic        HREADY;
  logic [31:0] HRDATA;
  logic        HREADYOUT;
  logic        HRESP;

  //----------------------------------------------------------------------------
  // Driver clocking block (active master driving the slave DUT)
  //----------------------------------------------------------------------------
  clocking drv_cb @(posedge HCLK);
    default input #1step output #1ns;
    output HSEL;
    output HADDR;
    output HTRANS;
    output HWRITE;
    output HSIZE;
    output HBURST;
    output HPROT;
    output HMASTLOCK;
    output HWDATA;
    output HREADY;
    input  HRDATA;
    input  HREADYOUT;
    input  HRESP;
  endclocking

  //----------------------------------------------------------------------------
  // Monitor clocking block (passive observer)
  //----------------------------------------------------------------------------
  clocking mon_cb @(posedge HCLK);
    default input #1step;
    input HRESETn;
    input HSEL;
    input HADDR;
    input HTRANS;
    input HWRITE;
    input HSIZE;
    input HBURST;
    input HPROT;
    input HMASTLOCK;
    input HWDATA;
    input HREADY;
    input HRDATA;
    input HREADYOUT;
    input HRESP;
  endclocking

  //----------------------------------------------------------------------------
  // Modports (directional views)
  //----------------------------------------------------------------------------
  modport DRV (
    clocking drv_cb,
    input    HCLK,
    input    HRESETn
  );

  modport MON (
    clocking mon_cb,
    input    HCLK,
    input    HRESETn
  );

  modport DUT (
    input  HCLK,
    input  HRESETn,
    input  HSEL,
    input  HADDR,
    input  HTRANS,
    input  HWRITE,
    input  HSIZE,
    input  HBURST,
    input  HPROT,
    input  HMASTLOCK,
    input  HWDATA,
    input  HREADY,
    output HRDATA,
    output HREADYOUT,
    output HRESP
  );

endinterface : ahb_if
