#-------------------------------------------------------------------------------
# File        : shac_full.f
# Project     : Smart Home Alarm Controller (SHAC) - Verification
# Simulator   : QuestaSim-64 2024.1
# Description : Compiles all environments, interfaces, global layer, SVA
#               assertions (shac_sva.sv), and functional coverage (shac_cov_pkg).
#-------------------------------------------------------------------------------
-f shac_envs.f
../tb/sva/shac_sva.sv
../tb/cov/shac_cov_pkg.sv
