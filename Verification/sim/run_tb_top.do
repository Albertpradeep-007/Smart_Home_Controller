#-------------------------------------------------------------------------------
# File        : run_tb_top.do
# Project     : Smart Home Alarm Controller (SHAC) - Verification
# Simulator   : QuestaSim-64 2024.1
# Usage:
#   GUI + Waveforms : vsim -do run_tb_top.do
#   CLI (batch)     : vsim -c -do "do run_tb_top.do; quit -f"
#-------------------------------------------------------------------------------
if {![file exists work]} {
  vlib work
}
vmap work work

vlog -sv -mfcu +acc -timescale 1ns/1ps -cover bcefst -f tb_top.f

vsim -voptargs=+acc -coverage -sv_seed random work.tb_top +TEST=SMOKE

# Log all signals to Questa WLF waveform database
log -r /*

# Group waveforms cleanly by domain (GUI mode)
if {![batch_mode]} {
  add wave -divider "CLOCKS & RESETS"
  add wave /tb_top/sensor_clk /tb_top/sensor_reset_n
  add wave /tb_top/sys_clk    /tb_top/sys_reset_n
  add wave /tb_top/HCLK       /tb_top/HRESETn

  add wave -divider "SENSOR INTERFACE"
  add wave -hex /tb_top/sensor_intf/sensor_in

  add wave -divider "KEYPAD / PIN INTERFACE"
  add wave /tb_top/pin_intf/pin_valid
  add wave -hex /tb_top/pin_intf/pin_code
  add wave /tb_top/pin_intf/pin_ready

  add wave -divider "AHB-LITE SLAVE INTERFACE"
  add wave /tb_top/ahb_intf/HSEL /tb_top/ahb_intf/HWRITE /tb_top/ahb_intf/HTRANS
  add wave -hex /tb_top/ahb_intf/HADDR /tb_top/ahb_intf/HWDATA /tb_top/ahb_intf/HRDATA
  add wave /tb_top/ahb_intf/HSIZE /tb_top/ahb_intf/HREADY /tb_top/ahb_intf/HREADYOUT /tb_top/ahb_intf/HRESP

  add wave -divider "ALARM OUTPUTS"
  add wave /tb_top/alarm_intf/alarm_active /tb_top/alarm_intf/siren /tb_top/alarm_intf/strobe
  add wave /tb_top/alarm_intf/fire_alarm   /tb_top/alarm_intf/panic_alarm

  add wave -divider "INTERRUPT"
  add wave /tb_top/irq_intf/irq
}

run -all
if {![batch_mode]} {
  wave zoom full
}
