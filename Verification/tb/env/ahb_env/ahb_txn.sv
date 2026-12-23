//------------------------------------------------------------------------------
// File        : ahb_txn.sv
// Project     : Smart Home Alarm Controller (SHAC) - Verification
// Environment : ahb_env
// Simulator   : QuestaSim-64 10.6c (SystemVerilog-2012)
// Description : AHB-Lite transaction class matching Verification Plan Sec 4.4
//               and home_alarm_top.sv v1.1 (includes HBURST/HPROT/HMASTLOCK).
//------------------------------------------------------------------------------
class ahb_txn;

  //----------------------------------------------------------------------------
  // Randomized stimulus fields (driven by AHB driver)
  //----------------------------------------------------------------------------
  rand logic [31:0]  addr;      // Register address (HADDR)
  rand logic [31:0]  wdata;     // Data to be written (HWDATA)
  rand logic         hwrite;    // 1 = WRITE, 0 = READ (HWRITE)
  rand ahb_size_e    hsize;     // AHB transfer size (HSIZE)
  rand ahb_trans_e   htrans;    // AHB transfer type (HTRANS)
  rand ahb_burst_e   hburst;    // AHB burst type (HBURST)
  rand logic [3:0]   hprot;     // AHB protection control (HPROT)
  rand logic         hmastlock; // AHB locked transfer (HMASTLOCK)

  //----------------------------------------------------------------------------
  // Observed response fields (captured by AHB monitor)
  //----------------------------------------------------------------------------
  logic [31:0]       rdata;   // Data received on read (HRDATA)
  logic              hresp;   // 0 = OKAY, 1 = ERROR (HRESP)

  //----------------------------------------------------------------------------
  // Metadata (for correlation in local/global scoreboards)
  //----------------------------------------------------------------------------
  int unsigned       txn_id;
  time               timestamp;

  //----------------------------------------------------------------------------
  // Default legal-access constraints (Spec Sec 5.7 & 7.1)
  // Directed/error tests can turn off individual constraints with
  //   txn.c_valid_addr.constraint_mode(0);
  //----------------------------------------------------------------------------
  constraint c_word_aligned {
    addr[1:0] == 2'b00;
  }

  constraint c_valid_addr {
    addr inside {[REG_CONTROL : REG_VERSION]};
  }

  constraint c_default_size {
    hsize == HSIZE_WORD;
  }

  constraint c_default_trans {
    htrans == HTRANS_NONSEQ;
  }

  constraint c_default_burst {
    hburst == HBURST_SINGLE;
  }

  constraint c_default_prot {
    hprot     == 4'b0011; // Non-cacheable, non-bufferable, privileged, data
    hmastlock == 1'b0;
  }

  //----------------------------------------------------------------------------
  // Constructor
  //----------------------------------------------------------------------------
  function new(string name = "ahb_txn");
    this.addr      = 32'h0;
    this.wdata     = 32'h0;
    this.rdata     = 32'h0;
    this.hwrite    = 1'b0;
    this.hsize     = HSIZE_WORD;
    this.htrans    = HTRANS_NONSEQ;
    this.hburst    = HBURST_SINGLE;
    this.hprot     = 4'b0011;
    this.hmastlock = 1'b0;
    this.hresp     = HRESP_OKAY;
    this.txn_id    = 0;
    this.timestamp = 0;
  endfunction

  //----------------------------------------------------------------------------
  // Deep copy helper
  // Important: Always pass a copy into mailboxes so the generator mutating
  // its local handle does not overwrite a transaction waiting in the mailbox.
  //----------------------------------------------------------------------------
  function ahb_txn copy();
    ahb_txn tr = new();
    tr.addr      = this.addr;
    tr.wdata     = this.wdata;
    tr.rdata     = this.rdata;
    tr.hwrite    = this.hwrite;
    tr.hsize     = this.hsize;
    tr.htrans    = this.htrans;
    tr.hburst    = this.hburst;
    tr.hprot     = this.hprot;
    tr.hmastlock = this.hmastlock;
    tr.hresp     = this.hresp;
    tr.txn_id    = this.txn_id;
    tr.timestamp = this.timestamp;
    return tr;
  endfunction

  //----------------------------------------------------------------------------
  // Debug print helper
  //----------------------------------------------------------------------------
  function void display(string tag = "AHB_TXN");
    $display("[%0t] [%s] id=%0d %s addr=0x%03h wdata=0x%08h rdata=0x%08h size=%s trans=%s burst=%s resp=%s",
             $time, tag, txn_id,
             hwrite ? "WR" : "RD",
             addr, wdata, rdata,
             hsize.name(), htrans.name(), hburst.name(),
             (hresp == HRESP_OKAY) ? "OKAY" : "ERROR");
  endfunction

endclass : ahb_txn
