#!/bin/sh
# Copyright (c) 2026 Jose Nunez-Yanez
# SPDX-License-Identifier: Apache-2.0
# Runs on the TE0950 (as root), next to dart_linux.elf and aie_work/.
# usage: ./run_board.sh [runs]     default: 10
# Every run checks C element by element. Writes results.csv and full logs to run_<n>.log.
cd "$(dirname "$0")" || exit 1
runs=${1:-10}
[ "$(id -u)" = 0 ] || { echo "Run as root: the program uses /dev/mem and /dev/aie0"; exit 1; }
[ -e /dev/aie0 ] || { echo "/dev/aie0 not found: is the board booted with the BOOT.BIN of this design?"; exit 1; }
echo "run,dart_ms,a72_best_ms" > results.csv
i=1
while [ "$i" -le "$runs" ]; do
  if ! ./dart_linux.elf ./aie_work > "run_$i.log" 2>&1 || ! grep -q 'TEST PASSED' "run_$i.log"; then
    tail -n 5 "run_$i.log"; echo "TEST FAILED in run $i, see run_$i.log"; exit 1
  fi
  hw=$(sed -n 's/.*HW  AIE + PL (dma_hls start->done): *\([0-9.]*\) ms.*/\1/p' "run_$i.log")
  sw=$(sed -n 's/.*SW  A72 NEON, 1 core, D-cache on : *\([0-9.]*\) ms.*/\1/p' "run_$i.log")
  echo "$i,$hw,$sw" >> results.csv
  echo "run $i: PASSED  DART $hw ms  A72 $sw ms"
  i=$((i + 1))
done
summary() { # <column> <name>
  tail -n +2 results.csv | cut -d, -f"$1" | sort -n | awk -v name="$2" '
    { v[NR] = $1 }
    END { m = NR % 2 ? v[(NR + 1) / 2] : (v[NR / 2] + v[NR / 2 + 1]) / 2
          printf "%-5s median %.3f ms  min %.3f  max %.3f  (%d runs)\n", name, m, v[1], v[NR], NR }'
}
echo "ALL TESTS PASSED"
summary 2 DART
summary 3 A72
