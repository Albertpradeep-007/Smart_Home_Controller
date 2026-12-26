//------------------------------------------------------------------------------
// File        : result_collector.sv
// Project     : Smart Home Alarm Controller (SHAC) - Verification
// Environment : global
// Simulator   : QuestaSim-64 10.6c (SystemVerilog-2012)
// Description : Final Result Collector implementing the exact truth table from
//               Verification Plan Sec 15 (p. 28):
//                 Local  Global  Assert  Complete  ->  Result
//                   1      1       1        1      ->  PASS
//                   0      X       X        X      ->  FAIL
//                   1      0       X        X      ->  FAIL
//                   1      1       0        X      ->  FAIL
//                   1      1       1        0      ->  TIMEOUT / INCOMPLETE
//------------------------------------------------------------------------------
class result_collector;

  bit          local_passed;
  bit          global_passed;
  bit          assertions_passed;
  bit          test_completed;
  int unsigned assertion_failures;
  string       final_status;

  //----------------------------------------------------------------------------
  // Constructor
  //----------------------------------------------------------------------------
  function new();
    reset();
  endfunction

  function void reset();
    local_passed       = 1'b1;
    global_passed      = 1'b1;
    assertions_passed  = 1'b1;
    test_completed     = 1'b0;
    assertion_failures = 0;
    final_status       = "PENDING";
  endfunction

  //----------------------------------------------------------------------------
  // Update helpers
  //----------------------------------------------------------------------------
  function void set_local_result(input bit pass);
    local_passed = local_passed & pass;
  endfunction

  function void set_global_result(input bit pass);
    global_passed = global_passed & pass;
  endfunction

  function void set_assertion_failures(input int unsigned count);
    assertion_failures = count;
    assertions_passed  = (count == 0);
  endfunction

  function void set_completed(input bit done);
    test_completed = done;
  endfunction

  //----------------------------------------------------------------------------
  // Evaluate truth table & print final banner
  //----------------------------------------------------------------------------
  function string evaluate_and_report(input string test_name = "SHAC_TEST");
    if (!local_passed || !global_passed || !assertions_passed) begin
      final_status = "FAIL";
    end else if (!test_completed) begin
      final_status = "TIMEOUT / INCOMPLETE";
    end else begin
      final_status = "PASS";
    end

    $display("============================================================");
    $display("[RESULT_COLLECTOR] Test: %s", test_name);
    $display("  Local checks passed  : %0b", local_passed);
    $display("  Global checks passed : %0b", global_passed);
    $display("  Assertions passed    : %0b (failures=%0d)", assertions_passed, assertion_failures);
    $display("  Test completed       : %0b", test_completed);
    $display("  FINAL VERDICT        : %s", final_status);
    $display("============================================================");

    return final_status;
  endfunction

endclass : result_collector
