# Minimal TOGGLE_BUG (toggle_pulse_sync.sv:13) wave layout (no add wave -r /*)
delete wave *

add wave -divider "CLOCKS"
add wave /tb_top/sensor_clk /tb_top/sys_clk

add wave -divider "SENSOR -> TOGGLE -> PULSE SYNC"
add wave /tb_top/sensor_intf/sensor_in[0]
add wave /tb_top/dut/u_sensor/event_toggle[0]
add wave /tb_top/dut/u_sensor/u_events/synced[0]
add wave /tb_top/dut/u_sensor/u_events/previous[0]
add wave /tb_top/dut/u_sensor/u_events/dst_pulse[0]
add wave /tb_top/dut/u_core/rises[0]

wave zoom range 0.4us 4us
