// One asynchronous physical sensor: input synchronization, dual-edge debounce, rising toggle.
module sensor_channel #(parameter int STAGES=2, FILTER=4)(
  input logic clk, rst_n, raw,
  output logic level, toggle_event
);
  localparam int CW=(FILTER<=1)?1:$clog2(FILTER+1);
  logic sampled;
  logic [CW-1:0] count;
  sync_ff #(.STAGES(STAGES)) u_sync(clk,rst_n,raw,sampled);
  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin level<=0; count<='0; toggle_event<=0; end
    else if (sampled==level) count<='0;
    else if (count==CW'(FILTER)) begin
      level<=sampled; count<='0;
      if (sampled) toggle_event<=~toggle_event;
    end else count<=count+1'b1;
  end
endmodule
