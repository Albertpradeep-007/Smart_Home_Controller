// System-domain integration. Functional policies live in dedicated modules.
module alarm_core #(
  parameter int N=8, PIN_W=16, TW=24, EW=32,
  parameter int CLOCK_HZ=50_000_000, TICK_HZ=1000
)(
  input logic clk, rst_n,
  input logic [N-1:0] levels, rises,
  input logic pin_valid, input logic [PIN_W-1:0] pin_code,
  output logic pin_ready,
  input logic access_now, write_en,
  input logic [31:0] addr, wdata,
  output logic access_error,
  output logic [31:0] read_value,
  output logic siren, strobe, alarm_active, fire_alarm, panic_alarm, irq_sys,
  input logic fifo_full,
  output logic event_valid,
  output logic [EW-1:0] event_word,
  output logic overflow
);
  import alarm_pkg::*;
  state_t state;
  logic tick, away_mode, burg;
  logic [2:0] zone_type [0:N-1];
  logic [N-1:0] enable_mask, bypass_mask, faults, fault_bits;
  logic [N-1:0] entry_active, perim_active, motion_active, fire_active, panic_active;
  logic [N-1:0] entry_open, perim_open;
  logic [TW-1:0] entry_cfg, exit_cfg, duration_cfg, lock_cfg;
  logic [PIN_W-1:0] secret, sw_pin;
  logic [7:0] fail_limit;
  logic arm_stay, arm_away, clear_fault, sw_reserve, sw_valid;
  logic auth_good, auth_bad, locked, lock_start;
  logic arm_accept, armed_set, fault_set, fire_set, panic_set, burg_set;
  logic [2:0] burg_reason, candidate_reason, reported_reason;
  logic [4:0] burg_zone, fire_zone, panic_zone, entry_zone;
  logic [4:0] first_entry, first_fire, first_panic, first_fault, candidate_zone, reported_zone;
  logic [5:0] irq_status, irq_mask, irq_clear, mask_data, irq_set;
  logic mask_write;
  tick_generator #(.CLOCK_HZ(CLOCK_HZ),.TICK_HZ(TICK_HZ)) u_tick(
      .clk(clk), .rst_n(rst_n), .tick(tick));
  alarm_regs #(.N(N),.PIN_W(PIN_W),.TW(TW),.TICK_HZ(TICK_HZ)) u_regs(
      .clk(clk), .rst_n(rst_n), .access_now(access_now),
      .write_en(write_en), .addr(addr), .wdata(wdata),
      .read_value(read_value), .access_error(access_error), .state(state),
      .levels(levels), .faults(faults), .locked(locked),
      .alarm_active(alarm_active), .fire_alarm(fire_alarm), .panic_alarm(panic_alarm),
      .reported_reason(reported_reason), .reported_zone(reported_zone), .irq_status(irq_status),
      .irq_mask(irq_mask), .enable_mask(enable_mask), .bypass_mask(bypass_mask),
      .zone_type(zone_type), .entry_cfg(entry_cfg), .exit_cfg(exit_cfg),
      .duration_cfg(duration_cfg), .lock_cfg(lock_cfg), .secret(secret),
      .fail_limit(fail_limit), .arm_stay(arm_stay), .arm_away(arm_away),
      .clear_fault(clear_fault), .sw_reserve(sw_reserve), .sw_valid(sw_valid),
      .sw_pin(sw_pin), .irq_clear(irq_clear), .mask_data(mask_data),
      .mask_write(mask_write));
  pin_auth #(.PIN_W(PIN_W),.TW(TW)) u_pin_auth(
      .clk(clk), .rst_n(rst_n), .tick(tick),
      .pin_valid(pin_valid), .pin_code(pin_code), .sw_reserve(sw_reserve),
      .sw_valid(sw_valid), .sw_pin(sw_pin), .secret(secret),
      .fail_limit(fail_limit), .lock_cfg(lock_cfg), .pin_ready(pin_ready),
      .auth_good(auth_good), .auth_bad(auth_bad), .locked(locked),
      .lock_start(lock_start));
  zone_manager #(.N(N)) u_zones(
      .levels(levels), .rises(rises), .enable_mask(enable_mask),
      .bypass_mask(bypass_mask), .zone_type(zone_type), .away_mode(away_mode),
      .entry_active(entry_active), .perim_active(perim_active), .motion_active(motion_active),
      .fire_active(fire_active), .panic_active(panic_active), .entry_open(entry_open),
      .perim_open(perim_open));
  alarm_priority #(.N(N)) u_priority(
      .entry_active(entry_active), .perim_active(perim_active), .motion_active(motion_active),
      .fire_active(fire_active), .panic_active(panic_active), .fault_bits(fault_bits),
      .entry_zone(entry_zone), .burg(burg), .fire_alarm(fire_alarm),
      .panic_alarm(panic_alarm), .burg_reason(burg_reason), .burg_zone(burg_zone),
      .fire_zone(fire_zone), .panic_zone(panic_zone), .first_entry(first_entry),
      .first_fire(first_fire), .first_panic(first_panic), .first_fault(first_fault),
      .candidate_zone(candidate_zone), .reported_zone(reported_zone), .candidate_reason(candidate_reason),
      .reported_reason(reported_reason));
  alarm_fsm #(.N(N),.TW(TW)) u_fsm(
      .clk(clk), .rst_n(rst_n), .tick(tick),
      .arm_stay(arm_stay), .arm_away(arm_away), .auth_good(auth_good),
      .clear_fault(clear_fault), .entry_active(entry_active), .perim_active(perim_active),
      .motion_active(motion_active), .fire_active(fire_active), .panic_active(panic_active),
      .entry_open(entry_open), .perim_open(perim_open), .first_entry(first_entry),
      .first_fire(first_fire), .first_panic(first_panic), .candidate_zone(candidate_zone),
      .candidate_reason(candidate_reason), .entry_cfg(entry_cfg), .exit_cfg(exit_cfg),
      .duration_cfg(duration_cfg), .state(state), .away_mode(away_mode),
      .burg(burg), .fire_alarm(fire_alarm), .panic_alarm(panic_alarm),
      .burg_reason(burg_reason), .burg_zone(burg_zone), .fire_zone(fire_zone),
      .panic_zone(panic_zone), .entry_zone(entry_zone), .faults(faults),
      .fault_bits(fault_bits), .arm_accept(arm_accept), .armed_set(armed_set),
      .fault_set(fault_set), .fire_set(fire_set), .panic_set(panic_set),
      .burg_set(burg_set), .siren(siren), .strobe(strobe),
      .alarm_active(alarm_active));
  event_logger #(.EW(EW)) u_events(
      .clk(clk), .rst_n(rst_n), .tick(tick),
      .state(state), .fire_set(fire_set), .panic_set(panic_set),
      .burg_set(burg_set), .fault_set(fault_set), .lock_start(lock_start),
      .auth_bad(auth_bad), .auth_good(auth_good), .arm_accept(arm_accept),
      .armed_set(armed_set), .first_fire(first_fire), .first_panic(first_panic),
      .candidate_zone(candidate_zone), .first_fault(first_fault), .fifo_full(fifo_full),
      .event_valid(event_valid), .event_word(event_word), .overflow(overflow),
      .irq_set(irq_set));
  irq_ctrl u_irq(.clk(clk),.rst_n(rst_n),.hw_set(irq_set),.sw_clear(irq_clear),
    .mask_write(mask_write),.mask_data(mask_data),.status(irq_status),.mask(irq_mask),
    .irq(irq_sys));
endmodule
