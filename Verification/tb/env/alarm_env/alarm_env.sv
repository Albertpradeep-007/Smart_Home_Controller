//------------------------------------------------------------------------------
// File        : alarm_env.sv
// Project     : Smart Home Alarm Controller (SHAC) - Verification
// Environment : alarm_env (passive)
// Simulator   : QuestaSim-64 10.6c (SystemVerilog-2012)
// Description : Passive Alarm FSM Verification Environment container.
//               Instantiates alarm_mon, alarm_ref, alarm_scb, and timer
//               checkers (entry, exit, alarm duration, lockout) per PDF Sec 7.6.
//------------------------------------------------------------------------------
class alarm_env;

  virtual alarm_if.MON vif;

  // Local mailboxes (Verification Plan Sec 7.5)
  mailbox #(alarm_txn) alarm_mon2scb;
  mailbox #(alarm_txn) alarm_ref2scb;

  // Optional global mailbox
  mailbox #(alarm_txn) alarm2global_scb;

  // Components
  alarm_mon            mon;
  alarm_ref            ref_model;
  alarm_scb            scb;

  // Timer checkers (Verification Plan Sec 7.6 & 17)
  alarm_timer_chk      entry_tmr_chk;
  alarm_timer_chk      exit_tmr_chk;
  alarm_timer_chk      alarm_dur_tmr_chk;
  alarm_timer_chk      lockout_tmr_chk;

  //----------------------------------------------------------------------------
  // Constructor
  //----------------------------------------------------------------------------
  function new(virtual alarm_if.MON vif,
               mailbox #(alarm_txn) alarm2global_scb = null);
    this.vif              = vif;
    this.alarm2global_scb = alarm2global_scb;

    alarm_mon2scb = new();
    alarm_ref2scb = new();

    mon       = new(vif, alarm_mon2scb, alarm2global_scb);
    ref_model = new(alarm_ref2scb);
    scb       = new(alarm_mon2scb, alarm_ref2scb);

    entry_tmr_chk     = new("ENTRY_TMR_CHK");
    exit_tmr_chk      = new("EXIT_TMR_CHK");
    alarm_dur_tmr_chk = new("ALARM_DUR_TMR_CHK");
    lockout_tmr_chk   = new("LOCKOUT_TMR_CHK");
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
  // Print local scoreboard and timer checker summaries
  //----------------------------------------------------------------------------
  function void report();
    scb.report();
    entry_tmr_chk.report();
    exit_tmr_chk.report();
    alarm_dur_tmr_chk.report();
    lockout_tmr_chk.report();
  endfunction

endclass : alarm_env
