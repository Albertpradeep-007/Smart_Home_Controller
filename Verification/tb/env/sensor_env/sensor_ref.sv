//------------------------------------------------------------------------------
// File        : sensor_ref.sv
// Project     : Smart Home Alarm Controller (SHAC) - Verification
// Environment : sensor_env
// Simulator   : QuestaSim-64 10.6c (SystemVerilog-2012)
// Description : Sensor Qualification & Zone Rule Reference Model
//               (Verification Plan Sec 5.2/5.5 & Spec Sec 2.10/4.3/4.5).
//               Applies debounce qualification (width >= DEBOUNCE_CYCLES),
//               zone enable, zone bypass, and non-bypassable FIRE/PANIC rules.
//------------------------------------------------------------------------------
class sensor_ref;

  mailbox #(sensor_txn) sensor_mon2ref;
  mailbox #(bit)        sensor_ref2scb;  // 1 = expected qualified event, 0 = rejected

  // Per-zone configuration (synced from AHB via global_ref or test setup)
  zone_type_e           zone_type   [NUM_ZONES];
  bit                   zone_enable [NUM_ZONES];
  bit                   zone_bypass [NUM_ZONES];

  int unsigned          qual_count;
  int unsigned          reject_count;

  //----------------------------------------------------------------------------
  // Constructor
  //----------------------------------------------------------------------------
  function new(mailbox #(sensor_txn) sensor_mon2ref,
               mailbox #(bit)        sensor_ref2scb);
    this.sensor_mon2ref = sensor_mon2ref;
    this.sensor_ref2scb = sensor_ref2scb;
    reset();
  endfunction

  //----------------------------------------------------------------------------
  // Reset zone configuration defaults
  //----------------------------------------------------------------------------
  function void reset();
    qual_count   = 0;
    reject_count = 0;
    for (int z = 0; z < NUM_ZONES; z++) begin
      zone_type[z]   = ZONE_UNUSED;
      zone_enable[z] = 1'b0;
      zone_bypass[z] = 1'b0;
    end
  endfunction

  //----------------------------------------------------------------------------
  // Configure a single zone (called by tests or global_ref on AHB writes)
  //----------------------------------------------------------------------------
  function void set_zone_config(input int unsigned zone,
                                input zone_type_e  ztype,
                                input bit          en,
                                input bit          byp = 1'b0);
    if (zone < NUM_ZONES) begin
      zone_type[zone]   = ztype;
      zone_enable[zone] = en;
      // FIRE and PANIC zones can never be bypassed (Spec Sec 2.10)
      if ((ztype == ZONE_FIRE) || (ztype == ZONE_PANIC))
        zone_bypass[zone] = 1'b0;
      else
        zone_bypass[zone] = byp;
    end
  endfunction

  //----------------------------------------------------------------------------
  // Evaluate whether an observed sensor pulse should produce a qualified event
  //----------------------------------------------------------------------------
  function bit predict_qualified(input sensor_txn tr);
    int unsigned z = tr.zone;
    if (z >= NUM_ZONES)                     return 1'b0;
    if (tr.width_cycles < DEBOUNCE_CYCLES)  return 1'b0; // Glitch rejected
    if (zone_type[z] == ZONE_UNUSED)        return 1'b0; // Unused zone ignored
    if (!zone_enable[z])                    return 1'b0; // Disabled zone ignored
    if ((zone_type[z] != ZONE_FIRE) &&
        (zone_type[z] != ZONE_PANIC) &&
        zone_bypass[z])                     return 1'b0; // Bypassed intrusion ignored
    return 1'b1;
  endfunction

  //----------------------------------------------------------------------------
  // Main reference model loop
  //----------------------------------------------------------------------------
  task run();
    sensor_txn tr;
    bit        exp_qual;

    forever begin
      sensor_mon2ref.get(tr);
      exp_qual = predict_qualified(tr);
      if (exp_qual) qual_count++;
      else          reject_count++;
      if (sensor_ref2scb != null) sensor_ref2scb.put(exp_qual);
    end
  endtask

endclass : sensor_ref
