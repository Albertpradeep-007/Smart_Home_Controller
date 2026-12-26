//------------------------------------------------------------------------------
// File        : fifo_mon_if.sv
// Project     : Smart Home Alarm Controller (SHAC) - Verification
// Simulator   : QuestaSim-64 10.6c (SystemVerilog-2012)
// Description : Passive internal observation interface for the asynchronous
//               Event FIFO (sys_clk -> HCLK), matching Verification Plan Sec 8.3.
//               Intended to be bound/connected to DUT internal FIFO signals.
//------------------------------------------------------------------------------
interface fifo_mon_if #(
  parameter int EVENT_WIDTH = 32
)(
  input logic wr_clk,
  input logic rd_clk,
  input logic wr_reset_n,
  input logic rd_reset_n
);

  //----------------------------------------------------------------------------
  // FIFO internal signals (observed passively)
  //----------------------------------------------------------------------------
  logic                   wr_en;
  logic                   rd_en;
  logic [EVENT_WIDTH-1:0] wr_data;
  logic [EVENT_WIDTH-1:0] rd_data;
  logic                   full;
  logic                   empty;

  //----------------------------------------------------------------------------
  // Write-domain monitor clocking block (sys_clk)
  //----------------------------------------------------------------------------
  clocking wr_mon_cb @(posedge wr_clk);
    default input #1step;
    input wr_reset_n;
    input wr_en;
    input wr_data;
    input full;
  endclocking

  //----------------------------------------------------------------------------
  // Read-domain monitor clocking block (HCLK)
  //----------------------------------------------------------------------------
  clocking rd_mon_cb @(posedge rd_clk);
    default input #1step;
    input rd_reset_n;
    input rd_en;
    input rd_data;
    input empty;
  endclocking

  //----------------------------------------------------------------------------
  // Modport (passive monitor only)
  //----------------------------------------------------------------------------
  modport MON (
    clocking wr_mon_cb,
    clocking rd_mon_cb,
    input    wr_clk,
    input    rd_clk,
    input    wr_reset_n,
    input    rd_reset_n
  );

endinterface : fifo_mon_if
