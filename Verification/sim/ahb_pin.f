#-------------------------------------------------------------------------------
# File        : ahb_pin.f
# Project     : Smart Home Alarm Controller (SHAC) - Verification
# Simulator   : QuestaSim-64 10.6c
# Description : Compile filelist for shac_defs_pkg, ahb_if, pin_if, ahb_env_pkg,
#               pin_env_pkg, and home_alarm_top.
#-------------------------------------------------------------------------------
+incdir+../tb/env/ahb_env
+incdir+../tb/env/pin_env

../tb/common/shac_defs_pkg.sv
../tb/interfaces/ahb_if.sv
../tb/interfaces/pin_if.sv
../tb/env/ahb_env/ahb_env_pkg.sv
../tb/env/pin_env/pin_env_pkg.sv
../tb/top/home_alarm_top.sv
