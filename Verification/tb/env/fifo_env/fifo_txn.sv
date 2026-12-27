//====================================================================
// File        : fifo_txn.sv   (env/fifo_env)
// Description : One observed read of the event FIFO registers.
// Note        : PASSIVE block - nothing here ever drives a signal.
// Needs       : alarm_cfg_pkg (EVENT_FIFO_DEPTH) visible in the including package.
//====================================================================

// Register addresses (spec 7.1). Assumes the slave base address is 0.
localparam logic [31:0] EVT_ADDR_STATUS = 32'h0000_002C;
localparam logic [31:0] EVT_ADDR_DATA   = 32'h0000_0030;

// EVENT_STATUS bit positions. Spec 7.7 calls these "recommended fields",
// so CONFIRM them with the design team.
localparam int EVT_ST_EMPTY    = 0;
localparam int EVT_ST_FULL     = 1;
localparam int EVT_ST_OVERFLOW = 2;
localparam int EVT_ST_AVAIL    = 3;
localparam int EVT_ST_CNT_LO   = 8;    // EVENT_COUNT is optional in the spec
localparam int EVT_ST_CNT_HI   = 15;

typedef enum {FIFO_STATUS_RD, FIFO_DATA_RD} fifo_kind_e;

class fifo_txn;
  fifo_kind_e  kind;          // which register was read
  logic [31:0] data;          // raw value returned on HRDATA
  bit          resp_error;    // HRESP was ERROR for this read
  time         sample_time;   // simulation time of the sample

  // Decoded EVENT_STATUS fields (valid only when kind == FIFO_STATUS_RD)
  bit          empty, full, overflow, available;
  int unsigned count;

  function void decode_status();
    empty     = data[EVT_ST_EMPTY];
    full      = data[EVT_ST_FULL];
    overflow  = data[EVT_ST_OVERFLOW];
    available = data[EVT_ST_AVAIL];
    count     = data[EVT_ST_CNT_HI:EVT_ST_CNT_LO];
  endfunction

  function void print(string tag = "");
    if (kind == FIFO_STATUS_RD)
      $display("%s t=%0t STATUS=0x%08h empty=%0b full=%0b overflow=%0b avail=%0b count=%0d",
               tag, sample_time, data, empty, full, overflow, available, count);
    else
      $display("%s t=%0t EVENT_DATA=0x%08h resp_error=%0b",
               tag, sample_time, data, resp_error);
  endfunction
endclass