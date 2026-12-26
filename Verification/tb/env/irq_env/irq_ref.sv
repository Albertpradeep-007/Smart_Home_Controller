//------------------------------------------------------------------------------
// File        : irq_ref.sv
// Project     : Smart Home Alarm Controller (SHAC) - Verification
// Environment : irq_env
// Simulator   : QuestaSim-64 10.6c (SystemVerilog-2012)
// Description : Interrupt Reference Model (Verification Plan Sec 9 & Spec Sec 4.14/7.9).
//               Models pending IRQ_STATUS (RW1C), IRQ_ENABLE mask, and computes:
//                 irq = |(irq_status & irq_enable)
//------------------------------------------------------------------------------
class irq_ref;

  mailbox #(irq_txn) irq_ref2scb;

  logic [31:0]       irq_status;
  logic [31:0]       irq_enable;
  logic              prev_irq;

  //----------------------------------------------------------------------------
  // Constructor
  //----------------------------------------------------------------------------
  function new(mailbox #(irq_txn) irq_ref2scb);
    this.irq_ref2scb = irq_ref2scb;
    reset();
  endfunction

  //----------------------------------------------------------------------------
  // Reset interrupt state
  //----------------------------------------------------------------------------
  function void reset();
    irq_status = 32'h0;
    irq_enable = 32'h0;
    prev_irq   = 1'b0;
  endfunction

  //----------------------------------------------------------------------------
  // Compute combined interrupt output
  //----------------------------------------------------------------------------
  function logic predict_irq();
    return |(irq_status & irq_enable);
  endfunction

  //----------------------------------------------------------------------------
  // Emit prediction when irq output changes (or force=1)
  //----------------------------------------------------------------------------
  task emit(input logic [31:0] clr_mask = 32'h0, input bit force_emit = 1'b0);
    logic cur_irq = predict_irq();
    if (force_emit || (cur_irq !== prev_irq)) begin
      irq_txn exp_tr = new();
      exp_tr.irq_status = irq_status;
      exp_tr.irq_enable = irq_enable;
      exp_tr.clear_mask = clr_mask;
      exp_tr.irq        = cur_irq;
      exp_tr.timestamp  = $time;
      if (irq_ref2scb != null) irq_ref2scb.put(exp_tr);
      prev_irq = cur_irq;
    end
  endtask

  //----------------------------------------------------------------------------
  // Model update APIs (called by AHB/event hooks or global_ref)
  //----------------------------------------------------------------------------
  task raise_source(input int unsigned bit_idx);
    irq_status[bit_idx] = 1'b1;
    emit(32'h0, 1'b0);
  endtask

  task write_enable(input logic [31:0] en_mask);
    irq_enable = en_mask;
    emit(32'h0, 1'b0);
  endtask

  task write_rw1c_clear(input logic [31:0] clr_mask);
    irq_status = irq_status & ~clr_mask;
    emit(clr_mask, 1'b0);
  endtask

endclass : irq_ref
