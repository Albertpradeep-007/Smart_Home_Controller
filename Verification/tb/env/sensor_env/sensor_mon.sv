//------------------------------------------------------------------------------
// File        : sensor_mon.sv
// Project     : Smart Home Alarm Controller (SHAC) - Verification
// Environment : sensor_env
// Simulator   : QuestaSim-64 10.6c (SystemVerilog-2012)
// Description : Passive Sensor Input Monitor (Verification Plan Sec 5.2/5.5).
//               Tracks rising/falling edges on each zone of sensor_in, measures
//               active pulse width in sensor_clk cycles, and broadcasts
//               sensor_txn objects to sensor_mon2ref, sensor_mon2scb, and
//               optional sensor2global_ref.
//------------------------------------------------------------------------------
class sensor_mon;

  virtual sensor_if #(NUM_ZONES).MON vif;

  mailbox #(sensor_txn) sensor_mon2ref;
  mailbox #(sensor_txn) sensor_mon2scb;
  mailbox #(sensor_txn) sensor2global_ref;

  int unsigned          mon_count;

  //----------------------------------------------------------------------------
  // Constructor
  //----------------------------------------------------------------------------
  function new(virtual sensor_if #(NUM_ZONES).MON vif,
               mailbox #(sensor_txn) sensor_mon2ref,
               mailbox #(sensor_txn) sensor_mon2scb,
               mailbox #(sensor_txn) sensor2global_ref = null);
    this.vif               = vif;
    this.sensor_mon2ref    = sensor_mon2ref;
    this.sensor_mon2scb    = sensor_mon2scb;
    this.sensor2global_ref = sensor2global_ref;
    this.mon_count         = 0;
  endfunction

  //----------------------------------------------------------------------------
  // Helper: copy sensor_txn fields cleanly (keeps sensor_txn.sv untouched)
  //----------------------------------------------------------------------------
  function sensor_txn clone_txn(input sensor_txn src);
    sensor_txn dst = new();
    dst.zone         = src.zone;
    dst.mode         = src.mode;
    dst.width_cycles = src.width_cycles;
    dst.offset_ns    = src.offset_ns;
    dst.bounce_count = src.bounce_count;
    return dst;
  endfunction

  //----------------------------------------------------------------------------
  // Main monitor loop: measures pulse width per zone on sensor_clk
  //----------------------------------------------------------------------------
  task run();
    logic [NUM_ZONES-1:0] prev_in;
    int unsigned          active_cycles [NUM_ZONES];
    sensor_txn            tr;

    prev_in = '0;
    for (int z = 0; z < NUM_ZONES; z++) active_cycles[z] = 0;

    forever begin
      @(vif.mon_cb);

      if (!vif.mon_cb.sensor_reset_n) begin
        prev_in = '0;
        for (int z = 0; z < NUM_ZONES; z++) active_cycles[z] = 0;
        continue;
      end

      for (int z = 0; z < NUM_ZONES; z++) begin
        if (vif.mon_cb.sensor_in[z] === 1'b1) begin
          active_cycles[z]++;
        end else if ((prev_in[z] === 1'b1) && (vif.mon_cb.sensor_in[z] === 1'b0)) begin
          // Falling edge: emit measured event
          tr              = new();
          tr.zone         = z;
          tr.width_cycles = active_cycles[z];
          tr.offset_ns    = 0;
          tr.bounce_count = 0;

          if (active_cycles[z] < DEBOUNCE_CYCLES)
            tr.mode = GLITCH;
          else if (active_cycles[z] >= 50)
            tr.mode = HOLD;
          else
            tr.mode = PULSE;

          mon_count++;
          tr.print("[SENSOR_MON]");

          if (sensor_mon2ref    != null) sensor_mon2ref.put(clone_txn(tr));
          if (sensor_mon2scb    != null) sensor_mon2scb.put(clone_txn(tr));
          if (sensor2global_ref != null) sensor2global_ref.put(clone_txn(tr));

          active_cycles[z] = 0;
        end
      end

      prev_in = vif.mon_cb.sensor_in;
    end
  endtask

endclass : sensor_mon
