// System alarm policy. Emergency latches are independent of reason reporting.
module alarm_fsm #(parameter int N=8, TW=24)(
  input logic clk, rst_n, tick,
  input logic arm_stay, arm_away, auth_good, clear_fault,
  input logic [N-1:0] entry_active, perim_active, motion_active,
  input logic [N-1:0] fire_active, panic_active, entry_open, perim_open,
  input logic [4:0] first_entry, first_fire, first_panic, candidate_zone,
  input logic [2:0] candidate_reason,
  input logic [TW-1:0] entry_cfg, exit_cfg, duration_cfg,
  output alarm_pkg::state_t state,
  output logic away_mode, burg, fire_alarm, panic_alarm,
  output logic [2:0] burg_reason,
  output logic [4:0] burg_zone, fire_zone, panic_zone, entry_zone,
  output logic [N-1:0] faults, fault_bits,
  output logic arm_accept, armed_set, fault_set, fire_set, panic_set, burg_set,
  output logic siren, strobe, alarm_active
);
  import alarm_pkg::*;
  logic active_burg, immediate_burg, entry_start, delay_expired, exit_expired;
  logic delay_start, delay_cancel, siren_running;
  logic [TW-1:0] delay_cfg;
  logic emergency_remaining;
  assign active_burg=state==ARMED_STAY || state==ARMED_AWAY || state==ENTRY_DELAY;
  assign immediate_burg=active_burg && ((|perim_active)||(|motion_active));
  assign arm_accept=(state==DISARMED) && (arm_stay || arm_away) && !auth_good;
  assign exit_expired=state==EXIT_DELAY && delay_expired;
  assign fire_set=(|fire_active) && !fire_alarm;
  assign panic_set=(|panic_active) && !panic_alarm && !(|fire_active);
  assign burg_set=!burg && active_burg && !auth_good &&
       (immediate_burg || (state==ENTRY_DELAY && delay_expired));
  always_comb begin
    fault_bits='0;
    if(arm_accept) fault_bits=perim_open;
    if(exit_expired && !auth_good) fault_bits=perim_open;
  end
  assign fault_set=|fault_bits;
  assign emergency_remaining=(|fire_active) || (|panic_active) ||
                  (!auth_good && (fire_alarm || panic_alarm));
  assign armed_set=exit_expired && !fault_set && !auth_good && !emergency_remaining;
  assign entry_start=(state==ARMED_STAY || state==ARMED_AWAY) &&
      (|entry_active) && !immediate_burg && !auth_good && !emergency_remaining;
  assign delay_start=(arm_accept && !fault_set && !emergency_remaining) || entry_start;
  assign delay_cfg=entry_start?entry_cfg:exit_cfg;
  assign delay_cancel=auth_good || fault_set || exit_expired || burg_set || emergency_remaining;
  programmable_timer #(.WIDTH(TW)) u_delay(
     .clk(clk),.rst_n(rst_n),.tick(tick),.start(delay_start),.cancel(delay_cancel),
     .duration(delay_cfg),.running(),.expires(delay_expired));
  programmable_timer #(.WIDTH(TW)) u_audible(
     .clk(clk),.rst_n(rst_n),.tick(tick),.start(fire_set||panic_set||burg_set),
     .cancel(auth_good && !emergency_remaining),.duration(duration_cfg),
     .running(siren_running),.expires());
  assign alarm_active=burg||fire_alarm||panic_alarm;
  assign strobe=alarm_active;
  assign siren=alarm_active && (duration_cfg==0 || siren_running);
  always_ff @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin
      state<=DISARMED; away_mode<=0; burg<=0; fire_alarm<=0; panic_alarm<=0;
      burg_reason<=REASON_NONE; burg_zone<=0; fire_zone<=0; panic_zone<=0;
      entry_zone<=0; faults<='0;
    end else begin
      if(clear_fault) faults<='0;
      if(fault_set) faults<=(clear_fault?'0:faults)|fault_bits;
      if(auth_good) begin
        burg<=0; burg_reason<=REASON_NONE;
        if(!( |fire_active)) fire_alarm<=0;
        if(!( |panic_active)) panic_alarm<=0;
        state<=DISARMED;
      end else begin
        if(clear_fault && state==FAULT) state<=DISARMED;
        if(arm_accept && !fault_set && !emergency_remaining) begin
          state<=EXIT_DELAY; away_mode<=arm_away;
        end else if(armed_set) begin
          if(away_mode) state<=ARMED_AWAY; else state<=ARMED_STAY;
        end else if(entry_start) begin
          state<=ENTRY_DELAY; entry_zone<=first_entry;
        end
        if(fault_set) state<=FAULT;
        if(burg_set) begin
          burg<=1; burg_reason<=candidate_reason;
          burg_zone<=candidate_zone; state<=ALARM;
        end
      end
      if(fire_set) begin fire_alarm<=1; fire_zone<=first_fire; end
      if(panic_set) begin panic_alarm<=1; panic_zone<=first_panic; end
      if(emergency_remaining) state<=ALARM;
    end
  end
endmodule
