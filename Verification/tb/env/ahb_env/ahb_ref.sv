//------------------------------------------------------------------------------
// File        : ahb_ref.sv
// Project     : Smart Home Alarm Controller (SHAC) - Verification
// Environment : ahb_env
// Simulator   : QuestaSim-64 10.6c (SystemVerilog-2012)
// Description : AHB-Lite Register Reference Model (Verification Plan Sec 4.2).
//               Tracks software-visible register state (Spec Sec 7.1),
//               enforces RO protection, RW1C clearing, CONTROL command pulse
//               semantics, and predicts OKAY / ERROR responses for invalid,
//               misaligned, or unsupported-size transfers.
//------------------------------------------------------------------------------
class ahb_ref;

  mailbox #(ahb_txn) ahb_mon2ref;
  mailbox #(ahb_txn) ahb_ref2scb;

  // Shadow register model indexed by byte offset
  logic [31:0] regs [logic [31:0]];

  //----------------------------------------------------------------------------
  // Constructor
  //----------------------------------------------------------------------------
  function new(mailbox #(ahb_txn) ahb_mon2ref,
               mailbox #(ahb_txn) ahb_ref2scb);
    this.ahb_mon2ref = ahb_mon2ref;
    this.ahb_ref2scb = ahb_ref2scb;
    reset();
  endfunction

  //----------------------------------------------------------------------------
  // Reset shadow registers to documented defaults
  //----------------------------------------------------------------------------
  function void reset();
    regs[REG_CONTROL]        = 32'h0;
    regs[REG_STATUS]         = 32'h0;
    regs[REG_ENTRY_DELAY]    = 32'h0;
    regs[REG_EXIT_DELAY]     = 32'h0;
    regs[REG_ALARM_DURATION] = 32'h0;
    regs[REG_PIN_CONFIG]     = 32'h0;
    regs[REG_ZONE_ENABLE]    = 32'h0;
    regs[REG_ZONE_BYPASS]    = 32'h0;
    regs[REG_ZONE_STATUS]    = 32'h0;
    regs[REG_ZONE_FAULT]     = 32'h0;
    regs[REG_ALARM_STATUS]   = 32'h0;
    regs[REG_EVENT_STATUS]   = 32'h0000_0001; // FIFO_EMPTY = 1 after reset
    regs[REG_EVENT_DATA]     = 32'h0;
    regs[REG_IRQ_STATUS]     = 32'h0;
    regs[REG_IRQ_ENABLE]     = 32'h0;
    regs[REG_VERSION]        = 32'h0;
    for (int i = 0; i < NUM_ZONE_TYPE_REGS; i++)
      regs[REG_ZONE_TYPE_0 + 32'(4*i)] = 32'h0;
  endfunction

  //----------------------------------------------------------------------------
  // Access-type helpers (Spec Sec 7.1)
  //----------------------------------------------------------------------------
  function bit is_valid_addr(logic [31:0] addr);
    return regs.exists(addr);
  endfunction

  function bit is_read_only(logic [31:0] addr);
    return (addr == REG_STATUS)       ||
           (addr == REG_ZONE_STATUS)  ||
           (addr == REG_ALARM_STATUS) ||
           (addr == REG_EVENT_STATUS) ||
           (addr == REG_EVENT_DATA)   ||
           (addr == REG_VERSION);
  endfunction

  function bit is_rw1c(logic [31:0] addr);
    return (addr == REG_IRQ_STATUS) ||
           (addr == REG_ZONE_FAULT);
  endfunction

  //----------------------------------------------------------------------------
  // Main reference model loop
  //----------------------------------------------------------------------------
  task run();
    ahb_txn obs_tr;
    ahb_txn exp_tr;

    forever begin
      ahb_mon2ref.get(obs_tr);
      exp_tr = obs_tr.copy();

      // Protocol / access error checks (Spec Sec 5.7, Tests AHB_07/08/09)
      if ((obs_tr.addr[1:0] != 2'b00) ||
          (obs_tr.hsize != HSIZE_WORD) ||
          (!is_valid_addr(obs_tr.addr))) begin
        exp_tr.hresp = HRESP_ERROR;
        exp_tr.rdata = 32'h0;
      end else begin
        exp_tr.hresp = HRESP_OKAY;

        if (obs_tr.hwrite) begin
          if (obs_tr.addr == REG_CONTROL) begin
            // Command bits generate one-shot events; do not stay latched
            regs[REG_CONTROL] = 32'h0;
          end else if (is_rw1c(obs_tr.addr)) begin
            // Write-One-to-Clear: writing 1 clears bit, 0 leaves unchanged
            regs[obs_tr.addr] = regs[obs_tr.addr] & ~obs_tr.wdata;
          end else if (!is_read_only(obs_tr.addr)) begin
            regs[obs_tr.addr] = obs_tr.wdata;
          end
          // Writes to read-only registers are ignored
        end else begin
          exp_tr.rdata = regs[obs_tr.addr];
        end
      end

      ahb_ref2scb.put(exp_tr);
    end
  endtask

endclass : ahb_ref
