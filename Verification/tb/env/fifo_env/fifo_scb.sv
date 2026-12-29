//------------------------------------------------------------------------------
// File        : fifo_scb.sv
// Project     : Smart Home Alarm Controller (SHAC) - Verification
// Environment : fifo_env (passive, AHB-observed)
// Description : Event FIFO Scoreboard consuming Jasmeen's fifo_txn from
//               fifo_mon (via AHB reads of EVENT_STATUS 0x02C and EVENT_DATA
//               0x030). Forwards FIFO_DATA_RD transactions to global_scb.
//------------------------------------------------------------------------------
class fifo_scb;

  mailbox #(fifo_txn) mon2sb;
  mailbox #(fifo_txn) fifo2global_scb;
  fifo_ref            ref_model;

  int unsigned        match_count;
  int unsigned        error_count;
  bit                 passed;

  function new(mailbox #(fifo_txn) mon2sb,
               fifo_ref            ref_model       = null,
               mailbox #(fifo_txn) fifo2global_scb = null);
    this.mon2sb          = mon2sb;
    this.ref_model       = ref_model;
    this.fifo2global_scb = fifo2global_scb;
    this.match_count     = 0;
    this.error_count     = 0;
    this.passed          = 1'b1;
  endfunction

  task run();
    fifo_txn tr;

    forever begin
      mon2sb.get(tr);
      tr.print("[FIFO_SCB]");

      if (tr.resp_error) begin
        $error("[FIFO_SCB] HRESP=ERROR on %s (data=0x%08h)", tr.kind.name(), tr.data);
        error_count++;
        passed = 1'b0;
      end else if ($isunknown(tr.data)) begin
        error_count++;
        passed = 1'b0;
      end else begin
        match_count++;
      end

      if (ref_model != null)
        ref_model.observe(tr);

      if (fifo2global_scb != null && tr.kind == FIFO_DATA_RD)
        fifo2global_scb.put(tr);
    end
  endtask

  function void report(int unsigned mon_errors = 0);
    int unsigned total_errors = error_count + mon_errors;
    if (mon_errors > 0)
      passed = 1'b0;
    $display("------------------------------------------------------------");
    $display("[FIFO_SCB] SUMMARY: matches=%0d errors=%0d (mon_errors=%0d) status=%s",
             match_count, total_errors, mon_errors, passed ? "PASS" : "FAIL");
    $display("------------------------------------------------------------");
  endfunction

endclass : fifo_scb
