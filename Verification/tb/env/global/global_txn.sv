//------------------------------------------------------------------------------
// File        : global_txn.sv
// Project     : Smart Home Alarm Controller (SHAC) - Verification
// Environment : global
// Simulator   : QuestaSim-64 10.6c (SystemVerilog-2012)
// Description : Unified global response transaction matching Verification Plan
//               Sec 11.4 (ALARM_RSP, FIFO_RSP, IRQ_RSP, AHB_RSP + metadata).
//------------------------------------------------------------------------------
class global_txn;

  global_rsp_type_e rsp_type;
  int unsigned      corr_id;
  int unsigned      reset_epoch;
  time              timestamp;

  // Typed payload handles (only the handle matching rsp_type is populated)
  ahb_txn           ahb_tr;
  alarm_txn         alarm_tr;
  fifo_txn          fifo_tr;
  irq_txn           irq_tr;

  //----------------------------------------------------------------------------
  // Constructor
  //----------------------------------------------------------------------------
  function new(global_rsp_type_e rsp_type = RSP_AHB);
    this.rsp_type    = rsp_type;
    this.corr_id     = 0;
    this.reset_epoch = 0;
    this.timestamp   = $time;
    this.ahb_tr      = null;
    this.alarm_tr    = null;
    this.fifo_tr     = null;
    this.irq_tr      = null;
  endfunction

  //----------------------------------------------------------------------------
  // Deep copy helper
  //----------------------------------------------------------------------------
  function global_txn copy();
    global_txn tr = new(this.rsp_type);
    tr.corr_id     = this.corr_id;
    tr.reset_epoch = this.reset_epoch;
    tr.timestamp   = this.timestamp;
    if (this.ahb_tr   != null) tr.ahb_tr   = this.ahb_tr.copy();
    if (this.alarm_tr != null) tr.alarm_tr = this.alarm_tr.copy();
    if (this.fifo_tr  != null) begin
      tr.fifo_tr             = new();
      tr.fifo_tr.kind        = this.fifo_tr.kind;
      tr.fifo_tr.data        = this.fifo_tr.data;
      tr.fifo_tr.resp_error  = this.fifo_tr.resp_error;
      tr.fifo_tr.sample_time = this.fifo_tr.sample_time;
      tr.fifo_tr.empty       = this.fifo_tr.empty;
      tr.fifo_tr.full        = this.fifo_tr.full;
      tr.fifo_tr.overflow    = this.fifo_tr.overflow;
      tr.fifo_tr.available   = this.fifo_tr.available;
      tr.fifo_tr.count       = this.fifo_tr.count;
    end
    if (this.irq_tr   != null) tr.irq_tr   = this.irq_tr.copy();
    return tr;
  endfunction

  //----------------------------------------------------------------------------
  // Debug print helper
  //----------------------------------------------------------------------------
  function void display(string tag = "GLOBAL_TXN");
    $display("[%0t] [%s] type=%s corr=%0d epoch=%0d",
             $time, tag, rsp_type.name(), corr_id, reset_epoch);
  endfunction

endclass : global_txn
