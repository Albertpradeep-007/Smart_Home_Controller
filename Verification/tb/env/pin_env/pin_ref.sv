//------------------------------------------------------------------------------
// File        : pin_ref.sv
// Project     : Smart Home Alarm Controller (SHAC) - Verification
// Environment : pin_env
// Simulator   : QuestaSim-64 10.6c (SystemVerilog-2012)
// Description : PIN Authentication Reference Model (Verification Plan Sec 6.2).
//               Tracks configured PIN, consecutive failed-attempt count,
//               keypad lockout state, and clear-on-success policy.
//               Note: Update configured_pin via set_configured_pin() when
//               AHB writes PIN_CONFIG (PIN_07 reconfiguration test).
//------------------------------------------------------------------------------
class pin_ref;

  mailbox #(pin_txn)     pin_mon2ref;
  mailbox #(pin_txn)     pin_ref2scb;

  // Configurable policy parameters
  logic [PIN_WIDTH-1:0]  configured_pin;
  int unsigned           lockout_threshold;

  // Internal state
  int unsigned           failed_attempts;
  bit                    locked_out;

  //----------------------------------------------------------------------------
  // Constructor
  //----------------------------------------------------------------------------
  function new(mailbox #(pin_txn)    pin_mon2ref,
               mailbox #(pin_txn)    pin_ref2scb,
               logic [PIN_WIDTH-1:0] configured_pin    = '0,
               int unsigned          lockout_threshold = 3);
    this.pin_mon2ref       = pin_mon2ref;
    this.pin_ref2scb       = pin_ref2scb;
    this.configured_pin    = configured_pin;
    this.lockout_threshold = lockout_threshold;
    reset();
  endfunction

  //----------------------------------------------------------------------------
  // Reset authentication state
  //----------------------------------------------------------------------------
  function void reset();
    failed_attempts = 0;
    locked_out      = 1'b0;
  endfunction

  //----------------------------------------------------------------------------
  // Dynamic PIN reconfiguration helper (PIN_07)
  //----------------------------------------------------------------------------
  function void set_configured_pin(logic [PIN_WIDTH-1:0] new_pin);
    configured_pin = new_pin;
  endfunction

  //----------------------------------------------------------------------------
  // Notify reference model that lockout timer expired (PIN_06)
  //----------------------------------------------------------------------------
  function void notify_lockout_expired();
    locked_out      = 1'b0;
    failed_attempts = 0;
  endfunction

  //----------------------------------------------------------------------------
  // Main reference model loop
  //----------------------------------------------------------------------------
  task run();
    pin_txn obs_tr;
    pin_txn exp_tr;

    forever begin
      pin_mon2ref.get(obs_tr);
      exp_tr = obs_tr.copy();

      if (!obs_tr.pin_valid) begin
        exp_tr.exp_auth    = 1'b0;
        exp_tr.exp_lockout = locked_out;
      end else if (locked_out) begin
        // Even correct PIN is rejected during lockout (PIN_05)
        exp_tr.exp_auth    = 1'b0;
        exp_tr.exp_lockout = 1'b1;
      end else if (obs_tr.pin_code === configured_pin) begin
        // Valid authentication clears consecutive failure count (PIN_01, PIN_08)
        exp_tr.exp_auth    = 1'b1;
        exp_tr.exp_lockout = 1'b0;
        failed_attempts    = 0;
      end else begin
        // Invalid PIN increments failure count and may trigger lockout (PIN_02..04)
        exp_tr.exp_auth = 1'b0;
        failed_attempts++;
        if (failed_attempts >= lockout_threshold) begin
          locked_out = 1'b1;
        end
        exp_tr.exp_lockout = locked_out;
      end

      pin_ref2scb.put(exp_tr);
    end
  endtask

endclass : pin_ref
