#!/bin/bash
# Copyright (c) 2026 Jose Nunez-Yanez
# SPDX-License-Identifier: Apache-2.0
# AIE simulation with profiling, and check of C against the reference. usage: aiesim.sh <size>
set -euo pipefail
. "$(dirname "$0")/common.sh"
D=$(design_dir "$1")
log "generating stimulus"
python3 "$D/aie/scripts/generate_stimulus_tiling.py" > /dev/null
cd "$D/aie"; rm -rf aiesim_out
log "aiesim, N=$1"
run_with "$VITIS_AIE" "$PWD/aiesim.log" aiesimulator --pkg-dir=build/Work --input-dir=. --output-dir=aiesim_out --profile
{
  grep -oE 'Total Simulation time [0-9]+ ps, Wall clock time [0-9.]+ s' aiesim.log || true
  python3 "$ROOT/scripts/check_aiesim.py" "$D/aie"
} | tee build/aiesim_result.txt
