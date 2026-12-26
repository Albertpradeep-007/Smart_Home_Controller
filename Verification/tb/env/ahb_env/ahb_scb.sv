//------------------------------------------------------------------------------
// File        : ahb_scb.sv
// Project     : Smart Home Alarm Controller (SHAC) - Verification
// Environment : ahb_env
// Simulator   : QuestaSim-64 10.6c (SystemVerilog-2012)
// Description : Local AHB-Lite Scoreboard.
//               Compares expected transactions from ahb_ref against actual
//               transactions from ahb_mon. Tracks match/error counters and
//               reports pass/fail status to the final result collector.
//------------------------------------------------------------------------------
class ahb_scb;

  mailbox #(ahb_txn) ahb_mon2scb;
  mailbox #(ahb_txn) ahb_ref2scb;

  int unsigned       match_count;
  int unsigned       error_count;
  bit                passed;

  //----------------------------------------------------------------------------
  // Constructor
  //----------------------------------------------------------------------------
  function new(mailbox #(ahb_txn) ahb_mon2scb,
               mailbox #(ahb_txn) ahb_ref2scb);
    this.ahb_mon2scb = ahb_mon2scb;
    this.ahb_ref2scb = ahb_ref2scb;
    this.match_count = 0;
    this.error_count = 0;
    this.passed      = 1'b1;
  endfunction

  //----------------------------------------------------------------------------
  // Hardware-driven registers whose live values depend on other domains.
  // In standalone ahb_env mode we still verify HRESP; end-to-end data checks
  // are done by global_scb with full system context.
  //----------------------------------------------------------------------------
  function bit is_hw_volatile(logic [31:0] addr);
    return (addr == REG_STATUS)       ||
           (addr == REG_ZONE_STATUS)  ||
           (addr == REG_ZONE_FAULT)   ||
           (addr == REG_ALARM_STATUS) ||
           (addr == REG_EVENT_STATUS) ||
           (addr == REG_EVENT_DATA)   ||
           (addr == REG_IRQ_STATUS)   ||
           (addr == REG_VERSION);
  endfunction

  //----------------------------------------------------------------------------
  // Main comparison loop
  //----------------------------------------------------------------------------
  task run();
    ahb_txn act_tr;
    ahb_txn exp_tr;
    bit     ok;

    forever begin
      ahb_mon2scb.get(act_tr);
      ahb_ref2scb.get(exp_tr);

      ok = 1'b1;

      // Always verify AHB response (OKAY vs ERROR)
      if (act_tr.hresp !== exp_tr.hresp) begin
        $error("[AHB_SCB] HRESP MISMATCH id=%0d addr=0x%03h: exp=%0b act=%0b",
               act_tr.txn_id, act_tr.addr, exp_tr.hresp, act_tr.hresp);
        ok = 1'b0;
      end

      // Verify read data for non-volatile registers on valid OKAY reads
      if (!act_tr.hwrite &&
          (exp_tr.hresp == HRESP_OKAY) &&
          !is_hw_volatile(act_tr.addr)) begin
        if (act_tr.rdata !== exp_tr.rdata) begin
          $error("[AHB_SCB] RDATA MISMATCH id=%0d addr=0x%03h: exp=0x%08h act=0x%08h",
                 act_tr.txn_id, act_tr.addr, exp_tr.rdata, act_tr.rdata);
          ok = 1'b0;
        end
      end

      if (ok) begin
        match_count++;
      end else begin
        error_count++;
        passed = 1'b0;
      end
    end
  endtask

  //----------------------------------------------------------------------------
  // Summary report helper
  //----------------------------------------------------------------------------
  function void report();
    $display("------------------------------------------------------------");
    $display("[AHB_SCB] SUMMARY: matches=%0d errors=%0d status=%s",
             match_count, error_count, passed ? "PASS" : "FAIL");
    $display("------------------------------------------------------------");
  endfunction

endclass : ahb_scb
