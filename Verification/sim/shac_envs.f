#-------------------------------------------------------------------------------
# File        : shac_envs.f
# Project     : Smart Home Alarm Controller (SHAC) - Verification
# Simulator   : QuestaSim-64 10.6c
# Description : Compile filelist for all completed verification environments:
#               ahb_env, pin_env, alarm_env, fifo_env, irq_env + interfaces.
#-------------------------------------------------------------------------------
+incdir+../tb/env/ahb_env
+incdir+../tb/env/sensor_env
+incdir+../tb/env/pin_env
+incdir+../tb/env/alarm_env
+incdir+../tb/env/fifo_env
+incdir+../tb/env/irq_env
+incdir+../tb/env/global

../tb/common/shac_defs_pkg.sv
../tb/interfaces/ahb_if.sv
../tb/interfaces/sensor_if.sv
../tb/interfaces/pin_if.sv
../tb/interfaces/alarm_if.sv
../tb/interfaces/fifo_mon_if.sv
../tb/interfaces/irq_if.sv
../tb/env/ahb_env/ahb_env_pkg.sv
../tb/env/sensor_env/sensor_env_pkg.sv
../tb/env/pin_env/pin_env_pkg.sv
../tb/env/alarm_env/alarm_env_pkg.sv
../tb/env/fifo_env/fifo_env_pkg.sv
../tb/env/irq_env/irq_env_pkg.sv
../tb/env/global/global_env_pkg.sv
../../Design/home_alarm_top.sv
