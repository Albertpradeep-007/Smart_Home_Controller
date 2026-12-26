//------------------------------------------------------------------------------
// File        : irq_scb.sv
// Project     : Smart Home Alarm Controller (SHAC) - Verification
// Environment : irq_env
// Simulator   : QuestaSim-64 10.6c (SystemVerilog-2012)
// Description : Local Interrupt Scoreboard (Verification Plan Sec 9.2/9.5 & Table 8).
//               Compares predicted irq transitions from irq_ref against actual
//               irq values observed by irq_mon.
//------------------------------------------------------------------------------
class irq_scb;

  mailbox #(irq_txn) irq_mon2scb;
  mailbox #(irq_txn) irq_ref2scb;

  int unsigned       match_count;
  int unsigned       error_count;
  bit                passed;

  //----------------------------------------------------------------------------
  // Constructor
  //----------------------------------------------------------------------------
  function new(mailbox #(irq_txn) irq_mon2scb,
               mailbox #(irq_txn) irq_ref2scb);
    this.irq_mon2scb = irq_mon2scb;
    this.irq_ref2scb = irq_ref2scb;
    this.match_count = 0;
    this.error_count = 0;
    this.passed      = 1'b1;
  endfunction

  //----------------------------------------------------------------------------
  // Main comparison loop
  //----------------------------------------------------------------------------
  task run();
    irq_txn act_tr;
    irq_txn exp_tr;

    forever begin
      irq_mon2scb.get(act_tr);
      irq_ref2scb.get(exp_tr);

      if (act_tr.irq !== exp_tr.irq) begin
        $error("[IRQ_SCB] IRQ MISMATCH: exp=%0b (status=0x%08h en=0x%08h) act=%0b",
               exp_tr.irq, exp_tr.irq_status, exp_tr.irq_enable, act_tr.irq);
        error_count++;
        passed = 1'b0;
      end else begin
        match_count++;
      end
    end
  endtask

  //----------------------------------------------------------------------------
  // Summary report helper
  //----------------------------------------------------------------------------
  function void report();
    $display("------------------------------------------------------------");
    $display("[IRQ_SCB] SUMMARY: matches=%0d errors=%0d status=%s",
             match_count, error_count, passed ? "PASS" : "FAIL");
    $display("------------------------------------------------------------");
  endfunction

endclass : irq_scb
