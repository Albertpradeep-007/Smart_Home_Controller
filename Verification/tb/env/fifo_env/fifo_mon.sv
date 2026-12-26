//------------------------------------------------------------------------------
// File        : fifo_mon.sv
// Project     : Smart Home Alarm Controller (SHAC) - Verification
// Environment : fifo_env
// Simulator   : QuestaSim-64 10.6c (SystemVerilog-2012)
// Description : Dual-clock Passive Event FIFO Monitor (Verification Plan Sec 8.5).
//               Observes writes in wr_clk (sys_clk) and reads in rd_clk (HCLK).
//               Flags overflow/underflow attempts and tracks reset epochs.
//------------------------------------------------------------------------------
class fifo_mon;

  virtual fifo_mon_if #(EVENT_WIDTH).MON vif;

  mailbox #(fifo_txn) fifo_wr2ref;
  mailbox #(fifo_txn) fifo_rd2scb;
  mailbox #(fifo_txn) fifo2global_scb;

  int unsigned        wr_epoch;
  int unsigned        rd_epoch;
  int unsigned        wr_count;
  int unsigned        rd_count;
  int unsigned        ovf_attempt_count;
  int unsigned        udf_attempt_count;

  //----------------------------------------------------------------------------
  // Constructor
  //----------------------------------------------------------------------------
  function new(virtual fifo_mon_if #(EVENT_WIDTH).MON vif,
               mailbox #(fifo_txn) fifo_wr2ref,
               mailbox #(fifo_txn) fifo_rd2scb,
               mailbox #(fifo_txn) fifo2global_scb = null);
    this.vif               = vif;
    this.fifo_wr2ref       = fifo_wr2ref;
    this.fifo_rd2scb       = fifo_rd2scb;
    this.fifo2global_scb   = fifo2global_scb;
    this.wr_epoch          = 0;
    this.rd_epoch          = 0;
    this.wr_count          = 0;
    this.rd_count          = 0;
    this.ovf_attempt_count = 0;
    this.udf_attempt_count = 0;
  endfunction

  //----------------------------------------------------------------------------
  // Write-domain monitor (sys_clk)
  //----------------------------------------------------------------------------
  task mon_writes();
    fifo_txn tr;
    bit      in_reset;

    in_reset = 1'b1;

    forever begin
      @(vif.wr_mon_cb);

      if (!vif.wr_mon_cb.wr_reset_n) begin
        if (!in_reset) begin
          wr_epoch++;
          in_reset = 1'b1;
        end
        continue;
      end
      in_reset = 1'b0;

      if (vif.wr_mon_cb.wr_en === 1'b1) begin
        if (vif.wr_mon_cb.full === 1'b1) begin
          ovf_attempt_count++;
          $display("[%0t] [FIFO_MON] Write ignored while FULL (overflow check) data=0x%08h",
                   $time, vif.wr_mon_cb.wr_data);
        end else begin
          tr             = new();
          tr.event_data  = vif.wr_mon_cb.wr_data;
          tr.is_write    = 1'b1;
          tr.full        = vif.wr_mon_cb.full;
          tr.empty       = 1'b0;
          tr.timestamp   = $time;
          tr.reset_epoch = wr_epoch;
          wr_count++;
          tr.display("FIFO_MON_WR");
          if (fifo_wr2ref != null) fifo_wr2ref.put(tr.copy());
        end
      end
    end
  endtask

  //----------------------------------------------------------------------------
  // Read-domain monitor (HCLK)
  //----------------------------------------------------------------------------
  task mon_reads();
    fifo_txn tr;
    bit      in_reset;

    in_reset = 1'b1;

    forever begin
      @(vif.rd_mon_cb);

      if (!vif.rd_mon_cb.rd_reset_n) begin
        if (!in_reset) begin
          rd_epoch++;
          in_reset = 1'b1;
        end
        continue;
      end
      in_reset = 1'b0;

      if (vif.rd_mon_cb.rd_en === 1'b1) begin
        if (vif.rd_mon_cb.empty === 1'b1) begin
          udf_attempt_count++;
          $display("[%0t] [FIFO_MON] Read ignored while EMPTY (underflow check)", $time);
        end else begin
          tr             = new();
          tr.event_data  = vif.rd_mon_cb.rd_data;
          tr.is_write    = 1'b0;
          tr.full        = 1'b0;
          tr.empty       = vif.rd_mon_cb.empty;
          tr.timestamp   = $time;
          tr.reset_epoch = rd_epoch;
          rd_count++;
          tr.display("FIFO_MON_RD");
          if (fifo_rd2scb     != null) fifo_rd2scb.put(tr.copy());
          if (fifo2global_scb != null) fifo2global_scb.put(tr.copy());
        end
      end
    end
  endtask

  //----------------------------------------------------------------------------
  // Run both write and read monitors concurrently
  //----------------------------------------------------------------------------
  task run();
    fork
      mon_writes();
      mon_reads();
    join
  endtask

endclass : fifo_mon
