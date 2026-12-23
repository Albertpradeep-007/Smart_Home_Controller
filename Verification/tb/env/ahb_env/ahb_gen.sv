//------------------------------------------------------------------------------
// File        : ahb_gen.sv
// Project     : Smart Home Alarm Controller (SHAC) - Verification
// Environment : ahb_env
// Simulator   : QuestaSim-64 10.6c (SystemVerilog-2012)
// Description : AHB-Lite Generator class.
//               Supports both constrained-random generation and directed
//               register read/write helper tasks. Sends cloned ahb_txn handles
//               to the driver via parameterized mailbox ahb_gen2drv.
//------------------------------------------------------------------------------
class ahb_gen;

  // Mailbox to AHB Driver (Verification Plan Sec 4.5)
  mailbox #(ahb_txn) ahb_gen2drv;

  // Number of random transactions to generate in run()
  int unsigned       num_txns;

  // Running transaction ID counter
  int unsigned       txn_count;

  // Handshake event signaled when random run() finishes
  event              gen_done;

  //----------------------------------------------------------------------------
  // Constructor
  //----------------------------------------------------------------------------
  function new(mailbox #(ahb_txn) ahb_gen2drv, int unsigned num_txns = 10);
    this.ahb_gen2drv = ahb_gen2drv;
    this.num_txns    = num_txns;
    this.txn_count   = 0;
  endfunction

  //----------------------------------------------------------------------------
  // Constrained-random stimulus loop
  //----------------------------------------------------------------------------
  task run();
    ahb_txn tr;

    for (int unsigned i = 0; i < num_txns; i++) begin
      tr = new();
      if (!tr.randomize()) begin
        $fatal(1, "[AHB_GEN] Randomization failed at iteration %0d", i);
      end
      tr.txn_id = txn_count++;
      tr.display("AHB_GEN_RAND");
      ahb_gen2drv.put(tr.copy());
    end

    -> gen_done;
  endtask

  //----------------------------------------------------------------------------
  // Directed helper: single register WRITE
  //----------------------------------------------------------------------------
  task send_write(input logic [31:0] addr,
                  input logic [31:0] data,
                  input ahb_size_e   size  = HSIZE_WORD,
                  input ahb_trans_e  trans = HTRANS_NONSEQ);
    ahb_txn tr = new();
    tr.addr   = addr;
    tr.wdata  = data;
    tr.hwrite = 1'b1;
    tr.hsize  = size;
    tr.htrans = trans;
    tr.txn_id = txn_count++;
    tr.display("AHB_GEN_DIR");
    ahb_gen2drv.put(tr.copy());
  endtask

  //----------------------------------------------------------------------------
  // Directed helper: single register READ
  //----------------------------------------------------------------------------
  task send_read(input logic [31:0] addr,
                 input ahb_size_e   size  = HSIZE_WORD,
                 input ahb_trans_e  trans = HTRANS_NONSEQ);
    ahb_txn tr = new();
    tr.addr   = addr;
    tr.wdata  = 32'h0;
    tr.hwrite = 1'b0;
    tr.hsize  = size;
    tr.htrans = trans;
    tr.txn_id = txn_count++;
    tr.display("AHB_GEN_DIR");
    ahb_gen2drv.put(tr.copy());
  endtask

  //----------------------------------------------------------------------------
  // Directed helper: send an illegal/error transaction (for AHB_07/08/09)
  // Example: invalid address, misaligned address, or non-word transfer size.
  //----------------------------------------------------------------------------
  task send_raw(input ahb_txn tr);
    tr.txn_id = txn_count++;
    tr.display("AHB_GEN_RAW");
    ahb_gen2drv.put(tr.copy());
  endtask

endclass : ahb_gen
