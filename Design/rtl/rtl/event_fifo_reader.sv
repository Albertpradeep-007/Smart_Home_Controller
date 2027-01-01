// HCLK local read decode; the AHB slave issues pop only on successful
// EVENT_DATA completion, never on address acceptance or an error.
module event_fifo_reader #(parameter int EW=32)(
  input logic [31:0] addr,
  input logic write_en,
  input logic fifo_empty, fifo_full_h, fifo_overflow_h,
  input logic [EW-1:0] fifo_data,
  output logic selected, error, pop_on_complete,
  output logic [31:0] rdata
);
  import alarm_pkg::*;
  always_comb begin
    selected=0; error=0; pop_on_complete=0; rdata=0;
    case(addr)
      ADDR_EVENT_STATUS: begin
        selected=1; error=write_en;
        rdata={28'b0,~fifo_empty,fifo_overflow_h,fifo_full_h,fifo_empty};
      end
      ADDR_EVENT_DATA: begin
        selected=1; error=write_en;
        if(!error && !fifo_empty) begin rdata=32'(fifo_data); pop_on_complete=1; end
      end
      default: ;
    endcase
  end
endmodule
