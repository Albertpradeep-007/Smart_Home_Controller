//------------------------------------------------------------------------------
// File        : irq_txn.sv
// Project     : Smart Home Alarm Controller (SHAC) - Verification
// Environment : irq_env
// Simulator   : QuestaSim-64 10.6c (SystemVerilog-2012)
// Description : Interrupt transaction class matching Verification Plan Sec 9.4.
//------------------------------------------------------------------------------
class irq_txn;

  //----------------------------------------------------------------------------
  // Interrupt fields (Spec Sec 7.9)
  //----------------------------------------------------------------------------
  logic [31:0] irq_status;   // Pending interrupt bits (RW1C)
  logic [31:0] irq_enable;   // Interrupt enable mask (RW)
  logic [31:0] clear_mask;   // Bits written 1 to clear
  logic        irq;          // Actual or expected irq output

  // Metadata
  int unsigned txn_id;
  time         timestamp;

  //----------------------------------------------------------------------------
  // Constructor
  //----------------------------------------------------------------------------
  function new();
    this.irq_status = 32'h0;
    this.irq_enable = 32'h0;
    this.clear_mask = 32'h0;
    this.irq        = 1'b0;
    this.txn_id     = 0;
    this.timestamp  = 0;
  endfunction

  //----------------------------------------------------------------------------
  // Deep copy helper
  //----------------------------------------------------------------------------
  function irq_txn copy();
    irq_txn tr = new();
    tr.irq_status = this.irq_status;
    tr.irq_enable = this.irq_enable;
    tr.clear_mask = this.clear_mask;
    tr.irq        = this.irq;
    tr.txn_id     = this.txn_id;
    tr.timestamp  = this.timestamp;
    return tr;
  endfunction

  //----------------------------------------------------------------------------
  // Debug print helper
  //----------------------------------------------------------------------------
  function void display(string tag = "IRQ_TXN");
    $display("[%0t] [%s] id=%0d irq=%0b status=0x%08h enable=0x%08h clr=0x%08h",
             $time, tag, txn_id, irq, irq_status, irq_enable, clear_mask);
  endfunction

endclass : irq_txn
