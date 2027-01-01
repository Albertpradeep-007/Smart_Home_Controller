// Source toggle already produced in sensor_channel. Each bit is independent.
// Guaranteed delivery requires the source spacing specified in section 5.3.
module toggle_pulse_sync #(parameter int WIDTH=1, STAGES=2)(
  input logic dst_clk, dst_rst_n,
  input logic [WIDTH-1:0] src_toggle,
  output logic [WIDTH-1:0] dst_pulse
);
  logic [WIDTH-1:0] synced, previous;
  sync_ff #(.WIDTH(WIDTH),.STAGES(STAGES)) u_sync(dst_clk,dst_rst_n,src_toggle,synced);
  always_ff @(posedge dst_clk or negedge dst_rst_n)
    if(!dst_rst_n) previous<='0;
    else previous<=synced;
  assign dst_pulse=synced & ~previous;
endmodule
