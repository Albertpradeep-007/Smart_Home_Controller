module zone_manager #(parameter int N=8)(
  input logic [N-1:0] levels, rises, enable_mask, bypass_mask,
  input logic [2:0] zone_type [0:N-1],
  input logic away_mode,
  output logic [N-1:0] entry_active, perim_active, motion_active,
  output logic [N-1:0] fire_active, panic_active, entry_open, perim_open
);
  import alarm_pkg::*;
  always_comb begin
    entry_active='0; perim_active='0; motion_active='0;
    fire_active='0; panic_active='0; entry_open='0; perim_open='0;
    for(int i=0;i<N;i++) if(enable_mask[i]) begin
      case(zone_type[i])
        ENTRY: if(!bypass_mask[i]) begin
          entry_active[i]=levels[i] || rises[i]; entry_open[i]=levels[i];
        end
        PERIMETER: begin
          perim_active[i]=levels[i] || rises[i]; perim_open[i]=levels[i] && !bypass_mask[i];
        end
        MOTION: if(!bypass_mask[i])
          motion_active[i]=levels[i] || rises[i];
        FIRE: fire_active[i]=levels[i] || rises[i];
        PANIC: panic_active[i]=levels[i] || rises[i];
        default: ;
      endcase
    end
  end
endmodule
