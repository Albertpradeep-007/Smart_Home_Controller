// Sticky pending sources are independent of the mask.
module irq_ctrl(
  input logic clk, rst_n,
  input logic [5:0] hw_set, sw_clear,
  input logic mask_write,
  input logic [5:0] mask_data,
  output logic [5:0] status, mask,
  output logic irq
);
  assign irq=|(status & mask);
  always_ff @(posedge clk or negedge rst_n)
    if(!rst_n) begin status<=0; mask<=0; end
    else begin
      status<=(((|sw_clear)?6'b0:status) & (mask_write?mask_data:6'h3f)) | hw_set;
      if(mask_write) mask<=mask_data;
    end
endmodule
