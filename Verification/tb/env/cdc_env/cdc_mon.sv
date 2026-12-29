//------------------------------------------------------------------------------
// File        : cdc_mon.sv
// Environment : cdc_env (passive)
// Description : Watches the 3 resets. For every assert/release it emits a
//               cdc_txn. On release it checks the reset was deasserted right
//               after a rising edge of its OWN clock (synchronous deassert).
//------------------------------------------------------------------------------
class cdc_mon;

  virtual cdc_if.MON vif;
  mailbox #(cdc_txn) cdc_mon2scb;

  time         last_edge [3];   // last rising-edge time of each clock
  int unsigned epoch     [3];
  int unsigned event_count;

  localparam time ALIGN_TOL = 1; // ns

  function new(virtual cdc_if.MON vif, mailbox #(cdc_txn) cdc_mon2scb);
    this.vif         = vif;
    this.cdc_mon2scb = cdc_mon2scb;
    this.event_count = 0;
    foreach (last_edge[i]) begin last_edge[i] = 0; epoch[i] = 0; end
  endfunction

  function logic get_rst(int unsigned d);
    case (d)
      0:       return vif.sensor_reset_n;
      1:       return vif.sys_reset_n;
      default: return vif.HRESETn;
    endcase
  endfunction

  // One watcher per domain
  task watch(int unsigned d);
    logic prev, cur;
    cdc_txn t;
    prev = get_rst(d);
    forever begin
      @(vif.sensor_reset_n or vif.sys_reset_n or vif.HRESETn);
      #0; // let the clock-edge tracker update first
      cur = get_rst(d);
      if (cur !== prev) begin
        t           = new();
        t.domain    = d;
        t.is_assert = (cur === 1'b0);
        t.timestamp = $time;
        if (t.is_assert) epoch[d]++;
        t.epoch     = epoch[d];
        t.aligned   = t.is_assert ? 1'b1 : (($time - last_edge[d]) <= ALIGN_TOL);
        event_count++;
        t.display("CDC_MON");
        cdc_mon2scb.put(t.copy());
        prev = cur;
      end
    end
  endtask

  task run();
    fork
      forever @(posedge vif.sensor_clk) last_edge[0] = $time;
      forever @(posedge vif.sys_clk)    last_edge[1] = $time;
      forever @(posedge vif.HCLK)       last_edge[2] = $time;
    join_none
    for (int d = 0; d < 3; d++) begin
      fork
        automatic int unsigned dd = d;
        watch(dd);
      join_none
    end
  endtask

endclass : cdc_mon
