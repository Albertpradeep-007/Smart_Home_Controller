//------------------------------------------------------------------------------
// File        : irq_env.sv
// Project     : Smart Home Alarm Controller (SHAC) - Verification
// Environment : irq_env (passive)
// Simulator   : QuestaSim-64 10.6c (SystemVerilog-2012)
// Description : Passive Interrupt Verification Environment container
//               (Verification Plan Sec 9.2, 9.5, 9.6).
//------------------------------------------------------------------------------
class irq_env;

  virtual irq_if.MON vif;

  // Local mailboxes (Verification Plan Sec 9.5)
  mailbox #(irq_txn) irq_mon2scb;
  mailbox #(irq_txn) irq_ref2scb;

  // Optional global mailbox
  mailbox #(irq_txn) irq2global_scb;

  // Components
  irq_mon mon;
  irq_ref ref_model;
  irq_scb scb;

  //----------------------------------------------------------------------------
  // Constructor
  //----------------------------------------------------------------------------
  function new(virtual irq_if.MON vif,
               mailbox #(irq_txn) irq2global_scb = null);
    this.vif            = vif;
    this.irq2global_scb = irq2global_scb;

    irq_mon2scb = new();
    irq_ref2scb = new();

    mon       = new(vif, irq_mon2scb, irq2global_scb);
    ref_model = new(irq_ref2scb);
    scb       = new(irq_mon2scb, irq_ref2scb);
  endfunction

  //----------------------------------------------------------------------------
  // Start passive environment components
  //----------------------------------------------------------------------------
  task start_bg();
    fork
      mon.run();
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

endclass : irq_env
