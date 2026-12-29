//------------------------------------------------------------------------------
// File        : fifo_env.sv
// Project     : Smart Home Alarm Controller (SHAC) - Verification
// Environment : fifo_env (passive, AHB-observed)
// Description : Passive Event FIFO environment container wrapping Jasmeen's
//               AHB-based fifo_mon / fifo_txn with fifo_ref and fifo_scb.
//------------------------------------------------------------------------------
class fifo_env;

  virtual ahb_if      vif;

  // Local mailbox (fifo_mon -> fifo_scb)
  mailbox #(fifo_txn) mon2sb;

  // Optional global mailbox
  mailbox #(fifo_txn) fifo2global_scb;

  // Components
  fifo_mon mon;
  fifo_ref ref_model;
  fifo_scb scb;

  function new(virtual ahb_if      vif,
               mailbox #(fifo_txn) fifo2global_scb = null);
    this.vif             = vif;
    this.fifo2global_scb = fifo2global_scb;

    mon2sb    = new();
    ref_model = new();
    mon       = new(vif, mon2sb);
    scb       = new(mon2sb, ref_model, fifo2global_scb);
  endfunction

  task start_bg();
    fork
      mon.run();
      scb.run();
    join_none
  endtask

  task run();
    start_bg();
  endtask

  function void report();
    scb.report(mon.errors);
  endfunction

endclass : fifo_env
