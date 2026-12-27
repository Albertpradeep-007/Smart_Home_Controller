//====================================================================
// File        : fifo_mon.sv   (env/fifo_env)
// Description : PASSIVE event-FIFO monitor.
//               The FIFO is inside the DUT and has no pins, so we watch
//               the AHB bus and capture every COMPLETED read of
//               EVENT_STATUS (0x02C) and EVENT_DATA (0x030).
//               Also runs checks that need no reference model.
// Order       : fifo_txn.sv must be compiled/included before this file.
//====================================================================
class fifo_mon;
  virtual ahb_if        vif;       // we only ever READ through mon_cb
  mailbox #(fifo_txn)   mon2sb;    // to the event scoreboard

  bit check_avail = 1;             // set 0 if the DUT has no EVENT_AVAILABLE bit

  // Counters for the end-of-test report.
  int unsigned status_reads = 0, data_reads = 0, errors = 0;

  // The AHB address phase waiting for its data phase.
  local bit          pend_valid = 0;
  local logic [31:0] pend_addr;
  local bit          pend_write;

  function new(virtual ahb_if vif, mailbox #(fifo_txn) m);
    this.vif    = vif;
    this.mon2sb = m;
  endfunction

  task run();
    forever begin
      @(vif.mon_cb);                       // sample just before each HCLK edge
      if (!vif.HRESETn) begin
        pend_valid = 0;                    // reset aborts any transfer
      end
      else if (vif.mon_cb.HREADY) begin    // bus is ready: phases advance
        if (pend_valid && !pend_write)     // a read finishes its data phase now
          complete();
        // capture the NEW address phase (NONSEQ or SEQ = HTRANS[1] is 1)
        pend_valid = vif.mon_cb.HSEL && vif.mon_cb.HTRANS[1];
        pend_addr  = vif.mon_cb.HADDR;
        pend_write = vif.mon_cb.HWRITE;
      end
    end
  endtask

  // A read whose data phase just completed. Keep only the FIFO registers.
  local function void complete();
    fifo_txn t;
    if (pend_addr != EVT_ADDR_STATUS && pend_addr != EVT_ADDR_DATA) return;

    t = new();
    t.kind        = (pend_addr == EVT_ADDR_STATUS) ? FIFO_STATUS_RD : FIFO_DATA_RD;
    t.data        = vif.mon_cb.HRDATA;
    t.resp_error  = vif.mon_cb.HRESP;
    t.sample_time = $time;

    if ($isunknown(t.data)) begin
      $error("fifo_mon: X/Z on HRDATA while reading %s", t.kind.name());
      errors++;
    end

    if (t.kind == FIFO_STATUS_RD) begin
      status_reads++;
      t.decode_status();
      check_status(t);
    end
    else
      data_reads++;

    mon2sb.put(t);
  endfunction

  // Checks that need no reference model: the status bits must agree.
  local function void check_status(fifo_txn t);
    if (t.empty && t.full) begin
      $error("fifo_mon: FIFO_EMPTY and FIFO_FULL both set"); errors++;
    end
    if (check_avail && (t.empty == t.available)) begin
      $error("fifo_mon: EMPTY=%0b but EVENT_AVAILABLE=%0b (must be opposite)",
             t.empty, t.available);
      errors++;
    end
    if (t.count > EVENT_FIFO_DEPTH) begin
      $error("fifo_mon: EVENT_COUNT %0d exceeds depth %0d", t.count, EVENT_FIFO_DEPTH);
      errors++;
    end
    if (t.empty && t.count != 0) begin
      $error("fifo_mon: FIFO_EMPTY but EVENT_COUNT=%0d", t.count); errors++;
    end
  endfunction
endclass