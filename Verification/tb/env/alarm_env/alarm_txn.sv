//------------------------------------------------------------------------------
// File        : alarm_txn.sv
// Project     : Smart Home Alarm Controller (SHAC) - Verification
// Environment : alarm_env
// Simulator   : QuestaSim-64 10.6c (SystemVerilog-2012)
// Description : Alarm FSM transaction class matching Verification Plan Sec 7.4
//               and home_alarm_top.sv v1.1 (includes fire_alarm & panic_alarm).
//------------------------------------------------------------------------------
class alarm_txn;

  //----------------------------------------------------------------------------
  // FSM / Alarm fields
  //----------------------------------------------------------------------------
  fsm_state_e               current_state;
  fsm_state_e               next_state;
  alarm_reason_e            alarm_reason;
  logic [ZONE_ID_W-1:0]     zone_id;

  // Output signals (from alarm_if)
  logic                     alarm_active;
  logic                     siren;
  logic                     strobe;
  logic                     fire_alarm;
  logic                     panic_alarm;

  // Metadata
  int unsigned              txn_id;
  time                      timestamp;

  //----------------------------------------------------------------------------
  // Constructor
  //----------------------------------------------------------------------------
  function new();
    this.current_state = ST_DISARMED;
    this.next_state    = ST_DISARMED;
    this.alarm_reason  = RSN_NONE;
    this.zone_id       = '0;
    this.alarm_active  = 1'b0;
    this.siren         = 1'b0;
    this.strobe        = 1'b0;
    this.fire_alarm    = 1'b0;
    this.panic_alarm   = 1'b0;
    this.txn_id        = 0;
    this.timestamp     = 0;
  endfunction

  //----------------------------------------------------------------------------
  // Deep copy helper
  //----------------------------------------------------------------------------
  function alarm_txn copy();
    alarm_txn tr = new();
    tr.current_state = this.current_state;
    tr.next_state    = this.next_state;
    tr.alarm_reason  = this.alarm_reason;
    tr.zone_id       = this.zone_id;
    tr.alarm_active  = this.alarm_active;
    tr.siren         = this.siren;
    tr.strobe        = this.strobe;
    tr.fire_alarm    = this.fire_alarm;
    tr.panic_alarm   = this.panic_alarm;
    tr.txn_id        = this.txn_id;
    tr.timestamp     = this.timestamp;
    return tr;
  endfunction

  //----------------------------------------------------------------------------
  // Debug print helper
  //----------------------------------------------------------------------------
  function void display(string tag = "ALARM_TXN");
    $display("[%0t] [%s] id=%0d cur=%s nxt=%s rsn=%s zone=%0d act=%0b siren=%0b strobe=%0b fire=%0b panic=%0b",
             $time, tag, txn_id,
             current_state.name(), next_state.name(), alarm_reason.name(),
             zone_id, alarm_active, siren, strobe, fire_alarm, panic_alarm);
  endfunction

endclass : alarm_txn
