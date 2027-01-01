// SINGLE NONSEQ word access; captures address/control separately from data.
// Local event registers never cross the command mailbox.
module ahb_lite_slave(
  input logic HCLK, rst_n, HSEL, HWRITE, HREADY,
  input logic [31:0] HADDR, HWDATA,
  input logic [1:0] HTRANS,
  input logic [2:0] HSIZE, HBURST,
  output logic [31:0] HRDATA,
  output logic HREADYOUT, HRESP,
  output logic mb_start, mb_write,
  output logic [31:0] mb_addr, mb_wdata,
  input logic mb_busy, mb_done, mb_error,
  input logic [31:0] mb_rdata,
  input logic local_selected, local_error, local_pop,
  input logic [31:0] local_rdata,
  output logic fifo_pop
);
  typedef enum logic [2:0] {IDLE, DATA_PHASE, WAIT_RSP, COMPLETE, ERR1, ERR2} bus_state_t;
  bus_state_t state;
  logic bad, pop_pending;
  logic [31:0] result;
  assign HREADYOUT=state==IDLE || state==COMPLETE || state==ERR2;
  assign HRESP=state==ERR1 || state==ERR2;
  assign HRDATA=result;
  assign mb_start=rst_n && state==DATA_PHASE && !bad && !local_selected && !mb_busy;
  assign mb_wdata=HWDATA;
  assign fifo_pop=state==COMPLETE && HREADY && pop_pending;
  task automatic capture_address;
    begin
      mb_addr<=HADDR; mb_write<=HWRITE;
      bad<=HADDR[1:0]!=0 || HSIZE>3'b010 || HBURST!=3'b000 || HTRANS!=2'b10;
      pop_pending<=0; state<=DATA_PHASE;
    end
  endtask
  always_ff @(posedge HCLK or negedge rst_n) begin
    if(!rst_n) begin
      state<=IDLE; mb_addr<=0; mb_write<=0; bad<=0; pop_pending<=0; result<=0;
    end else begin
      case(state)
        IDLE: if(HREADY && HSEL && HTRANS[1]) capture_address();
        DATA_PHASE: begin
          if(bad) state<=ERR1;
          else if(local_selected) begin
            if(local_error) state<=ERR1;
            else begin result<=local_rdata; pop_pending<=local_pop; state<=COMPLETE; end
          end else if(!mb_busy) state<=WAIT_RSP;
        end
        WAIT_RSP: if(mb_done) begin
          result<=mb_rdata;
          if(mb_error) state<=ERR1; else state<=COMPLETE;
        end
        ERR1: state<=ERR2;
        COMPLETE, ERR2: if(HREADY) begin
          pop_pending<=0;
          if(HSEL && HTRANS[1]) capture_address(); else state<=IDLE;
        end
        default: state<=IDLE;
      endcase
    end
  end
endmodule
