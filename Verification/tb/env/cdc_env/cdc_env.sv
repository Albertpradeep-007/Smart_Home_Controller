//------------------------------------------------------------------------------
// File        : cdc_env.sv
// Environment : cdc_env (passive: monitor + scoreboard only, no driver)
//------------------------------------------------------------------------------
class cdc_env;

  virtual cdc_if.MON vif;
  mailbox #(cdc_txn) cdc_mon2scb;

  cdc_mon mon;
  cdc_scb scb;

  function new(virtual cdc_if.MON vif);
    this.vif    = vif;
    cdc_mon2scb = new();
    mon         = new(vif, cdc_mon2scb);
    scb         = new(cdc_mon2scb);
  endfunction

  task start_bg();
    fork
      mon.run();
      scb.run();
    join_none
  endtask

  function void report();
    scb.report();
  endfunction

endclass : cdc_env
