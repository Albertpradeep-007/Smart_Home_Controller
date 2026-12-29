//------------------------------------------------------------------------------
// File        : fifo_ref.sv
// Project     : Smart Home Alarm Controller (SHAC) - Verification
// Environment : fifo_env (passive, AHB-observed)
// Description : Lightweight reference state tracker for Jasmeen's AHB-based
//               fifo_mon / fifo_txn. Tracks the most recent EVENT_STATUS
//               snapshot (0x02C) and counts observed FIFO register reads.
//------------------------------------------------------------------------------
class fifo_ref;

  bit          has_status;
  bit          last_empty;
  bit          last_full;
  bit          last_overflow;
  bit          last_available;
  int unsigned last_count;
  int unsigned status_reads;
  int unsigned data_reads;

  function new();
    reset();
  endfunction

  function void reset();
    has_status     = 1'b0;
    last_empty     = 1'b1;
    last_full      = 1'b0;
    last_overflow  = 1'b0;
    last_available = 1'b0;
    last_count     = 0;
    status_reads   = 0;
    data_reads     = 0;
  endfunction

  function void observe(fifo_txn tr);
    if (tr.kind == FIFO_STATUS_RD) begin
      has_status     = 1'b1;
      last_empty     = tr.empty;
      last_full      = tr.full;
      last_overflow  = tr.overflow;
      last_available = tr.available;
      last_count     = tr.count;
      status_reads++;
    end else begin
      data_reads++;
      if (has_status && !last_empty && last_count > 0)
        last_count--;
    end
  endfunction

endclass : fifo_ref
