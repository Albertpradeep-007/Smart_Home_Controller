#------------------------------------------------------------------------------
# compile.do - Clean QuestaSim compile script for Smart Home Alarm Controller
#
# Usage in QuestaSim Transcript (from project root):
#   do compile.do
#
# Notes:
# - Compiles only the 41 top-level compilation units (excludes the 45 files
#   `included by *_env_pkg.sv, the v1.1 stub Design/home_alarm_top.sv, and the
#   standalone demo Verification/tb/env/sensor_env/sensor_run.sv).
# - Compiles packages in dependency order (alarm_pkg before RTL, shac_defs_pkg
#   before *_env_pkg, *_env_pkg before global_env_pkg and shac_cov_pkg).
#------------------------------------------------------------------------------

if {![info exists WORK_LIB]} {
  set WORK_LIB work
}

if {[file exists $WORK_LIB]} {
  vdel -lib $WORK_LIB -all
}
vlib $WORK_LIB

# 1. RTL package and design modules (v2.0 RTL in Design/rtl/rtl/)
vlog -sv -work $WORK_LIB \
  Design/rtl/rtl/alarm_pkg.sv \
  Design/rtl/rtl/reset_sync.sv \
  Design/rtl/rtl/sync_ff.sv \
  Design/rtl/rtl/toggle_pulse_sync.sv \
  Design/rtl/rtl/req_ack_cdc.sv \
  Design/rtl/rtl/sensor_channel.sv \
  Design/rtl/rtl/sensor_front_end.sv \
  Design/rtl/rtl/async_fifo.sv \
  Design/rtl/rtl/event_fifo_reader.sv \
  Design/rtl/rtl/event_logger.sv \
  Design/rtl/rtl/tick_generator.sv \
  Design/rtl/rtl/programmable_timer.sv \
  Design/rtl/rtl/pin_auth.sv \
  Design/rtl/rtl/zone_manager.sv \
  Design/rtl/rtl/alarm_priority.sv \
  Design/rtl/rtl/alarm_fsm.sv \
  Design/rtl/rtl/alarm_regs.sv \
  Design/rtl/rtl/irq_ctrl.sv \
  Design/rtl/rtl/alarm_core.sv \
  Design/rtl/rtl/ahb_lite_slave.sv \
  Design/rtl/rtl/home_alarm_top.sv

# 2. Shared definitions package
vlog -sv -work $WORK_LIB \
  Verification/tb/common/shac_defs_pkg.sv

# 3. Sub-environment packages (each `includes its own txn/gen/drv/mon/ref/scb/env)
vlog -sv -work $WORK_LIB \
  +incdir+Verification/tb/env/ahb_env \
  Verification/tb/env/ahb_env/ahb_env_pkg.sv

vlog -sv -work $WORK_LIB \
  +incdir+Verification/tb/env/sensor_env \
  Verification/tb/env/sensor_env/sensor_env_pkg.sv

vlog -sv -work $WORK_LIB \
  +incdir+Verification/tb/env/pin_env \
  Verification/tb/env/pin_env/pin_env_pkg.sv

vlog -sv -work $WORK_LIB \
  +incdir+Verification/tb/env/alarm_env \
  Verification/tb/env/alarm_env/alarm_env_pkg.sv

vlog -sv -work $WORK_LIB \
  +incdir+Verification/tb/env/fifo_env \
  Verification/tb/env/fifo_env/fifo_env_pkg.sv

vlog -sv -work $WORK_LIB \
  +incdir+Verification/tb/env/irq_env \
  Verification/tb/env/irq_env/irq_env_pkg.sv

vlog -sv -work $WORK_LIB \
  +incdir+Verification/tb/env/cdc_env \
  Verification/tb/env/cdc_env/cdc_env_pkg.sv

# 4. Dependent packages (global_env_pkg and shac_cov_pkg import the env packages)
vlog -sv -work $WORK_LIB \
  +incdir+Verification/tb/env/global \
  Verification/tb/env/global/global_env_pkg.sv

vlog -sv -work $WORK_LIB \
  Verification/tb/cov/shac_cov_pkg.sv

# 5. Interfaces, SVA assertions, and top-level testbench
vlog -sv -work $WORK_LIB \
  Verification/tb/interfaces/ahb_if.sv \
  Verification/tb/interfaces/sensor_if.sv \
  Verification/tb/interfaces/pin_if.sv \
  Verification/tb/interfaces/alarm_if.sv \
  Verification/tb/interfaces/fifo_mon_if.sv \
  Verification/tb/interfaces/irq_if.sv \
  Verification/tb/interfaces/cdc_if.sv \
  Verification/tb/interfaces/clkrst_if.sv \
  Verification/tb/sva/shac_sva.sv \
  Verification/tb/top/tb_top.sv

echo "=== Clean compile finished ==="
