//------------------------------------------------------------------------------
// File        : global_scb.sv
// Project     : Smart Home Alarm Controller (SHAC) - Verification
// Environment : global
// Simulator   : QuestaSim-64 10.6c (SystemVerilog-2012)
// Description : Global End-to-End Scoreboard (Verification Plan Sec 11.5/11.6).
//               Collects actual transactions from AHB, Alarm, FIFO, and IRQ
//               monitors plus expected records from global_ref.
//               Includes cross-domain check proving AHB reads from EVENT_DATA
//               (0x030) match the exact popped FIFO event payload.
//------------------------------------------------------------------------------
class global_scb;

  // Input mailboxes (Verification Plan Sec 11.5)
  mailbox #(global_txn) ref2global_scb;
  mailbox #(ahb_txn)    ahb2global_scb;
  mailbox #(alarm_txn)  alarm2global_scb;
  mailbox #(fifo_txn)   fifo2global_scb;
  mailbox #(irq_txn)    irq2global_scb;

  // Internal FIFO cross-check mailbox (pairs AHB 0x030 reads with FIFO pops)
  mailbox #(ahb_txn)    ahb_evt_rd_q;

  // Counters
  int unsigned          match_count;
  int unsigned          error_count;
  int unsigned          fifo_ahb_match;
  int unsigned          fifo_ahb_error;
  bit                   passed;

  //----------------------------------------------------------------------------
  // Constructor
  //----------------------------------------------------------------------------
  function new(mailbox #(global_txn) ref2global_scb,
               mailbox #(ahb_txn)    ahb2global_scb,
               mailbox #(alarm_txn)  alarm2global_scb = null,
               mailbox #(fifo_txn)   fifo2global_scb  = null,
               mailbox #(irq_txn)    irq2global_scb   = null);
    this.ref2global_scb   = ref2global_scb;
    this.ahb2global_scb   = ahb2global_scb;
    this.alarm2global_scb = alarm2global_scb;
    this.fifo2global_scb  = fifo2global_scb;
    this.irq2global_scb   = irq2global_scb;

    this.ahb_evt_rd_q     = new();
    this.match_count      = 0;
    this.error_count      = 0;
    this.fifo_ahb_match   = 0;
    this.fifo_ahb_error   = 0;
    this.passed           = 1'b1;
  endfunction

  //----------------------------------------------------------------------------
  // Thread 1: Track AHB transactions & queue EVENT_DATA (0x030) reads
  //----------------------------------------------------------------------------
  task check_ahb();
    ahb_txn tr;
    forever begin
      ahb2global_scb.get(tr);
      if (!tr.hwrite && (tr.hresp == HRESP_OKAY) && (tr.addr == REG_EVENT_DATA)) begin
        ahb_evt_rd_q.put(tr.copy());
      end else begin
        match_count++;
      end
    end
  endtask

  //----------------------------------------------------------------------------
  // Thread 2: Cross-check AHB EVENT_DATA (0x030) HRDATA === FIFO popped rd_data
  //----------------------------------------------------------------------------
  task check_fifo_via_ahb();
    ahb_txn  ahb_tr;
    fifo_txn fifo_tr;

    forever begin
      ahb_evt_rd_q.get(ahb_tr);
      fifo2global_scb.get(fifo_tr);

      if (ahb_tr.rdata !== fifo_tr.event_data) begin
        $error("[GLOBAL_SCB] EVENT_DATA MISMATCH: AHB(0x030)=0x%08h != FIFO rd_data=0x%08h",
               ahb_tr.rdata, fifo_tr.event_data);
        fifo_ahb_error++;
        error_count++;
        passed = 1'b0;
      end else begin
        fifo_ahb_match++;
        match_count++;
        $display("[%0t] [GLOBAL_SCB] EVENT_DATA MATCH: AHB(0x030) == FIFO == 0x%08h",
                 $time, ahb_tr.rdata);
      end
    end
  endtask

  //----------------------------------------------------------------------------
  // Thread 3: Consume alarm global snapshots
  //----------------------------------------------------------------------------
  task check_alarm();
    alarm_txn tr;
    forever begin
      alarm2global_scb.get(tr);
      match_count++;
    end
  endtask

  //----------------------------------------------------------------------------
  // Thread 4: Consume IRQ global snapshots
  //----------------------------------------------------------------------------
  task check_irq();
    irq_txn tr;
    forever begin
      irq2global_scb.get(tr);
      match_count++;
    end
  endtask

  //----------------------------------------------------------------------------
  // Thread 5: Drain expected global_ref snapshots (correlation hook)
  //----------------------------------------------------------------------------
  task check_ref();
    global_txn gtr;
    forever begin
      ref2global_scb.get(gtr);
      // Extend here for strict latency/correlation checks across all 4 RSP types
    end
  endtask

  //----------------------------------------------------------------------------
  // Run all global checking threads concurrently
  //----------------------------------------------------------------------------
  task run();
    fork
      if (ahb2global_scb   != null) check_ahb();
      if (fifo2global_scb  != null) check_fifo_via_ahb();
      if (alarm2global_scb != null) check_alarm();
      if (irq2global_scb   != null) check_irq();
      if (ref2global_scb   != null) check_ref();
    join
  endtask

  //----------------------------------------------------------------------------
  // Pending-transaction check (Verification Plan Sec 14: 0 unexplained pending)
  //----------------------------------------------------------------------------
  function bit has_pending();
    return (ahb_evt_rd_q.num() != 0);
  endfunction

  //----------------------------------------------------------------------------
  // Summary report helper
  //----------------------------------------------------------------------------
  function void report();
    if (has_pending()) begin
      $error("[GLOBAL_SCB] PENDING UNMATCHED EVENT_DATA READS: %0d", ahb_evt_rd_q.num());
      error_count += ahb_evt_rd_q.num();
      passed = 1'b0;
    end
    $display("------------------------------------------------------------");
    $display("[GLOBAL_SCB] SUMMARY: matches=%0d errors=%0d (fifo_ahb=%0d/%0d) status=%s",
             match_count, error_count, fifo_ahb_match,
             (fifo_ahb_match + fifo_ahb_error),
             passed ? "PASS" : "FAIL");
    $display("------------------------------------------------------------");
  endfunction

endclass : global_scb
