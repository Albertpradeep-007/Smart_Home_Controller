//------------------------------------------------------------------------------
// File        : alarm_mon.sv
// Project     : Smart Home Alarm Controller (SHAC) - Verification
// Environment : alarm_env
// Simulator   : QuestaSim-64 10.6c (SystemVerilog-2012)
// Description : Passive Alarm Output Monitor (Verification Plan Sec 7.2/7.5).
//               Samples alarm_if.MON on sys_clk edges and emits an alarm_txn
//               whenever any alarm output changes. Broadcasts to alarm_mon2scb
//               and optional alarm2global_scb.
//------------------------------------------------------------------------------
class alarm_mon;

  virtual alarm_if.MON vif;

  mailbox #(alarm_txn) alarm_mon2scb;
  mailbox #(alarm_txn) alarm2global_scb;

  int unsigned         mon_count;

  //----------------------------------------------------------------------------
  // Constructor
  //----------------------------------------------------------------------------
  function new(virtual alarm_if.MON vif,
               mailbox #(alarm_txn) alarm_mon2scb,
               mailbox #(alarm_txn) alarm2global_scb = null);
    this.vif              = vif;
    this.alarm_mon2scb    = alarm_mon2scb;
    this.alarm2global_scb = alarm2global_scb;
    this.mon_count        = 0;
  endfunction

  //----------------------------------------------------------------------------
  // Monitor loop: report every change in alarm output signals
  //----------------------------------------------------------------------------
  task run();
    alarm_txn   tr;
    logic [4:0] prev_vec;
    logic [4:0] cur_vec;
    bit         first_sample;

    prev_vec     = 5'b0;
    first_sample = 1'b1;

    forever begin
      @(vif.mon_cb);

      if (!vif.mon_cb.sys_reset_n) begin
        first_sample = 1'b1;
        prev_vec     = 5'b0;
        continue;
      end

      cur_vec = {vif.mon_cb.alarm_active,
                 vif.mon_cb.siren,
                 vif.mon_cb.strobe,
                 vif.mon_cb.fire_alarm,
                 vif.mon_cb.panic_alarm};

      if (first_sample || (cur_vec !== prev_vec)) begin
        tr              = new();
        tr.alarm_active = vif.mon_cb.alarm_active;
        tr.siren        = vif.mon_cb.siren;
        tr.strobe       = vif.mon_cb.strobe;
        tr.fire_alarm   = vif.mon_cb.fire_alarm;
        tr.panic_alarm  = vif.mon_cb.panic_alarm;
        tr.txn_id       = mon_count++;
        tr.timestamp    = $time;
        tr.display("ALARM_MON");

        if (alarm_mon2scb    != null) alarm_mon2scb.put(tr.copy());
        if (alarm2global_scb != null) alarm2global_scb.put(tr.copy());

        prev_vec     = cur_vec;
        first_sample = 1'b0;
      end
    end
  endtask

endclass : alarm_mon
