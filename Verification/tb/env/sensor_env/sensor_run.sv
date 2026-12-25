package sensor_test_pkg;
  parameter int NUM_ZONES       = 8;   // normally comes from the shared config
  parameter int DEBOUNCE_CYCLES = 4;
  `include "sensor_txn.sv"
  `include "sensor_gen.sv"
endpackage

module sensor_run;
  import sensor_test_pkg::*;

  mailbox #(sensor_txn) mb;
  sensor_gen            gen;
  sensor_txn            t;

  initial begin
    mb  = new();
    gen = new(mb);

    gen.count = 10;
    gen.run();                         // 10 random events

    while (mb.try_get(t))              // take them off the belt and print
      t.print("random:");

    gen.send(2, PULSE, 6);             // one exact event
    if (mb.try_get(t)) t.print("directed:");
  end
endmodule