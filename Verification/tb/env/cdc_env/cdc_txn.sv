//------------------------------------------------------------------------------
// File        : cdc_txn.sv
// Environment : cdc_env (passive)
// Description : One reset event observed on one clock domain.
//------------------------------------------------------------------------------
class cdc_txn;

  int unsigned domain;      // 0 = sensor, 1 = sys, 2 = AHB (HCLK)
  bit          is_assert;   // 1 = reset asserted (went low), 0 = released
  bit          aligned;     // release happened on own clock edge (sync deassert)
  time         timestamp;
  int unsigned epoch;       // number of resets seen so far on this domain

  function string domain_name();
    case (domain)
      0:       return "SENSOR(sensor_clk)";
      1:       return "SYS(sys_clk)";
      2:       return "AHB(HCLK)";
      default: return "UNKNOWN";
    endcase
  endfunction

  function cdc_txn copy();
    cdc_txn t = new();
    t.domain    = domain;
    t.is_assert = is_assert;
    t.aligned   = aligned;
    t.timestamp = timestamp;
    t.epoch     = epoch;
    return t;
  endfunction

  function void display(string tag = "CDC_TXN");
    $display("[%0t] [%s] domain=%s reset %s aligned=%0b epoch=%0d",
             $time, tag, domain_name(),
             is_assert ? "ASSERT" : "RELEASE", aligned, epoch);
  endfunction

endclass : cdc_txn
