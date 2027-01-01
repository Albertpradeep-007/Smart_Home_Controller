// Independent per-zone conditioning followed by level and event CDC.
module sensor_front_end #(parameter int N=8, STAGES=2, FILTER=4)(
  input logic sensor_clk, sensor_rst_n, sys_clk, sys_rst_n,
  input logic [N-1:0] sensor_in,
  output logic [N-1:0] levels, rises
);
  logic [N-1:0] qualified_level, event_toggle;
  for(genvar i=0;i<N;i++) begin : gen_channel
    sensor_channel #(.STAGES(STAGES),.FILTER(FILTER)) u_channel(
      .clk(sensor_clk),.rst_n(sensor_rst_n),.raw(sensor_in[i]),
      .level(qualified_level[i]),.toggle_event(event_toggle[i]));
  end
  sync_ff #(.WIDTH(N),.STAGES(STAGES)) u_levels(
    sys_clk,sys_rst_n,qualified_level,levels);
  toggle_pulse_sync #(.WIDTH(N),.STAGES(STAGES)) u_events(
    sys_clk,sys_rst_n,event_toggle,rises);
endmodule
