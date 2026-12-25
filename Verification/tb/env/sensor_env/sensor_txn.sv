//====================================================================
// File        : sensor_txn.sv   (env/sensor_env)
// Description : One sensor event (what the sensor driver must do)
// Needs       : NUM_ZONES, DEBOUNCE_CYCLES visible from the including
//               package (shared config package).
//====================================================================

// The four kinds of sensor event.
typedef enum {PULSE, GLITCH, BOUNCE, HOLD} sensor_mode_e;

class sensor_txn;
  rand int unsigned  zone;          // which sensor_in bit changes
  rand sensor_mode_e mode;          // kind of event
  rand int unsigned  width_cycles;  // active time, in sensor_clk cycles
  rand int unsigned  offset_ns;     // random start delay, in ns (async)
  rand int unsigned  bounce_count;  // extra toggles, BOUNCE only

  constraint c_zone   { zone < NUM_ZONES; }
  constraint c_offset { offset_ns inside {[0:50]}; }

  // Mostly normal pulses, some nasty cases.
  constraint c_mode_dist {
    mode dist {PULSE := 6, GLITCH := 2, BOUNCE := 2, HOLD := 1};
  }

  // No valid glitch width exists when DEBOUNCE_CYCLES <= 1.
  constraint c_glitch_possible { (DEBOUNCE_CYCLES <= 1) -> (mode != GLITCH); }

  constraint c_width {
    (mode == GLITCH) -> width_cycles inside {[1 : DEBOUNCE_CYCLES-1]};
    (mode == PULSE)  -> width_cycles inside {[DEBOUNCE_CYCLES+2 : DEBOUNCE_CYCLES+10]};
    (mode == BOUNCE) -> width_cycles inside {[DEBOUNCE_CYCLES+2 : DEBOUNCE_CYCLES+10]};
    (mode == HOLD)   -> width_cycles inside {[50 : 100]};
  }

  constraint c_bounce {
    (mode == BOUNCE) -> bounce_count inside {[2:6]};
    (mode != BOUNCE) -> bounce_count == 0;
  }

  function void print(string tag = "");
    $display("%s zone=%0d mode=%s width=%0d cycles offset=%0d ns bounces=%0d",
             tag, zone, mode.name(), width_cycles, offset_ns, bounce_count);
  endfunction
endclass