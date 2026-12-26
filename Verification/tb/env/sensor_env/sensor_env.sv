//------------------------------------------------------------------------------
// File        : sensor_env.sv
// Project     : Smart Home Alarm Controller (SHAC) - Verification
// Environment : sensor_env (active)
// Simulator   : QuestaSim-64 10.6c (SystemVerilog-2012)
// Description : Active Sensor & Zone Verification Environment container.
//               Integrates Jasmeen's sensor_txn & sensor_gen with sensor_drv,
//               sensor_mon, sensor_ref, and sensor_scb (Verification Plan Sec 5).
//------------------------------------------------------------------------------
class sensor_env;

  virtual sensor_if #(NUM_ZONES).DRV drv_vif;
  virtual sensor_if #(NUM_ZONES).MON mon_vif;

  // Internal mailboxes (Verification Plan Sec 5.5)
  mailbox #(sensor_txn) sensor_gen2drv;
  mailbox #(sensor_txn) sensor_mon2ref;
  mailbox #(sensor_txn) sensor_mon2scb;
  mailbox #(bit)        sensor_ref2scb;

  // Optional global mailbox
  mailbox #(sensor_txn) sensor2global_ref;

  // Components
  sensor_gen gen;
  sensor_drv drv;
  sensor_mon mon;
  sensor_ref ref_model;
  sensor_scb scb;

  //----------------------------------------------------------------------------
  // Constructor
  //----------------------------------------------------------------------------
  function new(virtual sensor_if #(NUM_ZONES).DRV drv_vif,
               virtual sensor_if #(NUM_ZONES).MON mon_vif,
               int unsigned                       num_txns          = 10,
               mailbox #(sensor_txn)              sensor2global_ref = null);
    this.drv_vif           = drv_vif;
    this.mon_vif           = mon_vif;
    this.sensor2global_ref = sensor2global_ref;

    sensor_gen2drv = new();
    sensor_mon2ref = new();
    sensor_mon2scb = new();
    sensor_ref2scb = new();

    gen       = new(sensor_gen2drv);
    gen.count = num_txns;
    drv       = new(drv_vif, sensor_gen2drv);
    mon       = new(mon_vif, sensor_mon2ref, sensor_mon2scb, sensor2global_ref);
    ref_model = new(sensor_mon2ref, sensor_ref2scb);
    scb       = new(sensor_mon2scb, sensor_ref2scb);
  endfunction

  //----------------------------------------------------------------------------
  // Start background components (directed tests call gen.send() directly)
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

endclass : sensor_env
