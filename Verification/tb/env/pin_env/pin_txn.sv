//------------------------------------------------------------------------------
// File        : pin_txn.sv
// Project     : Smart Home Alarm Controller (SHAC) - Verification
// Environment : pin_env
// Simulator   : QuestaSim-64 10.6c (SystemVerilog-2012)
// Description : PIN Authentication transaction class matching Verification Plan
//               Sec 6.4 and home_alarm_top.sv v1.1 (includes pin_ready).
//------------------------------------------------------------------------------
class pin_txn;

  //----------------------------------------------------------------------------
  // Randomized stimulus fields (driven by PIN driver)
  //----------------------------------------------------------------------------
  rand logic [PIN_WIDTH-1:0] pin_code;      // PIN entered by user
  rand logic                 pin_valid;     // Valid submission strobe
  rand int unsigned          gap_cycles;    // Idle cycles before next entry

  //----------------------------------------------------------------------------
  // Observed / metadata fields
  //----------------------------------------------------------------------------
  logic                      pin_ready;     // Observed ready from DUT (v1.1)
  int unsigned               attempt_num;   // Authentication attempt number
  time                       attempt_time;  // Submission timestamp

  //----------------------------------------------------------------------------
  // Expected results (populated by pin_ref for pin_scb)
  //----------------------------------------------------------------------------
  bit                        exp_auth;      // 1 = accepted, 0 = rejected
  bit                        exp_lockout;   // 1 = keypad locked out

  //----------------------------------------------------------------------------
  // Default constraints
  //----------------------------------------------------------------------------
  constraint c_default_valid {
    pin_valid == 1'b1;
  }

  constraint c_default_gap {
    gap_cycles inside {[0:5]};
  }

  //----------------------------------------------------------------------------
  // Constructor
  //----------------------------------------------------------------------------
  function new();
    this.pin_code     = '0;
    this.pin_valid    = 1'b1;
    this.gap_cycles   = 0;
    this.pin_ready    = 1'b1;
    this.attempt_num  = 0;
    this.attempt_time = 0;
    this.exp_auth     = 1'b0;
    this.exp_lockout  = 1'b0;
  endfunction

  //----------------------------------------------------------------------------
  // Deep copy helper
  //----------------------------------------------------------------------------
  function pin_txn copy();
    pin_txn tr = new();
    tr.pin_code     = this.pin_code;
    tr.pin_valid    = this.pin_valid;
    tr.gap_cycles   = this.gap_cycles;
    tr.pin_ready    = this.pin_ready;
    tr.attempt_num  = this.attempt_num;
    tr.attempt_time = this.attempt_time;
    tr.exp_auth     = this.exp_auth;
    tr.exp_lockout  = this.exp_lockout;
    return tr;
  endfunction

  //----------------------------------------------------------------------------
  // Debug print helper
  //----------------------------------------------------------------------------
  function void display(string tag = "PIN_TXN");
    $display("[%0t] [%s] attempt=%0d pin=0x%04h valid=%0b ready=%0b exp_auth=%0b exp_lock=%0b",
             $time, tag, attempt_num, pin_code, pin_valid, pin_ready,
             exp_auth, exp_lockout);
  endfunction

endclass : pin_txn
