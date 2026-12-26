//------------------------------------------------------------------------------
// File        : pin_gen.sv
// Project     : Smart Home Alarm Controller (SHAC) - Verification
// Environment : pin_env
// Simulator   : QuestaSim-64 10.6c (SystemVerilog-2012)
// Description : PIN Authentication Generator class.
//               Supports constrained-random and directed PIN entry sequences
//               (PIN_01..PIN_08). Sends clones via mailbox pin_gen2drv.
//------------------------------------------------------------------------------
class pin_gen;

  mailbox #(pin_txn) pin_gen2drv;
  int unsigned       num_txns;
  int unsigned       attempt_count;
  event              gen_done;

  //----------------------------------------------------------------------------
  // Constructor
  //----------------------------------------------------------------------------
  function new(mailbox #(pin_txn) pin_gen2drv, int unsigned num_txns = 10);
    this.pin_gen2drv   = pin_gen2drv;
    this.num_txns      = num_txns;
    this.attempt_count = 0;
  endfunction

  //----------------------------------------------------------------------------
  // Constrained-random stimulus loop
  //----------------------------------------------------------------------------
  task run();
    pin_txn tr;

    for (int unsigned i = 0; i < num_txns; i++) begin
      tr = new();
      if (!tr.randomize()) begin
        $fatal(1, "[PIN_GEN] Randomization failed at iteration %0d", i);
      end
      tr.attempt_num = attempt_count++;
      tr.display("PIN_GEN_RAND");
      pin_gen2drv.put(tr.copy());
    end

    -> gen_done;
  endtask

  //----------------------------------------------------------------------------
  // Directed helper: submit a specific PIN code
  //----------------------------------------------------------------------------
  task send_pin(input logic [PIN_WIDTH-1:0] code,
                input logic                 valid      = 1'b1,
                input int unsigned          gap_cycles = 1);
    pin_txn tr = new();
    tr.pin_code    = code;
    tr.pin_valid   = valid;
    tr.gap_cycles  = gap_cycles;
    tr.attempt_num = attempt_count++;
    tr.display("PIN_GEN_DIR");
    pin_gen2drv.put(tr.copy());
  endtask

  //----------------------------------------------------------------------------
  // Directed helper: send N consecutive wrong PINs (for lockout tests PIN_03/04)
  //----------------------------------------------------------------------------
  task send_wrong_pins(input logic [PIN_WIDTH-1:0] good_pin,
                       input int unsigned          count,
                       input int unsigned          gap_cycles = 1);
    logic [PIN_WIDTH-1:0] bad_pin;
    for (int unsigned i = 0; i < count; i++) begin
      bad_pin = good_pin ^ PIN_WIDTH'(i + 1);
      if (bad_pin == good_pin) bad_pin = ~good_pin;
      send_pin(bad_pin, 1'b1, gap_cycles);
    end
  endtask

endclass : pin_gen
