#!/usr/bin/env python3
# Copyright (c) 2026 Jose Nunez-Yanez
# SPDX-License-Identifier: Apache-2.0
"""Compare the C stream written by aiesimulator with the reference.

usage: check_aiesim.py <aie folder>     exit code 0 if every element matches
"""
import re
import sys
from pathlib import Path

import numpy as np

aie = Path(sys.argv[1])
ref = np.load(aie / "data" / "reference_C.npy").astype(np.int64)
expected = (((ref + 32768) % 65536) - 32768).ravel()      # low 16 bits, signed
text = (aie / "aiesim_out" / "data" / "c_out.txt").read_text()

times = [int(t) for t in re.findall(r"^T (\d+) ps", text, re.M)]
got = np.array([int(x) for line in text.splitlines() if line and line[0] != "T"
                for x in line.split()], dtype=np.int64)
if times:
    print(f"First C beat {min(times) / 1e6:.2f} us, last C beat {max(times) / 1e6:.2f} us")
if got.size != expected.size:
    print(f"TEST FAILED: {got.size} elements of C, expected {expected.size}")
    sys.exit(1)
bad = int((got != expected).sum())
print(f"C checked: {got.size} elements, {bad} mismatches")
print("TEST FAILED" if bad else "TEST PASSED")
sys.exit(1 if bad else 0)
