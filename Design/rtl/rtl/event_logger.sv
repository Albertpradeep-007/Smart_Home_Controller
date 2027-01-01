// One event per system edge; lower-priority coincident log entries coalesce.
module event_logger #(parameter int EW=32)(
  input logic clk, rst_n, tick,
  input alarm_pkg::state_t state,
  input logic fire_set, panic_set, burg_set, fault_set,
  input logic lock_start, auth_bad, auth_good, arm_accept, armed_set,
  input logic [4:0] first_fire, first_panic, candidate_zone, first_fault,
  input logic fifo_full,
  output logic event_valid,
  output logic [EW-1:0] event_word,
  output logic overflow,
  output logic [5:0] irq_set
);
  import alarm_pkg::*;
  logic [18:0] timestamp;
  logic [3:0] log_id;
  logic [4:0] log_zone;
  logic zone_valid;
  always_comb begin
    log_id=0; log_zone=0; zone_valid=0;
    if(fire_set) begin log_id=EV_FIRE; log_zone=first_fire; zone_valid=1; end
    else if(panic_set) begin log_id=EV_PANIC; log_zone=first_panic; zone_valid=1; end
    else if(burg_set) begin log_id=EV_BURG; log_zone=candidate_zone; zone_valid=1; end
    else if(fault_set) begin log_id=EV_FAULT; log_zone=first_fault; zone_valid=1; end
    else if(lock_start) log_id=EV_LOCK;
    else if(auth_bad) log_id=EV_BAD_PIN;
    else if(auth_good) log_id=EV_AUTH;
    else if(arm_accept) log_id=EV_ARM;
    else if(armed_set) log_id=EV_ARMED;
  end
  assign event_valid=rst_n && log_id!=0;
  assign event_word=EW'({timestamp,state,zone_valid,log_zone,log_id});
  assign irq_set={lock_start,fault_set,event_valid&&!fifo_full,
                  panic_set,fire_set,(fire_set||panic_set||burg_set)};
  always_ff @(posedge clk or negedge rst_n)
    if(!rst_n) begin timestamp<=0; overflow<=0; end
    else begin
      if(tick) timestamp<=timestamp+1'b1;
      if(event_valid && fifo_full) overflow<=1;
    end
endmodule
