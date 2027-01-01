// Common encodings and register offsets for specification 1.2a.
package alarm_pkg;
  typedef enum logic [2:0] {
    DISARMED=0, EXIT_DELAY=1, ARMED_STAY=2, ARMED_AWAY=3,
    ENTRY_DELAY=4, ALARM=5, FAULT=6
  } state_t;
  localparam logic [2:0] UNUSED=0, ENTRY=1, PERIMETER=2, MOTION=3, FIRE=4, PANIC=5;
  localparam logic [2:0] REASON_NONE=0, REASON_ENTRY=1, REASON_MOTION=2,
      REASON_PERIM=3, REASON_PANIC=4, REASON_FIRE=5;
  localparam logic [31:0] ADDR_CONTROL='h00, ADDR_STATUS='h04,
      ADDR_ENTRY_DELAY='h08, ADDR_EXIT_DELAY='h0c, ADDR_DURATION='h10,
      ADDR_PIN='h14, ADDR_ENABLE='h18, ADDR_BYPASS='h1c,
      ADDR_ZONE_STATUS='h20, ADDR_FAULT='h24, ADDR_ALARM_STATUS='h28,
      ADDR_EVENT_STATUS='h2c, ADDR_EVENT_DATA='h30, ADDR_IRQ_STATUS='h34,
      ADDR_IRQ_MASK='h38, ADDR_VERSION='h3c, ADDR_LOCK='h40,
      ADDR_FAIL_LIMIT='h44, ADDR_ZONE_TYPE='h100;
  localparam logic [31:0] VERSION=32'h0001_0200;
  localparam logic [3:0] EV_ARM=1, EV_ARMED=2, EV_AUTH=3, EV_BURG=4,
      EV_FIRE=5, EV_PANIC=6, EV_BAD_PIN=7, EV_FAULT=8, EV_LOCK=10;
endpackage
