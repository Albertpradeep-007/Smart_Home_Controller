//------------------------------------------------------------------------------
// File        : alarm_ref.sv
// Project     : Smart Home Alarm Controller (SHAC) - Verification
// Environment : alarm_env
// Simulator   : QuestaSim-64 10.6c (SystemVerilog-2012)
// Description : Alarm FSM & Priority Reference Model (Verification Plan Sec 7).
//               Implements priority resolution:
//                 FIRE > PANIC > PERIMETER > MOTION > ENTRY_TIMEOUT
//               and alarm latching until authenticated disarm/clear.
//------------------------------------------------------------------------------
class alarm_ref;

  mailbox #(alarm_txn) alarm_ref2scb;

  // Predicted FSM state & latched outputs
  fsm_state_e          state;
  alarm_reason_e       latched_reason;
  logic [ZONE_ID_W-1:0] latched_zone;
  bit                  alarm_active;
  bit                  fire_alarm;
  bit                  panic_alarm;

  //----------------------------------------------------------------------------
  // Constructor
  //----------------------------------------------------------------------------
  function new(mailbox #(alarm_txn) alarm_ref2scb);
    this.alarm_ref2scb = alarm_ref2scb;
    reset();
  endfunction

  //----------------------------------------------------------------------------
  // Reset FSM model to DISARMED
  //----------------------------------------------------------------------------
  function void reset();
    state          = ST_DISARMED;
    latched_reason = RSN_NONE;
    latched_zone   = '0;
    alarm_active   = 1'b0;
    fire_alarm     = 1'b0;
    panic_alarm    = 1'b0;
  endfunction

  //----------------------------------------------------------------------------
  // Priority resolver (Spec Sec 2.6 & PDF Sec 5 truth table)
  // Evaluates qualified, state-eligible alarm event flags.
  //----------------------------------------------------------------------------
  function alarm_reason_e resolve_priority(input bit fire_ev,
                                           input bit panic_ev,
                                           input bit perimeter_ev,
                                           input bit motion_ev,
                                           input bit entry_timeout_ev);
    if (fire_ev)               return RSN_FIRE;
    else if (panic_ev)         return RSN_PANIC;
    else if (perimeter_ev)     return RSN_PERIMETER;
    else if (motion_ev)        return RSN_MOTION;
    else if (entry_timeout_ev) return RSN_ENTRY_TIMEOUT;
    else                       return RSN_NONE;
  endfunction

  //----------------------------------------------------------------------------
  // Emit a predicted transaction snapshot to local scoreboard
  //----------------------------------------------------------------------------
  task emit_snapshot(input fsm_state_e prev_state);
    alarm_txn exp_tr = new();
    exp_tr.current_state = prev_state;
    exp_tr.next_state    = state;
    exp_tr.alarm_reason  = latched_reason;
    exp_tr.zone_id       = latched_zone;
    exp_tr.alarm_active  = alarm_active;
    exp_tr.siren         = alarm_active;
    exp_tr.strobe        = alarm_active;
    exp_tr.fire_alarm    = fire_alarm;
    exp_tr.panic_alarm   = panic_alarm;
    exp_tr.timestamp     = $time;
    if (alarm_ref2scb != null) alarm_ref2scb.put(exp_tr);
  endtask

  //----------------------------------------------------------------------------
  // Step FSM based on high-level stimulus events (called by env / global_ref)
  //----------------------------------------------------------------------------
  task step(input bit arm_stay_req       = 1'b0,
            input bit arm_away_req       = 1'b0,
            input bit exit_timer_exp     = 1'b0,
            input bit target_away        = 1'b0,
            input bit entry_zone_ev      = 1'b0,
            input bit entry_timer_exp    = 1'b0,
            input bit perimeter_ev       = 1'b0,
            input bit motion_ev          = 1'b0,
            input bit fire_ev            = 1'b0,
            input bit panic_ev           = 1'b0,
            input bit fault_ev           = 1'b0,
            input bit auth_disarm_req    = 1'b0,
            input bit auth_clear_req     = 1'b0,
            input logic [ZONE_ID_W-1:0] zone = '0);
    fsm_state_e    prev_state;
    alarm_reason_e rsn;
    bit            elig_perim;
    bit            elig_motion;
    bit            elig_entry_to;

    prev_state    = state;
    elig_perim    = perimeter_ev && ((state == ST_ARMED_STAY) || (state == ST_ARMED_AWAY) || (state == ST_ENTRY_DELAY));
    elig_motion   = motion_ev    && ((state == ST_ARMED_AWAY) || (state == ST_ENTRY_DELAY));
    elig_entry_to = entry_timer_exp && (state == ST_ENTRY_DELAY);

    // Priority evaluation (FIRE & PANIC always active even when DISARMED)
    rsn = resolve_priority(fire_ev, panic_ev, elig_perim, elig_motion, elig_entry_to);

    if (rsn != RSN_NONE) begin
      state        = ST_ALARM;
      alarm_active = 1'b1;
      if (rsn > latched_reason) begin
        latched_reason = rsn;
        latched_zone   = zone;
      end
      if (fire_ev)  fire_alarm  = 1'b1;
      if (panic_ev) panic_alarm = 1'b1;
    end else if (auth_disarm_req) begin
      reset();
    end else if (auth_clear_req && (state == ST_ALARM)) begin
      reset();
    end else begin
      case (state)
        ST_DISARMED: begin
          if (arm_stay_req || arm_away_req) state = ST_EXIT_DELAY;
          else if (fault_ev)                state = ST_FAULT;
        end
        ST_EXIT_DELAY: begin
          if (exit_timer_exp) state = target_away ? ST_ARMED_AWAY : ST_ARMED_STAY;
        end
        ST_ARMED_STAY,
        ST_ARMED_AWAY: begin
          if (entry_zone_ev) state = ST_ENTRY_DELAY;
          else if (fault_ev) state = ST_FAULT;
        end
        ST_ENTRY_DELAY: begin
          if (fault_ev) state = ST_FAULT;
        end
        ST_ALARM: begin
          // Alarm remains latched until authenticated disarm/clear
          state = ST_ALARM;
        end
        ST_FAULT: begin
          if (auth_clear_req) state = ST_DISARMED;
        end
        default: state = ST_DISARMED;
      endcase
    end

    if (state != prev_state) begin
      emit_snapshot(prev_state);
    end
  endtask

endclass : alarm_ref
