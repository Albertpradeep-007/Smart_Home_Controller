# Minimal PIN corner-cases wave layout (no add wave -r /*)
delete wave *

add wave -divider "CLOCK & RESET"
add wave /tb_top/sys_clk /tb_top/sys_reset_n

add wave -divider "PIN INPUTS & HANDSHAKE"
add wave /tb_top/pin_intf/pin_valid /tb_top/pin_intf/pin_ready
add wave -radix hex /tb_top/pin_intf/pin_code /tb_top/dut/u_core/u_pin_auth/secret

add wave -divider "PIN AUTH & LOCKOUT"
add wave -radix unsigned /tb_top/dut/u_core/u_pin_auth/failed /tb_top/dut/u_core/u_pin_auth/fail_limit /tb_top/dut/u_core/u_pin_auth/lock_cfg
add wave /tb_top/dut/u_core/u_pin_auth/auth_good /tb_top/dut/u_core/u_pin_auth/auth_bad /tb_top/dut/u_core/u_pin_auth/lock_start /tb_top/dut/u_core/u_pin_auth/locked

add wave -divider "DUT STATE & AHB"
add wave /tb_top/dut/u_core/state /tb_top/dut/u_core/tick
add wave /tb_top/ahb_intf/HWRITE /tb_top/ahb_intf/HRESP
add wave -radix hex /tb_top/ahb_intf/HADDR /tb_top/ahb_intf/HWDATA

wave zoom full
