//------------------------------------------------------------------------------
// File        : test_all_gens.sv
// Project     : Smart Home Alarm Controller (SHAC) - Verification
// Simulator   : QuestaSim-64 10.6c (SystemVerilog-2012)
// Description : Standalone test for all 3 active Generator & Transaction pairs:
//                 1. ahb_gen    + ahb_txn
//                 2. sensor_gen + sensor_txn
//                 3. pin_gen    + pin_txn
//               Exercises both constrained-random (run()) and directed (send*)
//               stimulus and drains every mailbox to print generated items.
//------------------------------------------------------------------------------
module test_all_gens;

  import shac_defs_pkg::*;
  import ahb_env_pkg::*;
  import sensor_env_pkg::*;
  import pin_env_pkg::*;

  // Parameterized mailboxes (generator -> test drain)
  mailbox #(ahb_txn)    ahb_mb;
  mailbox #(sensor_txn) sensor_mb;
  mailbox #(pin_txn)    pin_mb;

  // Generators
  ahb_gen    a_gen;
  sensor_gen s_gen;
  pin_gen    p_gen;

  // Transaction handles for draining mailboxes
  ahb_txn    a_tr;
  sensor_txn s_tr;
  pin_txn    p_tr;

  initial begin
    ahb_mb    = new();
    sensor_mb = new();
    pin_mb    = new();

    a_gen       = new(ahb_mb, 5);
    s_gen       = new(sensor_mb);
    s_gen.count = 5;
    p_gen       = new(pin_mb, 5);

    $display("============================================================");
    $display("[TEST_ALL_GENS] 1. CONSTRAINED-RANDOM GENERATION (5 each)");
    $display("============================================================");

    // Run all 3 random generators in parallel
    fork
      a_gen.run();
      s_gen.run();
      p_gen.run();
    join

    $display("--- Draining AHB random mailbox ---");
    while (ahb_mb.try_get(a_tr))
      a_tr.display("AHB_RAND");

    $display("--- Draining SENSOR random mailbox ---");
    while (sensor_mb.try_get(s_tr))
      s_tr.print("[SENSOR_RAND]");

    $display("--- Draining PIN random mailbox ---");
    while (pin_mb.try_get(p_tr))
      p_tr.display("PIN_RAND");

    $display("============================================================");
    $display("[TEST_ALL_GENS] 2. DIRECTED GENERATION");
    $display("============================================================");

    // Directed AHB-Lite examples
    a_gen.send_write(REG_PIN_CONFIG,  32'h0000_1234);
    a_gen.send_write(REG_ZONE_ENABLE, 32'h0000_00FF);
    a_gen.send_read (REG_EVENT_DATA);

    // Directed Sensor examples (clean, glitch, debounce boundary, bounce, hold)
    s_gen.send(0, PULSE,  8, 12, 0);               // clean pulse
    s_gen.send(1, GLITCH, 2,  5, 0);               // short glitch (< DEBOUNCE_CYCLES)
    s_gen.send(2, PULSE,  DEBOUNCE_CYCLES, 0, 0);  // exact debounce boundary (SEN_04)
    s_gen.send(3, BOUNCE, 6,  3, 4);               // noisy bounce
    s_gen.send(4, HOLD,  60,  0, 0);               // stuck-active hold

    // Directed PIN examples
    p_gen.send_pin(16'h1234, 1'b1, 1);             // valid PIN
    p_gen.send_wrong_pins(16'h1234, 3, 1);         // 3 consecutive wrong PINs

    $display("--- Draining AHB directed mailbox ---");
    while (ahb_mb.try_get(a_tr))
      a_tr.display("AHB_DIR");

    $display("--- Draining SENSOR directed mailbox ---");
    while (sensor_mb.try_get(s_tr))
      s_tr.print("[SENSOR_DIR]");

    $display("--- Draining PIN directed mailbox ---");
    while (pin_mb.try_get(p_tr))
      p_tr.display("PIN_DIR");

    $display("============================================================");
    $display("[TEST_ALL_GENS] DONE — All 3 generators exercised cleanly!");
    $display("============================================================");
    $finish;
  end

endmodule : test_all_gens
