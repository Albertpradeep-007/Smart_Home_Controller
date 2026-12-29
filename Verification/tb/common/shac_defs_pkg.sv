//------------------------------------------------------------------------------
// File        : shac_defs_pkg.sv
// Project     : Smart Home Alarm Controller (SHAC) - Verification
// Simulator   : QuestaSim-64 10.6c (SystemVerilog-2012)
// Description : Shared parameters, enums, register offsets, and bitfield
//               constants derived from the Design Specification.
//------------------------------------------------------------------------------
package shac_defs_pkg;

  //----------------------------------------------------------------------------
  // Top-level configurable parameters (defaults from Spec Section 5.8)
  // Note: Overridden via vlog -G or +define+ for Config A / B / C runs.
  //----------------------------------------------------------------------------
  parameter int NUM_ZONES        = 8;
  parameter int PIN_WIDTH        = 16;
  parameter int TIMER_WIDTH      = 24;
  parameter int EVENT_WIDTH      = 32;
  parameter int EVENT_FIFO_DEPTH = 8;
  parameter int SYNC_STAGES      = 2;
  parameter int DEBOUNCE_CYCLES  = 4;
  // System timer parameters (from home_alarm_top.sv v1.1)
  parameter int SYS_CLK_FREQ_HZ  = 50_000_000;
  parameter int TIMER_TICK_HZ    = 1000;

  // Derived register word count for >32 zones (Spec Section 7.4)
  localparam int NUM_ZONE_REGS   = (NUM_ZONES + 31) / 32;
  localparam int ZONE_ID_W       = (NUM_ZONES > 1) ? $clog2(NUM_ZONES) : 1;

  //----------------------------------------------------------------------------
  // Zone Types (3-bit encoding, Spec Section 7.6)
  //----------------------------------------------------------------------------
  typedef enum logic [2:0] {
    ZONE_UNUSED    = 3'b000,
    ZONE_ENTRY     = 3'b001,
    ZONE_PERIMETER = 3'b010,
    ZONE_MOTION    = 3'b011,
    ZONE_FIRE      = 3'b100,
    ZONE_PANIC     = 3'b101,
    ZONE_RSVD_110  = 3'b110,
    ZONE_RSVD_111  = 3'b111
  } zone_type_e;

  //----------------------------------------------------------------------------
  // Alarm FSM States (3-bit encoding, Spec Section 4.7 & 7.3)
  //----------------------------------------------------------------------------
  typedef enum logic [2:0] {
    ST_DISARMED    = 3'd0,
    ST_EXIT_DELAY  = 3'd1,
    ST_ARMED_STAY  = 3'd2,
    ST_ARMED_AWAY  = 3'd3,
    ST_ENTRY_DELAY = 3'd4,
    ST_ALARM       = 3'd5,
    ST_FAULT       = 3'd6
  } fsm_state_e;

  //----------------------------------------------------------------------------
  // Alarm Priority / Reason (Highest: FIRE -> Lowest: ENTRY_TIMEOUT, Sec 2.6)
  //----------------------------------------------------------------------------
  typedef enum logic [2:0] {
    RSN_NONE          = 3'd0,
    RSN_ENTRY_TIMEOUT = 3'd1,
    RSN_MOTION        = 3'd2,
    RSN_PERIMETER     = 3'd3,
    RSN_PANIC         = 3'd4,
    RSN_FIRE          = 3'd5
  } alarm_reason_e;

  //----------------------------------------------------------------------------
  // AHB-Lite Constants (Spec Section 5.6 & 5.7)
  //----------------------------------------------------------------------------
  typedef enum logic [1:0] {
    HTRANS_IDLE   = 2'b00,
    HTRANS_BUSY   = 2'b01,
    HTRANS_NONSEQ = 2'b10,
    HTRANS_SEQ    = 2'b11
  } ahb_trans_e;

  typedef enum logic [2:0] {
    HSIZE_BYTE  = 3'b000,
    HSIZE_HALF  = 3'b001,
    HSIZE_WORD  = 3'b010
  } ahb_size_e;

  typedef enum logic [2:0] {
    HBURST_SINGLE = 3'b000,
    HBURST_INCR   = 3'b001,
    HBURST_WRAP4  = 3'b010,
    HBURST_INCR4  = 3'b011,
    HBURST_WRAP8  = 3'b100,
    HBURST_INCR8  = 3'b101,
    HBURST_WRAP16 = 3'b110,
    HBURST_INCR16 = 3'b111
  } ahb_burst_e;

  localparam logic HRESP_OKAY  = 1'b0;
  localparam logic HRESP_ERROR = 1'b1;

  //----------------------------------------------------------------------------
  // Register Map Offsets (Spec Section 7.1)
  //----------------------------------------------------------------------------
  localparam logic [31:0] REG_CONTROL        = 32'h000; // RW/Command
  localparam logic [31:0] REG_STATUS         = 32'h004; // RO
  localparam logic [31:0] REG_ENTRY_DELAY    = 32'h008; // RW
  localparam logic [31:0] REG_EXIT_DELAY     = 32'h00C; // RW
  localparam logic [31:0] REG_ALARM_DURATION = 32'h010; // RW
  localparam logic [31:0] REG_PIN_CONFIG     = 32'h014; // RW
  localparam logic [31:0] REG_ZONE_ENABLE    = 32'h018; // RW
  localparam logic [31:0] REG_ZONE_BYPASS    = 32'h01C; // RW
  localparam logic [31:0] REG_ZONE_STATUS    = 32'h020; // RO
  localparam logic [31:0] REG_ZONE_FAULT     = 32'h024; // RO/RW1C
  localparam logic [31:0] REG_ALARM_STATUS   = 32'h028; // RO
  localparam logic [31:0] REG_EVENT_STATUS   = 32'h02C; // RO
  localparam logic [31:0] REG_EVENT_DATA     = 32'h030; // RO (pops FIFO)
  localparam logic [31:0] REG_IRQ_STATUS     = 32'h034; // RW1C
  localparam logic [31:0] REG_IRQ_ENABLE     = 32'h038; // RW
  localparam logic [31:0] REG_VERSION        = 32'h03C; // RO

  // Proposed/TBD offsets to confirm with RTL team (Spec Sec 7.1 & 7.6)
  // ASSUMPTION (spec Sec 7.1/7.6 only says "additional registers shall be added"):
  // zone-type words start at 0x040, 3 bits per zone packed contiguously.
  // Confirm with the RTL team; change here and every test follows.
  localparam logic [31:0] REG_ZONE_TYPE_0 = 32'h040;
  localparam int ZONE_TYPES_PER_WORD  = 10;   // 3 bits per zone -> 10 zones per 32-bit word (ASSUMPTION)
  localparam int NUM_ZONE_TYPE_REGS   = (NUM_ZONES + ZONE_TYPES_PER_WORD - 1) / ZONE_TYPES_PER_WORD;

  // ASSUMPTIONS the spec leaves open (tests read them from here):
  localparam int PIN_LOCKOUT_THRESHOLD   = 3;   // consecutive wrong PINs that lock the keypad
  localparam int ALARM_STATUS_REASON_LSB = 0;   // ALARM_STATUS[2:0] holds alarm_reason_e
  localparam int TB_SYS_CLK_FREQ_HZ      = TIMER_TICK_HZ;   // sim-only: 1 timer tick = 1 sys_clk

  // Default zone map used by the tests (one zone of each kind)
  localparam int ZN_ENTRY  = 0;
  localparam int ZN_PERIM  = 1;
  localparam int ZN_MOTION = 2;
  localparam int ZN_FIRE   = 3;
  localparam int ZN_PANIC  = 4;
  localparam int ZN_UNUSED = 5;

  //----------------------------------------------------------------------------
  // CONTROL Register Command Bits (0x000, Spec Section 7.2)
  //----------------------------------------------------------------------------
  localparam int CTRL_ARM_STAY_BIT    = 0;
  localparam int CTRL_ARM_AWAY_BIT    = 1;
  localparam int CTRL_DISARM_BIT      = 2;
  localparam int CTRL_CLEAR_ALARM_BIT = 3;
  localparam int CTRL_CLEAR_FAULT_BIT = 4;

  //----------------------------------------------------------------------------
  // STATUS Register Bits (0x004, Spec Section 7.3)
  //----------------------------------------------------------------------------
  localparam int STAT_ALARM_ACTIVE_BIT = 3;
  localparam int STAT_ENTRY_TMR_BIT    = 4;
  localparam int STAT_EXIT_TMR_BIT     = 5;
  localparam int STAT_KEYPAD_LOCK_BIT  = 6;
  localparam int STAT_SYS_FAULT_BIT    = 7;
  localparam int STAT_CONFIG_BUSY_BIT  = 8;

  //----------------------------------------------------------------------------
  // EVENT_STATUS Register Bits (0x02C, Spec Section 7.7)
  //----------------------------------------------------------------------------
  localparam int EVT_FIFO_EMPTY_BIT    = 0;
  localparam int EVT_FIFO_FULL_BIT     = 1;
  localparam int EVT_FIFO_OVF_BIT      = 2;
  localparam int EVT_AVAILABLE_BIT     = 3;

  //----------------------------------------------------------------------------
  // IRQ_STATUS / IRQ_ENABLE Bits (0x034 / 0x038, Spec Section 7.9)
  //----------------------------------------------------------------------------
  localparam int IRQ_ALARM_BIT         = 0;
  localparam int IRQ_FIRE_BIT          = 1;
  localparam int IRQ_PANIC_BIT         = 2;
  localparam int IRQ_EVENT_AVAIL_BIT   = 3;
  localparam int IRQ_ZONE_FAULT_BIT    = 4;
  localparam int IRQ_KEYPAD_LOCK_BIT   = 5;

  //----------------------------------------------------------------------------
  // Common transaction metadata / response types (Global SCB, PDF Sec 11.4)
  //----------------------------------------------------------------------------
  typedef enum logic [1:0] {
    RSP_ALARM = 2'd0,
    RSP_FIFO  = 2'd1,
    RSP_IRQ   = 2'd2,
    RSP_AHB   = 2'd3
  } global_rsp_type_e;

endpackage : shac_defs_pkg
