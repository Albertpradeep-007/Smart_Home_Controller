# Minimal FSM_07 (motion in ARMED_STAY bug) wave layout (no add wave -r /*)
delete wave *

add wave -divider "CLOCK & INPUT"
add wave /tb_top/sys_clk /tb_top/sensor_clk
add wave -radix bin /tb_top/sensor_intf/sensor_in /tb_top/dut/u_core/levels

add wave -divider "ZONE CONFIG & BUG"
add wave -radix unsigned /tb_top/dut/u_core/zone_type
add wave /tb_top/dut/u_core/away_mode
add wave -radix bin /tb_top/dut/u_core/u_zones/motion_active

add wave -divider "STATE & ALARM"
add wave /tb_top/dut/u_core/state /tb_top/alarm_intf/alarm_active /tb_top/alarm_intf/siren /tb_top/alarm_intf/strobe
add wave -radix unsigned /tb_top/dut/u_core/reported_reason /tb_top/dut/u_core/reported_zone

wave zoom range 6us 10.7us
