// Parameterized dual-clock event storage with Gray-pointer CDC.
module async_fifo #(parameter int WIDTH=32, DEPTH=8, STAGES=2)(
  input logic wclk, wrst_n, wen, input logic [WIDTH-1:0] wdata,
  output logic full,
  input logic rclk, rrst_n, ren, output logic [WIDTH-1:0] rdata,
  output logic empty
);
  localparam int A=$clog2(DEPTH), P=A+1;
  localparam logic [P-1:0] FULL_MASK = P'(3) << (P-2);
  logic [WIDTH-1:0] mem [0:DEPTH-1];
  logic [P-1:0] wb, rb, wg, rg, wg_r, rg_w;
  function automatic logic [P-1:0] gray(input logic [P-1:0] b);
    return (b>>1)^b;
  endfunction
  sync_ff #(.WIDTH(P),.STAGES(STAGES)) u_wg(rclk,rrst_n,wg,wg_r);
  sync_ff #(.WIDTH(P),.STAGES(STAGES)) u_rg(wclk,wrst_n,rg,rg_w);
  assign empty=(rg==wg_r);
  assign full=(gray(wb+1'b1)==(rg_w^FULL_MASK));
  assign rdata=empty?'0:mem[rb[A-1:0]];
  always_ff @(posedge wclk or negedge wrst_n) begin
    if (!wrst_n) begin wb<='0; wg<='0; end
    else if (wen && !full) begin
      mem[wb[A-1:0]]<=wdata; wb<=wb+1'b1; wg<=gray(wb+1'b1);
    end
  end
  always_ff @(posedge rclk or negedge rrst_n) begin
    if (!rrst_n) begin rb<='0; rg<='0; end
    else if (ren && !empty) begin rb<=rb+1'b1; rg<=gray(rb+1'b1); end
  end
endmodule
