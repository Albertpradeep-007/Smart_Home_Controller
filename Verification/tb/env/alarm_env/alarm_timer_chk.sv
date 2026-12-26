//------------------------------------------------------------------------------
// File        : alarm_timer_chk.sv
// Project     : Smart Home Alarm Controller (SHAC) - Verification
// Environment : alarm_env
// Simulator   : QuestaSim-64 10.6c (SystemVerilog-2012)
// Description : Timer Checker placed inside alarm_env (Verification Plan
//               Sec 7.6, 7.8 & Checker Table 6). Verifies start, stop, expiry
//               duration, zero/max timeout boundaries, and reset behavior for
//               Entry Delay, Exit Delay, Alarm Duration, and Lockout timers.
//------------------------------------------------------------------------------
class alarm_timer_chk;

  string       name;
  bit          active;
  int unsigned target_cycles;
  int unsigned elapsed_cycles;
  int unsigned match_count;
  int unsigned error_count;
  bit          passed;

  //----------------------------------------------------------------------------
  // Constructor
  //----------------------------------------------------------------------------
  function new(string name = "TIMER_CHK");
    this.name           = name;
    this.active         = 1'b0;
    this.target_cycles  = 0;
    this.elapsed_cycles = 0;
    this.match_count    = 0;
    this.error_count    = 0;
    this.passed         = 1'b1;
  endfunction

  //----------------------------------------------------------------------------
  // Reset tracker (TMR_10)
  //----------------------------------------------------------------------------
  function void reset();
    active         = 1'b0;
    target_cycles  = 0;
    elapsed_cycles = 0;
  endfunction

  //----------------------------------------------------------------------------
  // Timer start / stop notifications (TMR_01, TMR_02)
  //----------------------------------------------------------------------------
  function void start_timer(input int unsigned timeout_val);
    active         = 1'b1;
    target_cycles  = timeout_val;
    elapsed_cycles = 0;
  endfunction

  function void stop_timer();
    active         = 1'b0;
    elapsed_cycles = 0;
  endfunction

  //----------------------------------------------------------------------------
  // Per-cycle tick check (TMR_03..09)
  //----------------------------------------------------------------------------
  function void tick(input bit dut_active, input bit dut_expired);
    if (active) begin
      if (dut_expired) begin
        if (elapsed_cycles == target_cycles) begin
          match_count++;
        end else begin
          $error("[%s] TIMER EXPIRY MISMATCH: exp=%0d cycles act=%0d cycles",
                 name, target_cycles, elapsed_cycles);
          error_count++;
          passed = 1'b0;
        end
        active         = 1'b0;
        elapsed_cycles = 0;
      end else begin
        elapsed_cycles++;
        if (!dut_active) begin
          $error("[%s] TIMER DROPPED ACTIVE EARLY at cycle %0d/%0d",
                 name, elapsed_cycles, target_cycles);
          error_count++;
          passed = 1'b0;
        end
      end
    end else if (dut_expired) begin
      $error("[%s] UNEXPECTED TIMER EXPIRY while inactive", name);
      error_count++;
      passed = 1'b0;
    end
  endfunction

  //----------------------------------------------------------------------------
  // Summary report
  //----------------------------------------------------------------------------
  function void report();
    $display("[%s] SUMMARY: matches=%0d errors=%0d status=%s",
             name, match_count, error_count, passed ? "PASS" : "FAIL");
  endfunction

endclass : alarm_timer_chk
