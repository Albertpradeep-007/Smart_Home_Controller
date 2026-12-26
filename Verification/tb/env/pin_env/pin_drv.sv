//------------------------------------------------------------------------------
// File        : pin_drv.sv
// Project     : Smart Home Alarm Controller (SHAC) - Verification
// Environment : pin_env
// Simulator   : QuestaSim-64 10.6c (SystemVerilog-2012)
// Description : PIN Authentication Driver.
//               Drives pin_valid and pin_code onto pin_if.DRV, respecting
//               sys_reset_n and the pin_ready handshake (home_alarm_top v1.1).
//------------------------------------------------------------------------------
class pin_drv;

  virtual pin_if.DRV vif;
  mailbox #(pin_txn) pin_gen2drv;
  int unsigned       drv_count;

  //----------------------------------------------------------------------------
  // Constructor
  //----------------------------------------------------------------------------
  function new(virtual pin_if.DRV vif, mailbox #(pin_txn) pin_gen2drv);
    this.vif         = vif;
    this.pin_gen2drv = pin_gen2drv;
    this.drv_count   = 0;
  endfunction

  //----------------------------------------------------------------------------
  // Drive keypad interface to idle
  //----------------------------------------------------------------------------
  task drive_idle();
    vif.drv_cb.pin_valid <= 1'b0;
    vif.drv_cb.pin_code  <= '0;
  endtask

  //----------------------------------------------------------------------------
  // Wait for active-low reset deassertion
  //----------------------------------------------------------------------------
  task wait_reset_release();
    drive_idle();
    while (!vif.sys_reset_n) begin
      @(vif.drv_cb);
      drive_idle();
    end
  endtask

  //----------------------------------------------------------------------------
  // Main driver loop
  //----------------------------------------------------------------------------
  task run();
    pin_txn tr;

    wait_reset_release();

    forever begin
      pin_gen2drv.get(tr);

      // Insert requested idle gap cycles between submissions
      repeat (tr.gap_cycles) begin
        if (!vif.sys_reset_n) begin
          wait_reset_release();
          break;
        end
        drive_idle();
        @(vif.drv_cb);
      end

      if (!vif.sys_reset_n) begin
        wait_reset_release();
        continue;
      end

      // Drive PIN submission
      vif.drv_cb.pin_valid <= tr.pin_valid;
      vif.drv_cb.pin_code  <= tr.pin_code;

      // Hold until handshake completes when pin_valid == 1
      @(vif.drv_cb);
      if (tr.pin_valid) begin
        while (vif.sys_reset_n && (vif.drv_cb.pin_ready !== 1'b1)) begin
          @(vif.drv_cb);
        end
      end

      tr.pin_ready    = vif.drv_cb.pin_ready;
      tr.attempt_time = $time;
      drv_count++;
      tr.display("PIN_DRV");

      // Return to idle for one cycle between back-to-back entries
      drive_idle();
      if (!vif.sys_reset_n)
        wait_reset_release();
    end
  endtask

endclass : pin_drv
