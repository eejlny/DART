# DART
GEMM on AIE-ML

`C = A B` (int16, M = N = K = 256, 512, 1024) on 32 of the 34 AIE-ML compute tiles of the AMD
Versal VE2302 (TE0950 board), as one row of 32 PEs. For each 64-row block of C, each tile
computes a 64 x N/32 slice, accumulating over K in chunks.

- **A**: one PLIO fills a double-buffered memory-tile buffer (`matA_buf`), which retiles the
  row-major A for the kernels and broadcasts it to all 32 tiles. A is sent row-major from DDR,
  with no host-side tiling.
- **B**: one PLIO per tile (32), pre-tiled on the host.
- **C**: the 32 slices are collected in the memory tiles (`c_grp` -> `c_all`) and leave as
  row-major 64-row blocks on one 128-bit PLIO (`outC`).
- **PL**: `dma_hls` (HLS, 300 MHz) reads A and B from DDR and writes C back.

DART + a fused row softmax is in [DART_SMX](https://github.com/eejlny/DART_SMX).

## AIE simulation (C exact against the reference in all three)

| Size | First C (µs) | Last C (µs) |
|---|---|---|
| 256  | 24.1 | 56.9 |
| 512  | 46.6 | 207.5 |
| 1024 | 154.0 | 1836.7 |

## Layout

| Path | Contents |
|---|---|
| `cmt_<n>_300/aie` | AIE graph and `matmult_block` kernel; `scripts/generate_stimulus_tiling.py` writes `data/` (A, B, reference C) |
| `cmt_<n>_300/pl` | `dma_hls` HLS source, testbench and config |
| `cmt_<n>_300/link/link.cfg` | v++ link config (300 MHz, stream connections) |
| `cmt_<n>_300/app` | bare-metal host with the A72 NEON GEMM reference |
| `cmt_<n>_300/app_linux` | PetaLinux host (`dart_linux.elf [aie_work_dir]`) |
| `cmt_<n>_300/linux_boot` | ATF, U-Boot, device tree (32 MB no-map buffer region at 0x7a000000), `boot_linux.bif` |
| `cmt_<n>_300/aiesim_result.txt` | aiesim output check |
| `cmt_aie.sh`, `run_aiesim_cmt.sh` | AIE compile + aiesim + C check |
| `build_clast.sh` | HLS + v++ link at 300 MHz (post-route phys_opt with `b1burst_1024_300/timing_fix/physopt.tcl` if timing fails) + SD image |

## Build

Tools: Vitis 2024.2 (AIE) and 2025.2 (HLS, link, package).

1. `python3 cmt_<n>_300/aie/scripts/generate_stimulus_tiling.py`
2. `./cmt_aie.sh cmt_<n>_300`: AIE compile, aiesim and C check.
3. `REUSE_AIE=1 ./build_clast.sh cmt_<n>_300`: HLS, v++ link, SD image.
4. Linux: v++ `--package.defer_aie_run --package.no_image`, then bootgen with
   `cmt_<n>_300/linux_boot/boot_linux.bif`.

The scripts, `aie/aiecompiler.cfg` and `boot_linux.bif` use absolute paths of the original
build machine (`/mnt/tmp/dart/hls_2025_2`, the VE2302 platform under
`/mnt/tmp/workspace_2026_rc`, `/tools/Xilinx`), which have to be adapted elsewhere.
