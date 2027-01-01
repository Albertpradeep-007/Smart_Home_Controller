// Coherent round-trip mailbox for one outstanding bundled-data transfer.
// Source holds the command bundle until ack returns; destination holds the
// response until req drops. Source waits for synchronized ack to drop before
// reporting completion. Coordinated reset is required by the specification.
module req_ack_cdc #(parameter int STAGES=2)(
  input logic src_clk, src_rst_n, src_start, src_write,
  input logic [31:0] src_addr, src_wdata,
  output logic src_busy, src_done, src_error,
  output logic [31:0] src_rdata,
  input logic dst_clk, dst_rst_n,
  output logic dst_valid, dst_write,
  output logic [31:0] dst_addr, dst_wdata,
  input logic dst_error,
  input logic [31:0] dst_rdata
);
  typedef enum logic [1:0] {IDLE, WAIT_ACK, WAIT_DROP} mailbox_state_t;
  mailbox_state_t state;
  logic req, ack, req_sync, ack_sync;
  logic held_write, held_error;
  logic [31:0] held_addr, held_wdata, held_rdata;
  sync_ff #(.STAGES(STAGES)) u_req(dst_clk,dst_rst_n,req,req_sync);
  sync_ff #(.STAGES(STAGES)) u_ack(src_clk,src_rst_n,ack,ack_sync);
  assign src_busy=state!=IDLE;
  assign dst_valid=dst_rst_n && req_sync && !ack;
  assign dst_write=held_write;
  assign dst_addr=held_addr;
  assign dst_wdata=held_wdata;
  always_ff @(posedge src_clk or negedge src_rst_n) begin
    if(!src_rst_n) begin
      state<=IDLE; req<=0; src_done<=0; src_rdata<=0; src_error<=0;
      held_write<=0; held_addr<=0; held_wdata<=0;
    end else begin
      src_done<=0;
      case(state)
        IDLE: if(src_start) begin
          held_write<=src_write; held_addr<=src_addr; held_wdata<=src_wdata;
          req<=1; state<=WAIT_ACK;
        end
        WAIT_ACK: if(ack_sync) begin
          src_error<=held_error; src_rdata<=held_rdata;
          req<=0; state<=WAIT_DROP;
        end
        WAIT_DROP: if(!ack_sync) begin src_done<=1; state<=IDLE; end
        default: begin state<=IDLE; req<=0; end
      endcase
    end
  end
  always_ff @(posedge dst_clk or negedge dst_rst_n) begin
    if(!dst_rst_n) begin ack<=0; held_error<=0; held_rdata<=0; end
    else if(dst_valid) begin
      held_rdata<=dst_rdata; held_error<=dst_error; ack<=1;
    end else if(!req_sync) ack<=0;
  end
endmodule
