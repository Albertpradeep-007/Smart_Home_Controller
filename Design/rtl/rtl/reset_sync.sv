module reset_sync #(parameter int STAGES=2)(
  input logic clk, arst_n, output logic rst_n
);
  (* ASYNC_REG="TRUE" *) logic [STAGES-1:0] pipe;
  always_ff @(posedge clk or negedge arst_n)
    if (!arst_n) pipe <= '0;
    else pipe <= {pipe[STAGES-2:0],1'b1};
  assign rst_n = pipe[STAGES-1];
endmodule

