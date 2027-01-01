// Selection is independent of emergency latch generation.
module alarm_priority #(parameter int N=8)(
  input logic [N-1:0] entry_active, perim_active, motion_active,
  input logic [N-1:0] fire_active, panic_active, fault_bits,
  input logic [4:0] entry_zone,
  input logic burg, fire_alarm, panic_alarm,
  input logic [2:0] burg_reason,
  input logic [4:0] burg_zone, fire_zone, panic_zone,
  output logic [4:0] first_entry, first_fire, first_panic, first_fault,
  output logic [4:0] candidate_zone, reported_zone,
  output logic [2:0] candidate_reason, reported_reason
);
  import alarm_pkg::*;
  function automatic logic [4:0] first_zone(input logic [N-1:0] bits);
    logic found;
    begin
      first_zone=0; found=0;
      for(int i=0;i<N;i++) if(bits[i] && !found) begin
        first_zone=5'(i); found=1;
      end
    end
  endfunction
  assign first_entry=first_zone(entry_active);
  assign first_fire=first_zone(fire_active);
  assign first_panic=first_zone(panic_active);
  assign first_fault=first_zone(fault_bits);
  always_comb begin
    candidate_reason=REASON_ENTRY; candidate_zone=entry_zone;
    if(|perim_active) begin
      candidate_reason=REASON_PERIM; candidate_zone=first_zone(perim_active);
    end else if(|motion_active) begin
      candidate_reason=REASON_MOTION; candidate_zone=first_zone(motion_active);
    end
  end
  always_comb begin
    reported_reason=REASON_NONE; reported_zone=0;
    if(fire_alarm) begin reported_reason=REASON_FIRE; reported_zone=fire_zone; end
    else if(panic_alarm) begin reported_reason=REASON_PANIC; reported_zone=panic_zone; end
    else if(burg) begin reported_reason=burg_reason; reported_zone=burg_zone; end
  end
endmodule
