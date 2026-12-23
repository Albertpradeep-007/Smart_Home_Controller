//====================================================================
// Project     : Smart Home Alarm Controller
// File        : home_alarm_top.sv
// Description : DUT Top-Level Interface
// Version     : 1.1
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
    // RTL implementation: to be completed by the Design Team.
endmodule : home_alarm_top
