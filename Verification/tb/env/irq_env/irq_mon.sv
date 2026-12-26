//------------------------------------------------------------------------------
// File        : irq_mon.sv
// Project     : Smart Home Alarm Controller (SHAC) - Verification
// Environment : irq_env
// Simulator   : QuestaSim-64 10.6c (SystemVerilog-2012)
// Description : Passive Interrupt Monitor (Verification Plan Sec 9.2/9.5).
//               Samples irq_if.MON on HCLK edges and emits an irq_txn on every
//               irq transition (or first sample after reset).
//------------------------------------------------------------------------------
class irq_mon;

  virtual irq_if.MON vif;

  mailbox #(irq_txn) irq_mon2scb;
  mailbox #(irq_txn) irq2global_scb;

  int unsigned       mon_count;

  //----------------------------------------------------------------------------
  // Constructor
  //----------------------------------------------------------------------------
  function new(virtual irq_if.MON vif,
               mailbox #(irq_txn) irq_mon2scb,
               mailbox #(irq_txn) irq2global_scb = null);
    this.vif            = vif;
    this.irq_mon2scb    = irq_mon2scb;
    this.irq2global_scb = irq2global_scb;
    this.mon_count      = 0;
  endfunction

  //----------------------------------------------------------------------------
  // Main monitor loop
  //----------------------------------------------------------------------------
  task run();
    irq_txn tr;
    logic   prev_irq;
    bit     first_sample;

    prev_irq     = 1'b0;
    first_sample = 1'b1;

    forever begin
      @(vif.mon_cb);

      if (!vif.mon_cb.HRESETn) begin
        first_sample = 1'b1;
        prev_irq     = 1'b0;
        continue;
      end

      if (first_sample || (vif.mon_cb.irq !== prev_irq)) begin
        tr           = new();
        tr.irq       = vif.mon_cb.irq;
        tr.txn_id    = mon_count++;
        tr.timestamp = $time;
        tr.display("IRQ_MON");

        if (irq_mon2scb    != null) irq_mon2scb.put(tr.copy());
        if (irq2global_scb != null) irq2global_scb.put(tr.copy());

        prev_irq     = vif.mon_cb.irq;
        first_sample = 1'b0;
      end
    end
  endtask

endclass : irq_mon
