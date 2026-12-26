//------------------------------------------------------------------------------
// File        : pin_env.sv
// Project     : Smart Home Alarm Controller (SHAC) - Verification
// Environment : pin_env
// Simulator   : QuestaSim-64 10.6c (SystemVerilog-2012)
// Description : PIN Authentication Verification Environment container.
//               Instantiates and connects generator, driver, monitor, reference
//               model, local scoreboard, and all internal mailboxes
//               (Verification Plan Sec 6.2, 6.5, 6.6).
//------------------------------------------------------------------------------
class pin_env;

  // Virtual interfaces
  virtual pin_if.DRV drv_vif;
  virtual pin_if.MON mon_vif;

  // Internal mailboxes (Verification Plan Sec 6.5)
  mailbox #(pin_txn) pin_gen2drv;
  mailbox #(pin_txn) pin_mon2ref;
  mailbox #(pin_txn) pin_mon2scb;
  mailbox #(pin_txn) pin_ref2scb;

  // Optional global mailbox
  mailbox #(pin_txn) pin2global_ref;

  // Components
  pin_gen gen;
  pin_drv drv;
  pin_mon mon;
  pin_ref ref_model;
  pin_scb scb;

  //----------------------------------------------------------------------------
  // Constructor
  //----------------------------------------------------------------------------
  function new(virtual pin_if.DRV    drv_vif,
               virtual pin_if.MON    mon_vif,
               int unsigned          num_txns          = 10,
               logic [PIN_WIDTH-1:0] default_pin       = '0,
               int unsigned          lockout_threshold = 3,
               mailbox #(pin_txn)    pin2global_ref    = null);
    this.drv_vif        = drv_vif;
    this.mon_vif        = mon_vif;
    this.pin2global_ref = pin2global_ref;

    pin_gen2drv = new();
    pin_mon2ref = new();
    pin_mon2scb = new();
    pin_ref2scb = new();

    gen       = new(pin_gen2drv, num_txns);
    drv       = new(drv_vif, pin_gen2drv);
    mon       = new(mon_vif, pin_mon2ref, pin_mon2scb, pin2global_ref);
    ref_model = new(pin_mon2ref, pin_ref2scb, default_pin, lockout_threshold);
    scb       = new(pin_mon2scb, pin_ref2scb);
  endfunction

  //----------------------------------------------------------------------------
  // Start background components (directed tests drive gen directly)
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

endclass : pin_env
