#-------------------------------------------------------------------------------
# File        : run_ahb_pin.do
# Project     : Smart Home Alarm Controller (SHAC) - Verification
# Simulator   : QuestaSim-64 10.6c
# Usage       : From Verification/sim/, run:
#                 vsim -c -do run_ahb_pin.do
#-------------------------------------------------------------------------------
if {[file exists work]} {
  vdel -lib work -all
}
vlib work
vmap work work

# Compile with SystemVerilog-2012 and coverage instrumentation ready
vlog -sv -mfcu +acc -cover bcefst -f shac_envs.f ../tb/tests/test_all_gens.sv

echo "=== Compile completed — run on licensed vsim: vsim -c work.test_all_gens -do \"run -all; quit -f\" ==="
