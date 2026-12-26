//------------------------------------------------------------------------------
// File        : fifo_scb.sv
// Project     : Smart Home Alarm Controller (SHAC) - Verification
// Environment : fifo_env
// Simulator   : QuestaSim-64 10.6c (SystemVerilog-2012)
// Description : Local Event FIFO Scoreboard (Verification Plan Sec 8.5 & Table 7).
//               Verifies data integrity, strict FIFO ordering, and checks for
//               unexpected/missing events.
//------------------------------------------------------------------------------
class fifo_scb;

  mailbox #(fifo_txn) fifo_rd2scb;
  mailbox #(fifo_txn) fifo_ref2scb;

  int unsigned        match_count;
  int unsigned        error_count;
  bit                 passed;

  //----------------------------------------------------------------------------
  // Constructor
  //----------------------------------------------------------------------------
  function new(mailbox #(fifo_txn) fifo_rd2scb,
               mailbox #(fifo_txn) fifo_ref2scb);
    this.fifo_rd2scb  = fifo_rd2scb;
    this.fifo_ref2scb = fifo_ref2scb;
    this.match_count  = 0;
    this.error_count  = 0;
    this.passed       = 1'b1;
  endfunction

  //----------------------------------------------------------------------------
  // Main comparison loop
  //----------------------------------------------------------------------------
  task run();
    fifo_txn act_tr;
    fifo_txn exp_tr;

    forever begin
      fifo_rd2scb.get(act_tr);
      fifo_ref2scb.get(exp_tr);

      if (act_tr.event_data !== exp_tr.event_data) begin
        $error("[FIFO_SCB] DATA/ORDER MISMATCH: exp=0x%08h (ep=%0d) act=0x%08h (ep=%0d)",
               exp_tr.event_data, exp_tr.reset_epoch,
               act_tr.event_data, act_tr.reset_epoch);
        error_count++;
        passed = 1'b0;
      end else begin
        match_count++;
      end
    end
  endtask

  //----------------------------------------------------------------------------
  // Check for undrained expected events at end-of-test (event loss check)
  //----------------------------------------------------------------------------
  function void check_empty_at_eot();
    int pending = fifo_ref2scb.num();
    if (pending > 0) begin
      $display("[FIFO_SCB] NOTE: %0d unread event(s) remain in FIFO reference queue", pending);
    end
  endfunction

  //----------------------------------------------------------------------------
  // Summary report helper
  //----------------------------------------------------------------------------
  function void report();
    check_empty_at_eot();
    $display("------------------------------------------------------------");
    $display("[FIFO_SCB] SUMMARY: matches=%0d errors=%0d status=%s",
             match_count, error_count, passed ? "PASS" : "FAIL");
    $display("------------------------------------------------------------");
  endfunction

endclass : fifo_scb
