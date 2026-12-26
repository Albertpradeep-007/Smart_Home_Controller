//------------------------------------------------------------------------------
// File        : ahb_mon.sv
// Project     : Smart Home Alarm Controller (SHAC) - Verification
// Environment : ahb_env
// Simulator   : QuestaSim-64 10.6c (SystemVerilog-2012)
// Description : Passive AHB-Lite Monitor.
//               Samples address phase and completes transaction on data phase
//               (when HREADYOUT == 1). Broadcasts observed ahb_txn copies to
//               ahb_mon2ref, ahb_mon2scb, and optional global mailboxes.
//------------------------------------------------------------------------------
class ahb_mon;

  virtual ahb_if.MON vif;

  // Local mailboxes (Verification Plan Sec 4.5)
  mailbox #(ahb_txn) ahb_mon2ref;
  mailbox #(ahb_txn) ahb_mon2scb;

  // Optional global mailboxes (connected in smart_home_env)
  mailbox #(ahb_txn) ahb2global_ref;
  mailbox #(ahb_txn) ahb2global_scb;

  int unsigned       mon_count;

  //----------------------------------------------------------------------------
  // Constructor
  //----------------------------------------------------------------------------
  function new(virtual ahb_if.MON vif,
               mailbox #(ahb_txn) ahb_mon2ref,
               mailbox #(ahb_txn) ahb_mon2scb,
               mailbox #(ahb_txn) ahb2global_ref = null,
               mailbox #(ahb_txn) ahb2global_scb = null);
    this.vif            = vif;
    this.ahb_mon2ref    = ahb_mon2ref;
    this.ahb_mon2scb    = ahb_mon2scb;
    this.ahb2global_ref = ahb2global_ref;
    this.ahb2global_scb = ahb2global_scb;
    this.mon_count      = 0;
  endfunction

  //----------------------------------------------------------------------------
  // Monitor loop: pipeline-aware address & data phase capture
  //----------------------------------------------------------------------------
  task run();
    ahb_txn pending_tr;
    bit     data_phase_active;

    pending_tr        = null;
    data_phase_active = 1'b0;

    forever begin
      @(vif.mon_cb);

      // Clear pending transfer on reset
      if (!vif.mon_cb.HRESETn) begin
        data_phase_active = 1'b0;
        pending_tr        = null;
        continue;
      end

      // 1. Complete DATA PHASE if one is in flight and slave asserts HREADYOUT
      if (data_phase_active && (vif.mon_cb.HREADYOUT === 1'b1)) begin
        pending_tr.hresp     = vif.mon_cb.HRESP;
        pending_tr.timestamp = $time;

        if (pending_tr.hwrite)
          pending_tr.wdata = vif.mon_cb.HWDATA;
        else
          pending_tr.rdata = vif.mon_cb.HRDATA;

        pending_tr.txn_id = mon_count++;
        pending_tr.display("AHB_MON");

        if (ahb_mon2ref != null)    ahb_mon2ref.put(pending_tr.copy());
        if (ahb_mon2scb != null)    ahb_mon2scb.put(pending_tr.copy());
        if (ahb2global_ref != null) ahb2global_ref.put(pending_tr.copy());
        if (ahb2global_scb != null) ahb2global_scb.put(pending_tr.copy());

        data_phase_active = 1'b0;
        pending_tr        = null;
      end

      // 2. Capture new ADDRESS PHASE when HSEL=1, HTRANS is NONSEQ/SEQ, HREADY=1
      if ((vif.mon_cb.HREADY === 1'b1) &&
          (vif.mon_cb.HSEL   === 1'b1) &&
          (vif.mon_cb.HTRANS[1] === 1'b1) &&
          (!data_phase_active)) begin
        pending_tr           = new();
        pending_tr.addr      = vif.mon_cb.HADDR;
        pending_tr.hwrite    = vif.mon_cb.HWRITE;
        pending_tr.hsize     = ahb_size_e'(vif.mon_cb.HSIZE);
        pending_tr.htrans    = ahb_trans_e'(vif.mon_cb.HTRANS);
        pending_tr.hburst    = ahb_burst_e'(vif.mon_cb.HBURST);
        pending_tr.hprot     = vif.mon_cb.HPROT;
        pending_tr.hmastlock = vif.mon_cb.HMASTLOCK;
        data_phase_active    = 1'b1;
      end
    end
  endtask

endclass : ahb_mon
