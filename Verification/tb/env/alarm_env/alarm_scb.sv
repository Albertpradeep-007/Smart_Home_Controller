//------------------------------------------------------------------------------
// File        : alarm_scb.sv
// Project     : Smart Home Alarm Controller (SHAC) - Verification
// Environment : alarm_env
// Simulator   : QuestaSim-64 10.6c (SystemVerilog-2012)
// Description : Local Alarm FSM Scoreboard (Verification Plan Sec 7.2/7.5).
//               Compares predicted alarm_txn from alarm_ref against actual
//               alarm outputs observed by alarm_mon.
//------------------------------------------------------------------------------
class alarm_scb;

  mailbox #(alarm_txn) alarm_mon2scb;
  mailbox #(alarm_txn) alarm_ref2scb;

  int unsigned         match_count;
  int unsigned         error_count;
  bit                  passed;

  //----------------------------------------------------------------------------
  // Constructor
  //----------------------------------------------------------------------------
  function new(mailbox #(alarm_txn) alarm_mon2scb,
               mailbox #(alarm_txn) alarm_ref2scb);
    this.alarm_mon2scb = alarm_mon2scb;
    this.alarm_ref2scb = alarm_ref2scb;
    this.match_count   = 0;
    this.error_count   = 0;
    this.passed        = 1'b1;
  endfunction

  //----------------------------------------------------------------------------
  // Main comparison loop
  //----------------------------------------------------------------------------
  task run();
    alarm_txn act_tr;
    alarm_txn exp_tr;
    bit       ok;

    forever begin
      alarm_mon2scb.get(act_tr);
      alarm_ref2scb.get(exp_tr);

      ok = 1'b1;

      if (act_tr.alarm_active !== exp_tr.alarm_active) begin
        $error("[ALARM_SCB] alarm_active MISMATCH: exp=%0b act=%0b",
               exp_tr.alarm_active, act_tr.alarm_active);
        ok = 1'b0;
      end
      if (act_tr.siren !== exp_tr.siren) begin
        $error("[ALARM_SCB] siren MISMATCH: exp=%0b act=%0b",
               exp_tr.siren, act_tr.siren);
        ok = 1'b0;
      end
      if (act_tr.strobe !== exp_tr.strobe) begin
        $error("[ALARM_SCB] strobe MISMATCH: exp=%0b act=%0b",
               exp_tr.strobe, act_tr.strobe);
        ok = 1'b0;
      end
      if (act_tr.fire_alarm !== exp_tr.fire_alarm) begin
        $error("[ALARM_SCB] fire_alarm MISMATCH: exp=%0b act=%0b",
               exp_tr.fire_alarm, act_tr.fire_alarm);
        ok = 1'b0;
      end
      if (act_tr.panic_alarm !== exp_tr.panic_alarm) begin
        $error("[ALARM_SCB] panic_alarm MISMATCH: exp=%0b act=%0b",
               exp_tr.panic_alarm, act_tr.panic_alarm);
        ok = 1'b0;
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
    $display("[ALARM_SCB] SUMMARY: matches=%0d errors=%0d status=%s",
             match_count, error_count, passed ? "PASS" : "FAIL");
    $display("------------------------------------------------------------");
  endfunction

endclass : alarm_scb
