//====================================================================
// File        : sensor_gen.sv   (env/sensor_env)
// Description : Sensor generator. Creates sensor_txn objects and puts
//               them in a mailbox for the sensor driver.
// Order       : sensor_txn.sv must be compiled/included before this file.
//====================================================================
class sensor_gen;
  mailbox #(sensor_txn) gen2drv;      // belt to the driver
  int unsigned          count = 10;   // number of random events for run()

  // The environment creates the mailbox and passes it in.
  function new(mailbox #(sensor_txn) m);
    gen2drv = m;
  endfunction

  // Random stimulus.
  task run();
    sensor_txn t;
    repeat (count) begin
      t = new();                                   // fresh object each time
      if (!t.randomize()) $fatal(1, "sensor_gen: sensor_txn randomize failed");
      gen2drv.put(t);
    end
  endtask

  // Directed stimulus: a test asks for one exact event.
  task send(int unsigned zone,
            sensor_mode_e mode,
            int unsigned width_cycles,
            int unsigned offset_ns    = 0,
            int unsigned bounce_count = 0);
    sensor_txn t;
    t = new();
    t.zone         = zone;
    t.mode         = mode;
    t.width_cycles = width_cycles;
    t.offset_ns    = offset_ns;
    t.bounce_count = bounce_count;
    gen2drv.put(t);
  endtask
endclass