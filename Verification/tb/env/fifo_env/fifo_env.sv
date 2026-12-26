//------------------------------------------------------------------------------
// File        : fifo_env.sv
// Project     : Smart Home Alarm Controller (SHAC) - Verification
// Environment : fifo_env (passive)
// Simulator   : QuestaSim-64 10.6c (SystemVerilog-2012)
// Description : Passive Event FIFO Verification Environment container
//               (Verification Plan Sec 8.2, 8.5, 8.6).
//------------------------------------------------------------------------------
class fifo_env;

  virtual fifo_mon_if #(EVENT_WIDTH).MON vif;

  // Local mailboxes (Verification Plan Sec 8.5)
  mailbox #(fifo_txn) fifo_wr2ref;
  mailbox #(fifo_txn) fifo_ref2scb;
  mailbox #(fifo_txn) fifo_rd2scb;

  // Optional global mailbox
  mailbox #(fifo_txn) fifo2global_scb;

  // Components
  fifo_mon mon;
  fifo_ref ref_model;
  fifo_scb scb;

  //----------------------------------------------------------------------------
  // Constructor
  //----------------------------------------------------------------------------
  function new(virtual fifo_mon_if #(EVENT_WIDTH).MON vif,
               mailbox #(fifo_txn) fifo2global_scb = null);
    this.vif             = vif;
    this.fifo2global_scb = fifo2global_scb;

    fifo_wr2ref  = new();
    fifo_ref2scb = new();
    fifo_rd2scb  = new();

    mon       = new(vif, fifo_wr2ref, fifo_rd2scb, fifo2global_scb);
    ref_model = new(fifo_wr2ref, fifo_ref2scb);
    scb       = new(fifo_rd2scb, fifo_ref2scb);
  endfunction

  //----------------------------------------------------------------------------
  // Start passive environment components
  //----------------------------------------------------------------------------
  task start_bg();
    fork
      mon.run();
      ref_model.run();
      scb.run();
    join_none
  endtask

  task run();
    start_bg();
  endtask

  //----------------------------------------------------------------------------
  // Print local scoreboard report
  //----------------------------------------------------------------------------
  function void report();
    scb.report();
  endfunction

endclass : fifo_env
