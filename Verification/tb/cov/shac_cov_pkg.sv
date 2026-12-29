//------------------------------------------------------------------------------
// File        : shac_cov_pkg.sv
// Project     : Smart Home Alarm Controller (SHAC) - Verification
// Simulator   : QuestaSim-64 2024.1 (SystemVerilog-2012)
// Description : Functional Coverage Package targeting >= 95% coverage
//               (Spec Sec 9.6 & Verification Plan Sec 14).
//               Includes covergroups for AHB, Sensor, PIN, Alarm FSM, FIFO,
//               and IRQ, wrapped in a reusable shac_cov_collector class.
//------------------------------------------------------------------------------
package shac_cov_pkg;

  import shac_defs_pkg::*;
  import ahb_env_pkg::*;
  import sensor_env_pkg::*;
  import pin_env_pkg::*;
  import alarm_env_pkg::*;
  import fifo_env_pkg::*;
  import irq_env_pkg::*;

  //============================================================================
  // 1. AHB-Lite Functional Coverage
  //============================================================================
  covergroup ahb_cg with function sample(ahb_txn tr);
    option.per_instance = 1;
    option.name         = "ahb_cg";

    cp_addr : coverpoint tr.addr {
      bins control        = {REG_CONTROL};
      bins status         = {REG_STATUS};
      bins entry_delay    = {REG_ENTRY_DELAY};
      bins exit_delay     = {REG_EXIT_DELAY};
      bins alarm_duration = {REG_ALARM_DURATION};
      bins pin_config     = {REG_PIN_CONFIG};
      bins zone_enable    = {REG_ZONE_ENABLE};
      bins zone_bypass    = {REG_ZONE_BYPASS};
      bins zone_status    = {REG_ZONE_STATUS};
      bins zone_fault     = {REG_ZONE_FAULT};
      bins alarm_status   = {REG_ALARM_STATUS};
      bins event_status   = {REG_EVENT_STATUS};
      bins event_data     = {REG_EVENT_DATA};
      bins irq_status     = {REG_IRQ_STATUS};
      bins irq_enable     = {REG_IRQ_ENABLE};
      bins version        = {REG_VERSION};
      bins invalid        = default;
    }

    cp_rw : coverpoint tr.hwrite {
      bins RD = {1'b0};
      bins WR = {1'b1};
    }

    cp_size : coverpoint tr.hsize {
      bins BYTE = {HSIZE_BYTE};
      bins HALF = {HSIZE_HALF};
      bins WORD = {HSIZE_WORD};
    }

    cp_trans : coverpoint tr.htrans {
      bins IDLE   = {HTRANS_IDLE};
      bins NONSEQ = {HTRANS_NONSEQ};
      bins SEQ    = {HTRANS_SEQ};
    }

    cp_resp : coverpoint tr.hresp {
      bins OKAY  = {HRESP_OKAY};
      bins ERROR = {HRESP_ERROR};
    }

    cx_addr_rw : cross cp_addr, cp_rw;
  endgroup

  //============================================================================
  // 2. Sensor & Zone Functional Coverage
  //============================================================================
  covergroup sensor_cg with function sample(sensor_txn tr);
    option.per_instance = 1;
    option.name         = "sensor_cg";

    cp_zone : coverpoint tr.zone {
      bins zones[] = {[0:NUM_ZONES-1]};
    }

    cp_mode : coverpoint tr.mode {
      bins pulse  = {PULSE};
      bins glitch = {GLITCH};
      bins bounce = {BOUNCE};
      bins hold   = {HOLD};
    }

    cp_width : coverpoint tr.width_cycles {
      bins glitch_w   = {[1:DEBOUNCE_CYCLES-1]};
      bins boundary_w = {DEBOUNCE_CYCLES};
      bins pulse_w    = {[DEBOUNCE_CYCLES+1:49]};
      bins hold_w     = {[50:200]};
    }

    cp_offset : coverpoint tr.offset_ns {
      bins zero = {0};
      bins low  = {[1:15]};
      bins mid  = {[16:35]};
      bins high = {[36:50]};
    }

    cx_zone_mode : cross cp_zone, cp_mode;
  endgroup

  //============================================================================
  // 3. PIN Authentication Functional Coverage
  //============================================================================
  covergroup pin_cg with function sample(pin_txn tr);
    option.per_instance = 1;
    option.name         = "pin_cg";

    cp_valid : coverpoint tr.pin_valid {
      bins invalid = {1'b0};
      bins valid   = {1'b1};
    }

    cp_ready : coverpoint tr.pin_ready {
      bins not_ready = {1'b0};
      bins ready     = {1'b1};
    }

    cp_auth : coverpoint tr.exp_auth {
      bins rejected = {1'b0};
      bins accepted = {1'b1};
    }

    cp_lockout : coverpoint tr.exp_lockout {
      bins unlocked = {1'b0};
      bins locked   = {1'b1};
    }

    cx_auth_lock : cross cp_auth, cp_lockout;
  endgroup

  //============================================================================
  // 4. Alarm FSM & Priority Functional Coverage
  //============================================================================
  covergroup alarm_cg with function sample(alarm_txn tr);
    option.per_instance = 1;
    option.name         = "alarm_cg";

    cp_state : coverpoint tr.next_state {
      bins disarmed    = {ST_DISARMED};
      bins exit_delay  = {ST_EXIT_DELAY};
      bins armed_stay  = {ST_ARMED_STAY};
      bins armed_away  = {ST_ARMED_AWAY};
      bins entry_delay = {ST_ENTRY_DELAY};
      bins alarm       = {ST_ALARM};
      bins fault       = {ST_FAULT};
    }

    cp_reason : coverpoint tr.alarm_reason {
      bins none          = {RSN_NONE};
      bins entry_timeout = {RSN_ENTRY_TIMEOUT};
      bins motion        = {RSN_MOTION};
      bins perimeter     = {RSN_PERIMETER};
      bins panic         = {RSN_PANIC};
      bins fire          = {RSN_FIRE};
    }

    cp_fire  : coverpoint tr.fire_alarm  { bins off = {1'b0}; bins on = {1'b1}; }
    cp_panic : coverpoint tr.panic_alarm { bins off = {1'b0}; bins on = {1'b1}; }

    cx_state_reason : cross cp_state, cp_reason;
  endgroup

  //============================================================================
  // 5. Event FIFO Functional Coverage
  //============================================================================
  covergroup fifo_cg with function sample(fifo_txn tr);
    option.per_instance = 1;
    option.name         = "fifo_cg";

    cp_kind     : coverpoint tr.kind       { bins status_rd = {FIFO_STATUS_RD}; bins data_rd = {FIFO_DATA_RD}; }
    cp_full     : coverpoint tr.full       iff (tr.kind == FIFO_STATUS_RD) { bins not_full = {1'b0}; bins full = {1'b1}; }
    cp_empty    : coverpoint tr.empty      iff (tr.kind == FIFO_STATUS_RD) { bins not_empty = {1'b0}; bins empty = {1'b1}; }
    cp_overflow : coverpoint tr.overflow   iff (tr.kind == FIFO_STATUS_RD) { bins no_ovf = {1'b0}; bins ovf = {1'b1}; }
    cp_avail    : coverpoint tr.available  iff (tr.kind == FIFO_STATUS_RD) { bins no_evt = {1'b0}; bins evt = {1'b1}; }
    cp_resp_err : coverpoint tr.resp_error { bins okay = {1'b0}; bins err = {1'b1}; }

    cx_flags : cross cp_full, cp_empty;
  endgroup

  //============================================================================
  // 6. Interrupt (IRQ) Functional Coverage
  //============================================================================
  covergroup irq_cg with function sample(irq_txn tr);
    option.per_instance = 1;
    option.name         = "irq_cg";

    cp_irq       : coverpoint tr.irq { bins low = {1'b0}; bins high = {1'b1}; }
    cp_src_alarm : coverpoint tr.irq_status[IRQ_ALARM_BIT]       { bins clr = {0}; bins set = {1}; }
    cp_src_fire  : coverpoint tr.irq_status[IRQ_FIRE_BIT]        { bins clr = {0}; bins set = {1}; }
    cp_src_panic : coverpoint tr.irq_status[IRQ_PANIC_BIT]       { bins clr = {0}; bins set = {1}; }
    cp_src_evt   : coverpoint tr.irq_status[IRQ_EVENT_AVAIL_BIT] { bins clr = {0}; bins set = {1}; }
    cp_src_fault : coverpoint tr.irq_status[IRQ_ZONE_FAULT_BIT]  { bins clr = {0}; bins set = {1}; }
    cp_src_lock  : coverpoint tr.irq_status[IRQ_KEYPAD_LOCK_BIT] { bins clr = {0}; bins set = {1}; }
  endgroup

  //============================================================================
  // Unified Coverage Collector Class
  //============================================================================
  class shac_cov_collector;
    ahb_cg    u_ahb_cg;
    sensor_cg u_sensor_cg;
    pin_cg    u_pin_cg;
    alarm_cg  u_alarm_cg;
    fifo_cg   u_fifo_cg;
    irq_cg    u_irq_cg;

    function new();
      u_ahb_cg    = new();
      u_sensor_cg = new();
      u_pin_cg    = new();
      u_alarm_cg  = new();
      u_fifo_cg   = new();
      u_irq_cg    = new();
    endfunction

    function void sample_ahb(ahb_txn tr);       u_ahb_cg.sample(tr);    endfunction
    function void sample_sensor(sensor_txn tr); u_sensor_cg.sample(tr); endfunction
    function void sample_pin(pin_txn tr);       u_pin_cg.sample(tr);    endfunction
    function void sample_alarm(alarm_txn tr);   u_alarm_cg.sample(tr);  endfunction
    function void sample_fifo(fifo_txn tr);     u_fifo_cg.sample(tr);   endfunction
    function void sample_irq(irq_txn tr);       u_irq_cg.sample(tr);    endfunction

    function void report();
      real avg_cov;
      avg_cov = (u_ahb_cg.get_coverage()    +
                 u_sensor_cg.get_coverage() +
                 u_pin_cg.get_coverage()    +
                 u_alarm_cg.get_coverage()  +
                 u_fifo_cg.get_coverage()   +
                 u_irq_cg.get_coverage()) / 6.0;

      $display("============================================================");
      $display("[SHAC_COV] FUNCTIONAL COVERAGE SUMMARY");
      $display("  AHB Coverage    : %6.2f%%", u_ahb_cg.get_coverage());
      $display("  Sensor Coverage : %6.2f%%", u_sensor_cg.get_coverage());
      $display("  PIN Coverage    : %6.2f%%", u_pin_cg.get_coverage());
      $display("  Alarm Coverage  : %6.2f%%", u_alarm_cg.get_coverage());
      $display("  FIFO Coverage   : %6.2f%%", u_fifo_cg.get_coverage());
      $display("  IRQ Coverage    : %6.2f%%", u_irq_cg.get_coverage());
      $display("  AVERAGE         : %6.2f%% (target >= 95.00%%)", avg_cov);
      $display("============================================================");
    endfunction
  endclass : shac_cov_collector

endpackage : shac_cov_pkg
