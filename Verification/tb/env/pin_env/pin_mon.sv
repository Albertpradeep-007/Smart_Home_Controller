//------------------------------------------------------------------------------
// File        : pin_mon.sv
// Project     : Smart Home Alarm Controller (SHAC) - Verification
// Environment : pin_env
// Simulator   : QuestaSim-64 10.6c (SystemVerilog-2012)
// Description : Passive PIN Authentication Monitor.
//               Samples accepted keypad submissions (pin_valid && pin_ready)
//               and broadcasts clones to pin_mon2ref, pin_mon2scb, and
//               optional pin2global_ref (Verification Plan Sec 6.5).
//------------------------------------------------------------------------------
class pin_mon;

  virtual pin_if.MON vif;

  mailbox #(pin_txn) pin_mon2ref;
  mailbox #(pin_txn) pin_mon2scb;
  mailbox #(pin_txn) pin2global_ref;

  int unsigned       mon_count;

  //----------------------------------------------------------------------------
  // Constructor
  //----------------------------------------------------------------------------
  function new(virtual pin_if.MON vif,
               mailbox #(pin_txn) pin_mon2ref,
               mailbox #(pin_txn) pin_mon2scb,
               mailbox #(pin_txn) pin2global_ref = null);
    this.vif            = vif;
    this.pin_mon2ref    = pin_mon2ref;
    this.pin_mon2scb    = pin_mon2scb;
    this.pin2global_ref = pin2global_ref;
    this.mon_count      = 0;
  endfunction

  //----------------------------------------------------------------------------
  // Main monitor loop
  //----------------------------------------------------------------------------
  task run();
    pin_txn tr;

    forever begin
      @(vif.mon_cb);

      if (!vif.mon_cb.sys_reset_n)
        continue;

      if ((vif.mon_cb.pin_valid === 1'b1) &&
          (vif.mon_cb.pin_ready === 1'b1)) begin
        tr              = new();
        tr.pin_valid    = vif.mon_cb.pin_valid;
        tr.pin_code     = vif.mon_cb.pin_code;
        tr.pin_ready    = vif.mon_cb.pin_ready;
        tr.attempt_num  = mon_count++;
        tr.attempt_time = $time;
        tr.display("PIN_MON");

        if (pin_mon2ref    != null) pin_mon2ref.put(tr.copy());
        if (pin_mon2scb    != null) pin_mon2scb.put(tr.copy());
        if (pin2global_ref != null) pin2global_ref.put(tr.copy());
      end
    end
  endtask

endclass : pin_mon
