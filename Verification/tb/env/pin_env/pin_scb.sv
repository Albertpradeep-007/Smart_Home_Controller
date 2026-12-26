//------------------------------------------------------------------------------
// File        : pin_scb.sv
// Project     : Smart Home Alarm Controller (SHAC) - Verification
// Environment : pin_env
// Simulator   : QuestaSim-64 10.6c (SystemVerilog-2012)
// Description : Local PIN Authentication Scoreboard.
//               Pairs observed PIN submissions (pin_mon2scb) with predicted
//               auth/lockout outcomes (pin_ref2scb). Optional status comparison
//               hooks let global_ref / DUT status registers feed actual flags.
//------------------------------------------------------------------------------
class pin_scb;

  mailbox #(pin_txn) pin_mon2scb;
  mailbox #(pin_txn) pin_ref2scb;

  int unsigned       match_count;
  int unsigned       error_count;
  bit                passed;

  //----------------------------------------------------------------------------
  // Constructor
  //----------------------------------------------------------------------------
  function new(mailbox #(pin_txn) pin_mon2scb,
               mailbox #(pin_txn) pin_ref2scb);
    this.pin_mon2scb = pin_mon2scb;
    this.pin_ref2scb = pin_ref2scb;
    this.match_count = 0;
    this.error_count = 0;
    this.passed      = 1'b1;
  endfunction

  //----------------------------------------------------------------------------
  // Helper: compare actual DUT lockout status against expected model state
  //----------------------------------------------------------------------------
  function void check_lockout_status(input bit act_lockout,
                                     input bit exp_lockout,
                                     input string tag = "PIN_SCB");
    if (act_lockout !== exp_lockout) begin
      $error("[%s] LOCKOUT MISMATCH: exp=%0b act=%0b", tag, exp_lockout, act_lockout);
      error_count++;
      passed = 1'b0;
    end else begin
      match_count++;
    end
  endfunction

  //----------------------------------------------------------------------------
  // Main comparison loop
  //----------------------------------------------------------------------------
  task run();
    pin_txn obs_tr;
    pin_txn exp_tr;

    forever begin
      pin_mon2scb.get(obs_tr);
      pin_ref2scb.get(exp_tr);

      // Verify correlation of observed submission and reference prediction
      if (obs_tr.pin_code !== exp_tr.pin_code) begin
        $error("[PIN_SCB] PIN CORRELATION MISMATCH: obs=0x%04h exp=0x%04h",
               obs_tr.pin_code, exp_tr.pin_code);
        error_count++;
        passed = 1'b0;
      end else begin
        match_count++;
        exp_tr.display("PIN_SCB_EXP");
      end
    end
  endtask

  //----------------------------------------------------------------------------
  // Summary report helper
  //----------------------------------------------------------------------------
  function void report();
    $display("------------------------------------------------------------");
    $display("[PIN_SCB] SUMMARY: matches=%0d errors=%0d status=%s",
             match_count, error_count, passed ? "PASS" : "FAIL");
    $display("------------------------------------------------------------");
  endfunction

endclass : pin_scb
