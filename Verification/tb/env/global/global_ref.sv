//------------------------------------------------------------------------------
// File        : global_ref.sv
// Project     : Smart Home Alarm Controller (SHAC) - Verification
// Environment : global
// Simulator   : QuestaSim-64 10.6c (SystemVerilog-2012)
// Description : Global Reference Model (Verification Plan Sec 11.3 & 11.5).
//               Coordinates cross-environment state updates when AHB writes
//               configure PIN, IRQ, or CONTROL commands, and pushes expected
//               global_txn records to ref2global_scb.
//------------------------------------------------------------------------------
class global_ref;

  // Input mailboxes from active monitors
  mailbox #(ahb_txn)    ahb2global_ref;
  mailbox #(pin_txn)    pin2global_ref;

  // Output mailbox to global scoreboard
  mailbox #(global_txn) ref2global_scb;

  // Optional handles to sub-environment reference models for coordination
  pin_ref               pin_rm;
  alarm_ref             alarm_rm;
  irq_ref               irq_rm;

  int unsigned          corr_count;

  //----------------------------------------------------------------------------
  // Constructor
  //----------------------------------------------------------------------------
  function new(mailbox #(ahb_txn)    ahb2global_ref,
               mailbox #(pin_txn)    pin2global_ref,
               mailbox #(global_txn) ref2global_scb,
               pin_ref               pin_rm   = null,
               alarm_ref             alarm_rm = null,
               irq_ref               irq_rm   = null);
    this.ahb2global_ref = ahb2global_ref;
    this.pin2global_ref = pin2global_ref;
    this.ref2global_scb = ref2global_scb;
    this.pin_rm         = pin_rm;
    this.alarm_rm       = alarm_rm;
    this.irq_rm         = irq_rm;
    this.corr_count     = 0;
  endfunction

  //----------------------------------------------------------------------------
  // Process AHB configuration writes and propagate across domain models
  //----------------------------------------------------------------------------
  task mon_ahb_cfg();
    ahb_txn    tr;
    global_txn gtr;

    forever begin
      ahb2global_ref.get(tr);

      // Forward AHB transaction snapshot to global scoreboard
      gtr         = new(RSP_AHB);
      gtr.corr_id = corr_count++;
      gtr.ahb_tr  = tr.copy();
      if (ref2global_scb != null) ref2global_scb.put(gtr);

      if (tr.hwrite && (tr.hresp == HRESP_OKAY)) begin
        case (tr.addr)
          REG_PIN_CONFIG: begin
            if (pin_rm != null)
              pin_rm.set_configured_pin(tr.wdata[PIN_WIDTH-1:0]);
          end
          REG_IRQ_ENABLE: begin
            if (irq_rm != null)
              irq_rm.write_enable(tr.wdata);
          end
          REG_IRQ_STATUS: begin
            if (irq_rm != null)
              irq_rm.write_rw1c_clear(tr.wdata);
          end
          REG_CONTROL: begin
            if (alarm_rm != null) begin
              alarm_rm.step(
                .arm_stay_req   (tr.wdata[CTRL_ARM_STAY_BIT]),
                .arm_away_req   (tr.wdata[CTRL_ARM_AWAY_BIT]),
                .auth_disarm_req(tr.wdata[CTRL_DISARM_BIT]),
                .auth_clear_req (tr.wdata[CTRL_CLEAR_ALARM_BIT])
              );
            end
          end
          default: ;
        endcase
      end
    end
  endtask

  //----------------------------------------------------------------------------
  // Track PIN submissions at the global level
  //----------------------------------------------------------------------------
  task mon_pin_ev();
    pin_txn tr;
    forever begin
      pin2global_ref.get(tr);
      // Hook: correlate authenticated PIN submission with alarm_rm disarm
    end
  endtask

  //----------------------------------------------------------------------------
  // Run global reference model threads
  //----------------------------------------------------------------------------
  task run();
    fork
      if (ahb2global_ref != null) mon_ahb_cfg();
      if (pin2global_ref != null) mon_pin_ev();
    join
  endtask

endclass : global_ref
