//------------------------------------------------------------------------------
// File        : fifo_txn.sv
// Project     : Smart Home Alarm Controller (SHAC) - Verification
// Environment : fifo_env
// Simulator   : QuestaSim-64 10.6c (SystemVerilog-2012)
// Description : Asynchronous Event FIFO transaction class matching
//               Verification Plan Sec 8.4.
//------------------------------------------------------------------------------
class fifo_txn;

  //----------------------------------------------------------------------------
  // FIFO fields
  //----------------------------------------------------------------------------
  logic [EVENT_WIDTH-1:0] event_data;   // Stored/read event payload
  bit                     is_write;     // 1 = WRITE (wr_clk), 0 = READ (rd_clk)
  logic                   full;         // FIFO full flag at sample time
  logic                   empty;        // FIFO empty flag at sample time
  time                    timestamp;    // Observation timestamp
  int unsigned            reset_epoch;  // Increments on each FIFO reset

  //----------------------------------------------------------------------------
  // Constructor
  //----------------------------------------------------------------------------
  function new();
    this.event_data  = '0;
    this.is_write    = 1'b0;
    this.full        = 1'b0;
    this.empty       = 1'b1;
    this.timestamp   = 0;
    this.reset_epoch = 0;
  endfunction

  //----------------------------------------------------------------------------
  // Deep copy helper
  //----------------------------------------------------------------------------
  function fifo_txn copy();
    fifo_txn tr = new();
    tr.event_data  = this.event_data;
    tr.is_write    = this.is_write;
    tr.full        = this.full;
    tr.empty       = this.empty;
    tr.timestamp   = this.timestamp;
    tr.reset_epoch = this.reset_epoch;
    return tr;
  endfunction

  //----------------------------------------------------------------------------
  // Debug print helper
  //----------------------------------------------------------------------------
  function void display(string tag = "FIFO_TXN");
    $display("[%0t] [%s] %s data=0x%08h full=%0b empty=%0b epoch=%0d",
             $time, tag, is_write ? "WR" : "RD",
             event_data, full, empty, reset_epoch);
  endfunction

endclass : fifo_txn
