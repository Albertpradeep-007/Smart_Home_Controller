//------------------------------------------------------------------------------
// File        : ahb_drv.sv
// Project     : Smart Home Alarm Controller (SHAC) - Verification
// Environment : ahb_env
// Simulator   : QuestaSim-64 10.6c (SystemVerilog-2012)
// Description : AHB-Lite Master Driver.
//               Pulls ahb_txn objects from ahb_gen2drv and drives the DUT
//               slave via virtual interface ahb_if.DRV.
//               Handles address phase -> data phase pipelining, wait states
//               (HREADYOUT == 0), back-to-back transfers, and reset recovery.
//------------------------------------------------------------------------------
class ahb_drv;

  virtual ahb_if.DRV vif;
  mailbox #(ahb_txn) ahb_gen2drv;

  int unsigned       drv_count;

  //----------------------------------------------------------------------------
  // Constructor
  //----------------------------------------------------------------------------
  function new(virtual ahb_if.DRV vif, mailbox #(ahb_txn) ahb_gen2drv);
    this.vif         = vif;
    this.ahb_gen2drv = ahb_gen2drv;
    this.drv_count   = 0;
  endfunction

  //----------------------------------------------------------------------------
  // Drive bus to safe IDLE state (called at reset and when queue is empty)
  //----------------------------------------------------------------------------
  task drive_idle();
    vif.drv_cb.HSEL      <= 1'b0;
    vif.drv_cb.HADDR     <= 32'h0;
    vif.drv_cb.HTRANS    <= HTRANS_IDLE;
    vif.drv_cb.HWRITE    <= 1'b0;
    vif.drv_cb.HSIZE     <= HSIZE_WORD;
    vif.drv_cb.HBURST    <= HBURST_SINGLE;
    vif.drv_cb.HPROT     <= 4'b0011;
    vif.drv_cb.HMASTLOCK <= 1'b0;
    vif.drv_cb.HWDATA    <= 32'h0;
    vif.drv_cb.HREADY    <= 1'b1;
  endtask

  //----------------------------------------------------------------------------
  // Wait for active-low reset deassertion
  //----------------------------------------------------------------------------
  task wait_reset_release();
    drive_idle();
    while (!vif.HRESETn) begin
      @(vif.drv_cb);
      drive_idle();
    end
  endtask

  //----------------------------------------------------------------------------
  // Main driver loop (pipelined address/data phases with back-to-back support)
  //----------------------------------------------------------------------------
  task run();
    ahb_txn cur_tr;
    ahb_txn next_tr;
    bit     has_next;

    wait_reset_release();

    forever begin
      ahb_gen2drv.get(cur_tr);

      // Align to HCLK edge before driving address phase so clocking-block
      // output skew never gets overwritten before the DUT samples HSEL=1.
      @(vif.drv_cb);

      // Process chain of back-to-back transactions without idle bubbles
      forever begin
        if (!vif.HRESETn) begin
          $display("[%0t] [AHB_DRV] Reset asserted during transfer id=%0d — recovering",
                   $time, cur_tr.txn_id);
          wait_reset_release();
          break;
        end

        // ---------- ADDRESS PHASE ----------
        vif.drv_cb.HSEL      <= 1'b1;
        vif.drv_cb.HADDR     <= cur_tr.addr;
        vif.drv_cb.HTRANS    <= cur_tr.htrans;
        vif.drv_cb.HWRITE    <= cur_tr.hwrite;
        vif.drv_cb.HSIZE     <= cur_tr.hsize;
        vif.drv_cb.HBURST    <= cur_tr.hburst;
        vif.drv_cb.HPROT     <= cur_tr.hprot;
        vif.drv_cb.HMASTLOCK <= cur_tr.hmastlock;
        vif.drv_cb.HREADY    <= 1'b1;

        @(vif.drv_cb);

        // Wait if slave was not ready to accept address phase
        while (vif.HRESETn && (vif.drv_cb.HREADYOUT !== 1'b1)) begin
          @(vif.drv_cb);
        end

        if (!vif.HRESETn) begin
          wait_reset_release();
          break;
        end

        // ---------- DATA PHASE (and optional pipelined next ADDRESS PHASE) ----------
        if (cur_tr.hwrite)
          vif.drv_cb.HWDATA <= cur_tr.wdata;
        else
          vif.drv_cb.HWDATA <= 32'h0;

        // Peek ahead: if another txn is ready, pipeline its address phase now
        has_next = ahb_gen2drv.try_get(next_tr);
        if (has_next) begin
          vif.drv_cb.HSEL      <= 1'b1;
          vif.drv_cb.HADDR     <= next_tr.addr;
          vif.drv_cb.HTRANS    <= next_tr.htrans;
          vif.drv_cb.HWRITE    <= next_tr.hwrite;
          vif.drv_cb.HSIZE     <= next_tr.hsize;
          vif.drv_cb.HBURST    <= next_tr.hburst;
          vif.drv_cb.HPROT     <= next_tr.hprot;
          vif.drv_cb.HMASTLOCK <= next_tr.hmastlock;
          vif.drv_cb.HREADY    <= 1'b1;
        end else begin
          vif.drv_cb.HSEL      <= 1'b0;
          vif.drv_cb.HTRANS    <= HTRANS_IDLE;
          vif.drv_cb.HREADY    <= 1'b1;
        end

        // Advance clock and honor slave wait states (HREADYOUT == 0)
        @(vif.drv_cb);
        while (vif.HRESETn && (vif.drv_cb.HREADYOUT !== 1'b1)) begin
          @(vif.drv_cb);
        end

        cur_tr.timestamp = $time;
        if (!cur_tr.hwrite)
          cur_tr.rdata = vif.drv_cb.HRDATA;
        cur_tr.hresp = vif.drv_cb.HRESP;
        drv_count++;

        cur_tr.display("AHB_DRV");

        if (!vif.HRESETn) begin
          wait_reset_release();
          break;
        end

        if (has_next) begin
          cur_tr = next_tr;
        end else begin
          drive_idle();
          break;
        end
      end
    end
  endtask

endclass : ahb_drv
