// Load has priority over decrement. Expire on the Nth subsequent tick,
// or on the next edge following a zero load (caller qualifies expire by state).
module programmable_timer #(parameter int WIDTH=24)(
  input logic clk, rst_n, tick, start, cancel,
  input logic [WIDTH-1:0] duration,
  output logic running, expires
);
  logic [WIDTH-1:0] remaining;
  assign running=remaining!='0;
  assign expires=!running || (tick && remaining==WIDTH'(1));
  always_ff @(posedge clk or negedge rst_n)
    if(!rst_n) remaining<='0;
    else if(start) remaining<=duration;
    else if(cancel) remaining<='0;
    else if(tick && running) remaining<=remaining-1'b1;
endmodule
