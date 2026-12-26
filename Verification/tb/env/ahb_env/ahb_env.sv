//------------------------------------------------------------------------------
// File        : ahb_env.sv
// Project     : Smart Home Alarm Controller (SHAC) - Verification
// Environment : ahb_env
// Simulator   : QuestaSim-64 10.6c (SystemVerilog-2012)
// Description : AHB-Lite Verification Environment container.
//               Instantiates and connects generator, driver, monitor, register
//               reference model, local scoreboard, and all internal mailboxes
//               (Verification Plan Sec 4.2, 4.5, 4.6).
//------------------------------------------------------------------------------
class ahb_env;

  // Virtual interfaces
  virtual ahb_if.DRV drv_vif;
  virtual ahb_if.MON mon_vif;

  // Internal mailboxes (Verification Plan Sec 4.5)
  mailbox #(ahb_txn) ahb_gen2drv;
  mailbox #(ahb_txn) ahb_mon2ref;
  mailbox #(ahb_txn) ahb_mon2scb;
  mailbox #(ahb_txn) ahb_ref2scb;

  // Optional global mailboxes
  mailbox #(ahb_txn) ahb2global_ref;
  mailbox #(ahb_txn) ahb2global_scb;

  // Components
  ahb_gen gen;
  ahb_drv drv;
  ahb_mon mon;
  ahb_ref ref_model;
  ahb_scb scb;

  //----------------------------------------------------------------------------
  // Constructor
  //----------------------------------------------------------------------------
  function new(virtual ahb_if.DRV drv_vif,
               virtual ahb_if.MON mon_vif,
               int unsigned       num_txns       = 10,
               mailbox #(ahb_txn) ahb2global_ref = null,
               mailbox #(ahb_txn) ahb2global_scb = null);
    this.drv_vif        = drv_vif;
    this.mon_vif        = mon_vif;
    this.ahb2global_ref = ahb2global_ref;
    this.ahb2global_scb = ahb2global_scb;

    ahb_gen2drv = new();
    ahb_mon2ref = new();
    ahb_mon2scb = new();
    ahb_ref2scb = new();

    gen       = new(ahb_gen2drv, num_txns);
    drv       = new(drv_vif, ahb_gen2drv);
    mon       = new(mon_vif, ahb_mon2ref, ahb_mon2scb, ahb2global_ref, ahb2global_scb);
    ref_model = new(ahb_mon2ref, ahb_ref2scb);
    scb       = new(ahb_mon2scb, ahb_ref2scb);
  endfunction

  //----------------------------------------------------------------------------
  // Start passive/background components (directed tests drive gen directly)
  //----------------------------------------------------------------------------
  task start_bg();
    fork
      drv.run();
      mon.run();
      ref_model.run();
      scb.run();
    join_none
  endtask

  //----------------------------------------------------------------------------
  // Run full environment with constrained-random generator
  //----------------------------------------------------------------------------
  task run();
    start_bg();
    gen.run();
  endtask

  //----------------------------------------------------------------------------
  // Print local scoreboard report
  //----------------------------------------------------------------------------
  function void report();
    scb.report();
  endfunction

endclass : ahb_env
