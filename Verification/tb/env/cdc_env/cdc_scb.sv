//------------------------------------------------------------------------------
// File        : cdc_scb.sv
// Environment : cdc_env (passive)
// Description : Checks every reset release was synchronous to its own clock and
//               keeps per-domain assert/release counters.
//------------------------------------------------------------------------------
class cdc_scb;

  mailbox #(cdc_txn) cdc_mon2scb;

  int unsigned assert_count  [3];
  int unsigned release_count [3];
  int unsigned match_count;
  int unsigned error_count;
  bit          passed;

  function new(mailbox #(cdc_txn) cdc_mon2scb);
    this.cdc_mon2scb = cdc_mon2scb;
    this.match_count = 0;
    this.error_count = 0;
    this.passed      = 1'b1;
    foreach (assert_count[i]) begin assert_count[i] = 0; release_count[i] = 0; end
  endfunction

  task run();
    cdc_txn t;
    forever begin
      cdc_mon2scb.get(t);
      if (t.is_assert) assert_count[t.domain]++;
      else             release_count[t.domain]++;

      if (!t.is_assert && !t.aligned) begin
        $error("[CDC_SCB] %s reset released OFF its own clock edge (async deassert!)",
               t.domain_name());
        error_count++;
        passed = 1'b0;
      end else begin
        match_count++;
      end
    end
  endtask

  function void report();
    $display("------------------------------------------------------------");
    $display("[CDC_SCB] resets  sensor: assert=%0d release=%0d | sys: assert=%0d release=%0d | ahb: assert=%0d release=%0d",
             assert_count[0], release_count[0],
             assert_count[1], release_count[1],
             assert_count[2], release_count[2]);
    $display("[CDC_SCB] SUMMARY: matches=%0d errors=%0d status=%s",
             match_count, error_count, passed ? "PASS" : "FAIL");
    $display("------------------------------------------------------------");
  endfunction

endclass : cdc_scb
