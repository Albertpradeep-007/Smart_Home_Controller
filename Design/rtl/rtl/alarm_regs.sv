// Authoritative register bank in sys_clk. Decode/status are sampled by CDC
// destination on the same edge that executes a valid write.
module alarm_regs #(parameter int N=8, PIN_W=16, TW=24, TICK_HZ=1000)(
  input logic clk, rst_n,
  input logic access_now, write_en,
  input logic [31:0] addr, wdata,
  output logic [31:0] read_value,
  output logic access_error,
  input alarm_pkg::state_t state,
  input logic [N-1:0] levels, faults,
  input logic locked, alarm_active, fire_alarm, panic_alarm,
  input logic [2:0] reported_reason,
  input logic [4:0] reported_zone,
  input logic [5:0] irq_status, irq_mask,
  output logic [N-1:0] enable_mask, bypass_mask,
  output logic [2:0] zone_type [0:N-1],
  output logic [TW-1:0] entry_cfg, exit_cfg, duration_cfg, lock_cfg,
  output logic [PIN_W-1:0] secret,
  output logic [7:0] fail_limit,
  output logic arm_stay, arm_away, clear_fault,
  output logic sw_reserve, sw_valid,
  output logic [PIN_W-1:0] sw_pin,
  output logic [5:0] irq_clear, mask_data,
  output logic mask_write
);
  import alarm_pkg::*;
  logic valid_access, writable;
  logic wr, command;
  assign wr=access_now && write_en && valid_access;
  assign access_error=!valid_access;
  assign command=addr==ADDR_CONTROL;
  assign arm_stay=wr && command && wdata[0];
  assign arm_away=wr && command && wdata[1];
  assign clear_fault=wr && command && wdata[4];
  assign sw_reserve=access_now && write_en && command && valid_access && |wdata[3:2];
  assign sw_valid=wr && command && |wdata[3:2];
  assign sw_pin=PIN_W'(wdata>>16);
  assign irq_clear=(wr && addr==ADDR_IRQ_STATUS)?wdata[5:0]:6'b0;
  assign mask_write=wr && addr==ADDR_IRQ_MASK;
  assign mask_data=wdata[5:0];
  always_comb begin
    valid_access=1; writable=0; read_value=0;
    case(addr)
      ADDR_CONTROL: begin
        writable=1;
        if(write_en && (wdata[15:5]!=0 ||
           ((wdata[4:0] & (wdata[4:0]-5'd1))!=0) ||
           ((wdata[3:2]==0) && wdata[31:16]!=0) ||
           ((wdata[3:2]!=0) && ((wdata>>16)>>PIN_W)!=0)))
          valid_access=0;
      end
      ADDR_STATUS: read_value={24'b0,(|faults),locked,
                         (state==EXIT_DELAY),(state==ENTRY_DELAY),alarm_active,state};
      ADDR_ENTRY_DELAY: begin writable=state==DISARMED; read_value=32'(entry_cfg);
        if(write_en && (wdata>>TW)!=0) valid_access=0; end
      ADDR_EXIT_DELAY: begin writable=state==DISARMED; read_value=32'(exit_cfg);
        if(write_en && (wdata>>TW)!=0) valid_access=0; end
      ADDR_DURATION: begin writable=state==DISARMED; read_value=32'(duration_cfg);
        if(write_en && (wdata>>TW)!=0) valid_access=0; end
      ADDR_PIN: begin writable=state==DISARMED; read_value=32'(secret);
        if(write_en && (wdata>>PIN_W)!=0) valid_access=0; end
      ADDR_ENABLE: begin writable=state==DISARMED; read_value=32'(enable_mask);
        if(write_en && (wdata>>N)!=0) valid_access=0; end
      ADDR_BYPASS: begin writable=state==DISARMED; read_value=32'(bypass_mask);
        if(write_en && (wdata>>N)!=0) valid_access=0;
        for(int i=0;i<N;i++) if(write_en && wdata[i] &&
            (zone_type[i]==FIRE || zone_type[i]==PANIC)) valid_access=0;
      end
      ADDR_ZONE_STATUS: read_value=32'(levels);
      ADDR_FAULT: read_value=32'(faults);
      ADDR_ALARM_STATUS: read_value={21'b0,alarm_active,panic_alarm,fire_alarm,
                                    reported_zone,reported_reason};
      ADDR_IRQ_STATUS: begin writable=1; read_value=32'(irq_status);
        if(write_en && (wdata>>6)!=0) valid_access=0; end
      ADDR_IRQ_MASK: begin writable=1; read_value=32'(irq_mask);
        if(write_en && (wdata>>6)!=0) valid_access=0; end
      ADDR_VERSION: read_value=VERSION;
      ADDR_LOCK: begin writable=state==DISARMED; read_value=32'(lock_cfg);
        if(write_en && (wdata>>TW)!=0) valid_access=0; end
      ADDR_FAIL_LIMIT: begin writable=state==DISARMED; read_value=32'(fail_limit);
        if(write_en && (wdata==0 || wdata>255)) valid_access=0; end
      default: begin
        valid_access=0;
        for(int i=0;i<N;i++) if(addr==ADDR_ZONE_TYPE+32'(4*i)) begin
          valid_access=1; writable=state==DISARMED; read_value=32'(zone_type[i]);
          if(write_en && wdata>5) valid_access=0;
        end
      end
    endcase
    if(write_en && !writable) valid_access=0;
  end
  always_ff @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin
      entry_cfg<=TW'(20*TICK_HZ); exit_cfg<=TW'(30*TICK_HZ);
      duration_cfg<=0; lock_cfg<=TW'(60*TICK_HZ);
      fail_limit<=3; secret<=PIN_W'(16'h1234);
      enable_mask<='1; bypass_mask<=0;
      for(int i=0;i<N;i++) zone_type[i]<=UNUSED;
    end else if(wr) begin
      case(addr)
        ADDR_ENTRY_DELAY: entry_cfg<=TW'(wdata);
        ADDR_EXIT_DELAY: exit_cfg<=TW'(wdata);// Bug 01 entry and exit were swapped
        ADDR_DURATION: duration_cfg<=TW'(wdata);
        ADDR_PIN: secret<=PIN_W'(wdata);
        ADDR_ENABLE: enable_mask<=N'(wdata);
        ADDR_BYPASS: bypass_mask<=N'(wdata);
        ADDR_LOCK: lock_cfg<=TW'(wdata);
        ADDR_FAIL_LIMIT: fail_limit<=wdata[7:0];
        default: for(int i=0;i<N;i++) if(addr==ADDR_ZONE_TYPE+32'(4*i)) begin
          zone_type[i]<=wdata[2:0];
          if(wdata==4 || wdata==5) bypass_mask[i]<=0;
        end
      endcase
    end
  end
endmodule
