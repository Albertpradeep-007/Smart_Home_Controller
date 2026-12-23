# Smart Home Alarm Controller — Verification

SystemVerilog (class-based, non-UVM) verification environment for the **Smart Home Alarm Controller** targeting **QuestaSim-64 10.6c**.

## Structure

- `Design/` — Project specification (`Smart Home Alarm Controller_Spec.docx`)
- `Verification/` — Verification plan (`Veification_plan.pdf`) and testbench:
  - `tb/common/` — Shared package (`shac_defs_pkg.sv`)
  - `tb/top/` — Top-level DUT interface (`home_alarm_top.sv`)
  - `tb/interfaces/` — SV interfaces (`ahb_if`, `sensor_if`, `pin_if`, `alarm_if`, `irq_if`, `cr_if`, `fifo_mon_if`)
  - `tb/env/` — Verification sub-environments (`ahb_env`, `sensor_env`, `pin_env`, `alarm_env`, `fifo_env`, `irq_env`, `cdc_env`, `global`)
  - `tb/sva/`, `tb/cov/`, `tb/tests/` — Assertions, functional coverage, and tests
  - `sim/` — QuestaSim simulation scripts

## Team

- Tummala Pradeep
- Jasmeen Kaur
