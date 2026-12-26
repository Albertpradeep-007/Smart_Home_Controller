//------------------------------------------------------------------------------
// File        : sensor_drv.sv
// Project     : Smart Home Alarm Controller (SHAC) - Verification
// Environment : sensor_env
// Simulator   : QuestaSim-64 10.6c (SystemVerilog-2012)
// Description : Asynchronous Sensor Driver built on top of sensor_txn/sensor_gen.
//               Drives sensor_in[zone] for all four modes:
//                 - PULSE  : clean active pulse for width_cycles
//                 - GLITCH : short noisy pulse (< DEBOUNCE_CYCLES)
//                 - BOUNCE : bounce_count extra toggles before settling high
//                 - HOLD   : long stuck-active pulse for width_cycles
//               Applies async offset_ns delay before asserting sensor_in.
//------------------------------------------------------------------------------
class sensor_drv;

  virtual sensor_if #(NUM_ZONES).DRV vif;
  mailbox #(sensor_txn)              gen2drv;
  int unsigned                       drv_count;

  //----------------------------------------------------------------------------
  // Constructor
  //----------------------------------------------------------------------------
  function new(virtual sensor_if #(NUM_ZONES).DRV vif,
               mailbox #(sensor_txn)              gen2drv);
    this.vif       = vif;
    this.gen2drv   = gen2drv;
    this.drv_count = 0;
  endfunction

  //----------------------------------------------------------------------------
  // Drive all sensors inactive (0)
  //----------------------------------------------------------------------------
  task drive_idle();
    vif.sensor_in = '0;
  endtask

  //----------------------------------------------------------------------------
  // Wait for active-low reset deassertion
  //----------------------------------------------------------------------------
  task wait_reset_release();
    drive_idle();
    while (!vif.sensor_reset_n) begin
      @(posedge vif.sensor_clk);
      drive_idle();
    end
  endtask

  //----------------------------------------------------------------------------
  // Main driver loop
  //----------------------------------------------------------------------------
  task run();
    sensor_txn t;

    wait_reset_release();

    forever begin
      gen2drv.get(t);

      if (!vif.sensor_reset_n) begin
        wait_reset_release();
        continue;
      end

      // Asynchronous start offset relative to sensor_clk
      if (t.offset_ns > 0) begin
        #(t.offset_ns * 1ns);
      end

      if (!vif.sensor_reset_n) begin
        wait_reset_release();
        continue;
      end

      // Drive waveform according to mode
      case (t.mode)
        BOUNCE: begin
          // Extra noisy contact bounces before settling HIGH
          repeat (t.bounce_count) begin
            if (!vif.sensor_reset_n) break;
            vif.sensor_in[t.zone] = 1'b1;
            @(posedge vif.sensor_clk);
            vif.sensor_in[t.zone] = 1'b0;
            @(posedge vif.sensor_clk);
          end
          if (vif.sensor_reset_n) begin
            vif.sensor_in[t.zone] = 1'b1;
            repeat (t.width_cycles) begin
              @(posedge vif.sensor_clk);
              if (!vif.sensor_reset_n) break;
            end
          end
        end

        PULSE,
        GLITCH,
        HOLD: begin
          vif.sensor_in[t.zone] = 1'b1;
          repeat (t.width_cycles) begin
            @(posedge vif.sensor_clk);
            if (!vif.sensor_reset_n) break;
          end
        end

        default: begin
          vif.sensor_in[t.zone] = 1'b0;
        end
      endcase

      // Deassert zone after pulse/glitch/bounce/hold completes
      vif.sensor_in[t.zone] = 1'b0;
      drv_count++;
      t.print("[SENSOR_DRV]");

      // Minimum 1-cycle idle gap between sequential events
      @(posedge vif.sensor_clk);
    end
  endtask

endclass : sensor_drv
