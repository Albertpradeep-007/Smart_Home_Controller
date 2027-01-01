// For independent levels or Gray-coded pointers only, not arbitrary data words.
module sync_ff #(parameter int WIDTH=1, STAGES=2)(
  input logic clk, rst_n, input logic [WIDTH-1:0] din,
  output logic [WIDTH-1:0] dout
);
  (* ASYNC_REG="TRUE" *) logic [WIDTH-1:0] pipe [0:STAGES-1];
  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) for (int i=0;i<STAGES;i++) pipe[i] <= '0;
    else begin
      pipe[0] <= din;
      for (int i=1;i<STAGES;i++) pipe[i] <= pipe[i-1];
    end
  end
  assign dout = pipe[STAGES-1];
endmodule
