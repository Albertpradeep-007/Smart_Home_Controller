//====================================================================
// Project     : Smart Home Alarm Controller
// File        : home_alarm_top.sv
// Description : DUT Top-Level Interface
// Version     : 2.0 (modular RTL; specification 1.2a)
//====================================================================
module home_alarm_top #(
    // Architectural parameters
    parameter int NUM_ZONES        = 8,
    parameter int PIN_WIDTH        = 16,
    parameter int TIMER_WIDTH      = 24,
    // Event FIFO parameters
    parameter int EVENT_WIDTH      = 32,
    parameter int EVENT_FIFO_DEPTH = 8,
    // Sensor and CDC parameters
    parameter int SYNC_STAGES      = 2,
    parameter int DEBOUNCE_CYCLES   = 4,
    // System timer parameters
    parameter int SYS_CLK_FREQ_HZ  = 50_000_000,
    parameter int TIMER_TICK_HZ    = 1000
)(
    // 1. Sensor clock and reset
    input  logic                 sensor_clk,
    input  logic                 sensor_reset_n,
    // 2. System clock and reset
    input  logic                 sys_clk,
    input  logic                 sys_reset_n,
    // 3. AHB clock and reset
    input  logic                 HCLK,
    input  logic                 HRESETn,
    // 4. Physical sensors: asynchronous, active high
    input  logic [NUM_ZONES-1:0] sensor_in,
    // 5. Keypad: sys_clk / sys_reset_n
    input  logic                 pin_valid,
    input  logic [PIN_WIDTH-1:0] pin_code,
    output logic                 pin_ready,
    // 6. AHB-Lite slave: HCLK / HRESETn
    input  logic                 HSEL,
    input  logic [31:0]          HADDR,
    input  logic [1:0]           HTRANS,
    input  logic                 HWRITE,
    input  logic [2:0]           HSIZE,
    input  logic [2:0]           HBURST,
    input  logic [3:0]           HPROT,
    input  logic                 HMASTLOCK,
    input  logic [31:0]          HWDATA,
    input  logic                 HREADY,
    output logic [31:0]          HRDATA,
    output logic                 HREADYOUT,
    output logic                 HRESP,
    // 7. Alarm outputs: sys_clk / sys_reset_n
    output logic                 siren,
    output logic                 strobe,
    output logic                 alarm_active,
    output logic                 fire_alarm,   // Latched fire indication
    output logic                 panic_alarm,  // Latched panic indication
    // 8. Processor interrupt: HCLK / HRESETn
    output logic                 irq
);
    localparam int N=NUM_ZONES;
    logic srst_n, crst_n, hrst_n;
    logic [N-1:0] levels, rises;
    logic mb_start, mb_write, mb_busy, mb_done, mb_error;
    logic [31:0] mb_addr, mb_wdata, mb_rdata;
    logic access_now, write_en, access_error;
    logic [31:0] addr, wdata, read_value;
    logic fifo_full, fifo_empty, fifo_full_h, overflow, overflow_h, fifo_pop;
    logic event_valid, irq_sys;
    logic [EVENT_WIDTH-1:0] event_word, fifo_data;
    logic local_selected, local_error, local_pop;
    logic [31:0] local_rdata;
    reset_sync #(.STAGES(SYNC_STAGES)) u_sr(sensor_clk,sensor_reset_n,srst_n);
    reset_sync #(.STAGES(SYNC_STAGES)) u_cr(sys_clk,sys_reset_n,crst_n);
    reset_sync #(.STAGES(SYNC_STAGES)) u_hr(HCLK,HRESETn,hrst_n);
    sensor_front_end #(.N(N),.STAGES(SYNC_STAGES),.FILTER(DEBOUNCE_CYCLES)) u_sensor(
      .sensor_clk(sensor_clk),.sensor_rst_n(srst_n),.sys_clk(sys_clk),
      .sys_rst_n(crst_n),.sensor_in(sensor_in),.levels(levels),.rises(rises));
    sync_ff #(.STAGES(SYNC_STAGES)) u_irq(HCLK,hrst_n,irq_sys,irq);
    sync_ff #(.STAGES(SYNC_STAGES)) u_full(HCLK,hrst_n,fifo_full,fifo_full_h);
    sync_ff #(.STAGES(SYNC_STAGES)) u_overflow(HCLK,hrst_n,overflow,overflow_h);
    async_fifo #(.WIDTH(EVENT_WIDTH),.DEPTH(EVENT_FIFO_DEPTH),.STAGES(SYNC_STAGES))
      u_fifo(sys_clk,crst_n,event_valid,event_word,fifo_full,
             HCLK,hrst_n,fifo_pop,fifo_data,fifo_empty);
    event_fifo_reader #(.EW(EVENT_WIDTH)) u_reader(
      .addr(mb_addr),.write_en(mb_write),.fifo_empty(fifo_empty),
      .fifo_full_h(fifo_full_h),.fifo_overflow_h(overflow_h),.fifo_data(fifo_data),
      .selected(local_selected),.error(local_error),.pop_on_complete(local_pop),
      .rdata(local_rdata));
    ahb_lite_slave u_ahb(
      .HCLK(HCLK), .rst_n(hrst_n), .HSEL(HSEL),
      .HWRITE(HWRITE), .HREADY(HREADY), .HADDR(HADDR),
      .HWDATA(HWDATA), .HTRANS(HTRANS), .HSIZE(HSIZE),
      .HBURST(HBURST), .HRDATA(HRDATA), .HREADYOUT(HREADYOUT),
      .HRESP(HRESP), .mb_start(mb_start), .mb_write(mb_write),
      .mb_addr(mb_addr), .mb_wdata(mb_wdata), .mb_busy(mb_busy),
      .mb_done(mb_done), .mb_error(mb_error), .mb_rdata(mb_rdata),
      .local_selected(local_selected), .local_error(local_error), .local_pop(local_pop),
      .local_rdata(local_rdata), .fifo_pop(fifo_pop));
    req_ack_cdc #(.STAGES(SYNC_STAGES)) u_mailbox(
      .src_clk(HCLK),.src_rst_n(hrst_n),.src_start(mb_start),.src_write(mb_write),
      .src_addr(mb_addr),.src_wdata(mb_wdata),.src_busy(mb_busy),.src_done(mb_done),
      .src_error(mb_error),.src_rdata(mb_rdata),.dst_clk(sys_clk),.dst_rst_n(crst_n),
      .dst_valid(access_now),.dst_write(write_en),.dst_addr(addr),.dst_wdata(wdata),
      .dst_error(access_error),.dst_rdata(read_value));
    alarm_core #(.N(N),.PIN_W(PIN_WIDTH),.TW(TIMER_WIDTH),.EW(EVENT_WIDTH),
      .CLOCK_HZ(SYS_CLK_FREQ_HZ),.TICK_HZ(TIMER_TICK_HZ))
      u_core(
      .clk(sys_clk), .rst_n(crst_n), .levels(levels),
      .rises(rises), .pin_valid(pin_valid), .pin_code(pin_code),
      .pin_ready(pin_ready), .access_now(access_now), .write_en(write_en),
      .addr(addr), .wdata(wdata), .access_error(access_error),
      .read_value(read_value), .siren(siren), .strobe(strobe),
      .alarm_active(alarm_active), .fire_alarm(fire_alarm), .panic_alarm(panic_alarm),
      .irq_sys(irq_sys), .fifo_full(fifo_full), .event_valid(event_valid),
      .event_word(event_word), .overflow(overflow));
    // HPROT and HMASTLOCK are intentionally unused by the trusted SINGLE slave.
    // synthesis translate_off
    initial begin
      assert(NUM_ZONES>=1 && NUM_ZONES<=32) else $fatal(1,"NUM_ZONES outside 1..32");
      assert(PIN_WIDTH>=4 && PIN_WIDTH<=16) else $fatal(1,"PIN_WIDTH outside 4..16");
      assert(TIMER_WIDTH>=1 && TIMER_WIDTH<=32) else $fatal(1,"TIMER_WIDTH outside 1..32");
      assert(EVENT_WIDTH>=16 && EVENT_WIDTH<=32) else $fatal(1,"EVENT_WIDTH outside 16..32");
      assert(EVENT_FIFO_DEPTH>=2 && (EVENT_FIFO_DEPTH & (EVENT_FIFO_DEPTH-1))==0)
        else $fatal(1,"FIFO depth must be power of two >=2");
      assert(SYNC_STAGES>=2 && DEBOUNCE_CYCLES>=1) else $fatal(1,"Invalid CDC parameters");
      assert(TIMER_TICK_HZ>0 && SYS_CLK_FREQ_HZ>=TIMER_TICK_HZ)
        else $fatal(1,"Invalid timer frequencies");
      assert(SYS_CLK_FREQ_HZ%TIMER_TICK_HZ==0) else $fatal(1,"Nonintegral timer divider");
    end
    // synthesis translate_on
endmodule : home_alarm_top
