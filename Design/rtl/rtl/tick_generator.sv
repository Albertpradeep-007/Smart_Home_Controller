// Clock enable only; never generate an additional clock.
module tick_generator #(parameter int CLOCK_HZ=50_000_000, TICK_HZ=1000)(
  input logic clk, rst_n, output logic tick
);
  localparam int DIV=CLOCK_HZ/TICK_HZ;
  localparam int DW=(DIV<=1)?1:$clog2(DIV);
  logic [DW-1:0] count;
  assign tick=rst_n && count==DW'(DIV-1);
  always_ff @(posedge clk or negedge rst_n)
    if(!rst_n) count<='0;
    else if(tick) count<='0;
    else count<=count+1'b1;
endmodule
