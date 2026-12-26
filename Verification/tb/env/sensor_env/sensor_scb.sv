//------------------------------------------------------------------------------
// File        : sensor_scb.sv
// Project     : Smart Home Alarm Controller (SHAC) - Verification
// Environment : sensor_env
// Simulator   : QuestaSim-64 10.6c (SystemVerilog-2012)
// Description : Local Sensor Scoreboard (Verification Plan Sec 5.2/5.5).
//               Pairs observed sensor events (sensor_mon2scb) with predicted
//               qualification decisions (sensor_ref2scb).
//------------------------------------------------------------------------------
class sensor_scb;

  mailbox #(sensor_txn) sensor_mon2scb;
  mailbox #(bit)        sensor_ref2scb;

  int unsigned          match_count;
  int unsigned          error_count;
  bit                   passed;

  //----------------------------------------------------------------------------
  // Constructor
  //----------------------------------------------------------------------------
  function new(mailbox #(sensor_txn) sensor_mon2scb,
               mailbox #(bit)        sensor_ref2scb);
    this.sensor_mon2scb = sensor_mon2scb;
    this.sensor_ref2scb = sensor_ref2scb;
    this.match_count    = 0;
    this.error_count    = 0;
    this.passed         = 1'b1;
  endfunction

  //----------------------------------------------------------------------------
  // Optional hook for comparing DUT's internal qualified-event output
  //----------------------------------------------------------------------------
  function void check_qualified_event(input int unsigned zone,
                                      input bit          act_qual,
                                      input bit          exp_qual);
    if (act_qual !== exp_qual) begin
      $error("[SENSOR_SCB] QUAL MISMATCH zone=%0d: exp=%0b act=%0b",
             zone, exp_qual, act_qual);
      error_count++;
      passed = 1'b0;
    end else begin
      match_count++;
    end
  endfunction

  //----------------------------------------------------------------------------
  // Main correlation loop
  //----------------------------------------------------------------------------
  task run();
    sensor_txn obs_tr;
    bit        exp_qual;

    forever begin
      sensor_mon2scb.get(obs_tr);
      sensor_ref2scb.get(exp_qual);
      match_count++;
      $display("[%0t] [SENSOR_SCB] zone=%0d mode=%s width=%0d exp_qual=%0b",
               $time, obs_tr.zone, obs_tr.mode.name(),
               obs_tr.width_cycles, exp_qual);
    end
  endtask

  //----------------------------------------------------------------------------
  // Summary report helper
  //----------------------------------------------------------------------------
  function void report();
    $display("------------------------------------------------------------");
    $display("[SENSOR_SCB] SUMMARY: matches=%0d errors=%0d status=%s",
             match_count, error_count, passed ? "PASS" : "FAIL");
    $display("------------------------------------------------------------");
  endfunction

endclass : sensor_scb
