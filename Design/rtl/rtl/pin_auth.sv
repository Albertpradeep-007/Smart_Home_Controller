module pin_auth #(parameter int PIN_W=16, TW=24)(
  input logic clk, rst_n, tick,
  input logic pin_valid, input logic [PIN_W-1:0] pin_code,
  input logic sw_reserve, sw_valid,
  input logic [PIN_W-1:0] sw_pin, secret,
  input logic [7:0] fail_limit,
  input logic [TW-1:0] lock_cfg,
  output logic pin_ready, auth_good, auth_bad, locked, lock_start
);
  logic [7:0] failed;
  logic auth_bad_r;
  logic keypad_attempt, sw_attempt, authenticate;
  assign pin_ready=rst_n && !locked && !sw_reserve;
  assign keypad_attempt=pin_valid && pin_ready;
  assign sw_attempt=rst_n && sw_valid && !locked;
  assign authenticate=keypad_attempt || sw_attempt;
  assign auth_good=authenticate && ((sw_attempt?sw_pin:pin_code)==secret);
  assign auth_bad=authenticate && !auth_good;
  assign lock_start=auth_bad_r && (failed==fail_limit);
  programmable_timer #(.WIDTH(TW)) u_lock_timer(
    .clk(clk),.rst_n(rst_n),.tick(tick),.start(lock_start),.cancel(1'b0),
    .duration(lock_cfg),.running(locked),.expires());
  always_ff @(posedge clk or negedge rst_n)
    if(!rst_n) failed<=0;
    else if(auth_good || lock_start) failed<=0;
    else if(auth_bad) failed<=failed+1'b1;         //Bug 2
 always_ff @(posedge clk or negedge rst_n)
    if(!rst_n) auth_bad_r<=0;
    else auth_bad_r<=auth_bad;
endmodule
