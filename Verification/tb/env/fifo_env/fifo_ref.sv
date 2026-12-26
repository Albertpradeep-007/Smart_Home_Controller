//------------------------------------------------------------------------------
// File        : fifo_ref.sv
// Project     : Smart Home Alarm Controller (SHAC) - Verification
// Environment : fifo_env
// Simulator   : QuestaSim-64 10.6c (SystemVerilog-2012)
// Description : Event FIFO Reference Queue (Verification Plan Sec 8.5).
//               Preserves accepted write events in strict FIFO order and
//               forwards expected transactions to fifo_ref2scb.
//------------------------------------------------------------------------------
class fifo_ref;

  mailbox #(fifo_txn) fifo_wr2ref;
  mailbox #(fifo_txn) fifo_ref2scb;

  int unsigned        accepted_writes;

  //----------------------------------------------------------------------------
  // Constructor
  //----------------------------------------------------------------------------
  function new(mailbox #(fifo_txn) fifo_wr2ref,
               mailbox #(fifo_txn) fifo_ref2scb);
    this.fifo_wr2ref     = fifo_wr2ref;
    this.fifo_ref2scb    = fifo_ref2scb;
    this.accepted_writes = 0;
  endfunction

  //----------------------------------------------------------------------------
  // Main reference forwarding loop (FIFO ordering via mailbox queue)
  //----------------------------------------------------------------------------
  task run();
    fifo_txn wr_tr;
    fifo_txn exp_tr;

    forever begin
      fifo_wr2ref.get(wr_tr);
      exp_tr          = wr_tr.copy();
      exp_tr.is_write = 1'b0; // Expected read-side event
      accepted_writes++;
      fifo_ref2scb.put(exp_tr);
    end
  endtask

endclass : fifo_ref
