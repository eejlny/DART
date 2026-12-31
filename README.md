# DART

**DART (DMA-descriptor Accelerator for Retiled Tensors)** is an accelerator for matrix
multiplication (GEMM) on AMD Versal AI Edge devices. It runs on the AI Engine-ML (AIE-ML) array
of the VE2302 and has been tested on the Trenz TE0950 board.

AI Engine kernels need their matrices split into small tiles, while applications store them row by
row. Converting between the two layouts is usually done on the host CPU or in programmable logic
(PL), which costs time and on-chip memory. DART does this conversion for the input A, and merges
the result C back into row-major order, with the DMA engines of the AIE-ML **Memory Tiles**. This
takes no time on the AIE cores and needs no large buffers in the PL.

- `C = A B` with int16 matrices of 256, 512 and 1024
- 32 of the 34 AIE-ML tiles, 8 Memory Tiles and no DSP slices
- A, B and C all stay row-major in DDR; the host does no tiling
- 6.9x to 18.2x faster than TEMPUS, which does the conversion in the PL, and 4.6x to 6.5x faster
  than a PL-only design with DSP slices, on the same board

This repository has the full source, the board platform, and the scripts to build and test DART.
The design and its evaluation are described in the [paper](#paper).

## How it works

The 32 tiles work as one row of processing elements. For each 64-row block of C, each tile computes
a 64 x N/32 slice, accumulating over K in chunks.

- **A**: one PLIO fills a double-buffered memory-tile buffer (`matA_buf`), which retiles the
  row-major A for the kernels and broadcasts it to all 32 tiles.
- **B**: one PLIO per tile (32). `dma_hls` reads B row-major from DDR and puts it in kernel
  order with a small LUTRAM buffer, so B can change at every run.
- **C**: the 32 slices are collected in the memory tiles (`c_grp` -> `c_all`) and leave as
  row-major 64-row blocks on one 128-bit PLIO (`outC`).
- **PL**: `dma_hls` (HLS, 300 MHz) reads A and B from DDR and writes C back.

DART with a fused row softmax is in [DART_SMX](https://github.com/eejlny/DART_SMX).

## Quick start

```bash
git clone https://github.com/eejlny/DART && cd DART
cp settings.sh.example settings.sh      # then edit the paths
make platform                           # unpacks the TE0950 platform
make check-env                          # shows what is missing

make csim   SIZE=256                    # test the PL data mover (C simulation)
make aiesim SIZE=256                    # test the AIE graph (compile, simulate, check C)
```

To test on the board, see [below](#test-on-the-te0950-board). `SIZE` is 256 (default), 512 or
1024. Start with 256: the 1024 AIE simulation alone takes over an hour. `make` lists all targets.

## Requirements

| What | Needed for |
|---|---|
| Linux build machine, Bash, GNU make, Python 3 with numpy | everything |
| Vitis and Vivado 2024.2 | everything: AIE compiler and simulator, HLS, link, boot image, Arm compilers |
| TE0950 platform `base_pfm_ve2302` (`make platform`) | everything except `csim` |
| TE0950 with an SD card that boots Linux from AMD's Versal common image 2024.1 (PetaLinux, with the AI Engine driver) | board test |

The platform is described in [platform/README.md](platform/README.md). The Linux image is not
included: the common image is a download from AMD. [GFADES_TRAINING/versal_test](https://github.com/eejlny/GFADES_TRAINING/tree/main/versal_test)
describes how the SD card was first made.

## Test without a board

| Command | What it tests | Pass |
|---|---|---|
| `make csim SIZE=<n>` | `dma_hls` sends A, sends B and writes C correctly to memory | `TEST PASSED` |
| `make aiesim SIZE=<n>` | the AIE graph: every element of C against a numpy reference | `TEST PASSED` |

Both return a non-zero exit code on failure. Expected `aiesim` times:

| Size | First C (µs) | Last C (µs) |
|---|---|---|
| 256  | 24.1 | 56.9 |
| 512  | 46.6 | 207.5 |
| 1024 | 156.0 | 1840.3 |

## Test on the TE0950 board

1. **Build** the boot image and the test program:
   ```bash
   make all SIZE=256
   ```
   This creates `cmt_256_300/linux_boot/BOOT.BIN` and `cmt_256_300/app_linux/build/dart_linux.elf`.
   If the link misses timing at 300 MHz, a post-route optimization runs automatically.

2. **Boot** the board with the new image. On the boot partition of the PetaLinux SD card, back up
   the existing `BOOT.BIN`, copy the new one in its place, and boot. `BOOT.BIN` holds the PL
   design, the AIE configuration and a device tree that reserves 32 MB at 0x7a000000 for the
   matrices. The root file system is expected in the second partition (`/dev/mmcblk0p2`).

3. **Copy and run** the test over ssh:
   ```bash
   make deploy SIZE=256 BOARD=root@<board ip>
   make run    SIZE=256 BOARD=root@<board ip> RUNS=10
   ```
   Without a network, copy `dart_linux.elf`, `aie_work/` and `scripts/run_board.sh` into one folder
   on the board and run `sh run_board.sh 10` there as root.

Each run checks all of C against a Cortex-A72 NEON reference. The script stops at the first
failure; otherwise it prints the median, minimum and maximum and writes `results.csv`:

```
run 1: PASSED  DART <ms> ms  A72 <ms> ms
...
ALL TESTS PASSED
DART  median <ms> ms  min <ms>  max <ms>  (10 runs)
```

Expected times, from the start of `dma_hls` until C is in DDR:

| Size | DART (ms) | A72 NEON, 1 core (ms) |
|---|---|---|
| 256  | 0.065 | 4.80 |
| 512  | 0.392 | 39.5 |
| 1024 | 2.708 | 362 |

These are medians of 10 runs, with all the steps built with Vitis 2024.2. The logs are in `board_runs/`.
The A72 times vary by a few percent between runs.

`BOOT.BIN` and the test program must have the same `SIZE`: to test another size, repeat all steps.

## How the time is measured

`cmt_<n>_300/app_linux/main.cpp` does the following in every run:

1. Writes A and B, row-major, to their DDR buffers and clears the C buffer. The buffers are in the
   reserved 32 MB region, mapped uncached through `/dev/mem`.
2. Computes the reference C on one Cortex-A72 core with NEON code, three times. The best time is
   the A72 result. It includes packing B into 16-column panels, which avoids cache misses.
3. Resets the AIE partition (`XAie_PartitionInitialize`), loads and configures the graph
   (`mm_graph.init()`) and starts it (`mm_graph.run(1)`). The AIE cores then wait for data.
4. **Starts the timer** (`CLOCK_MONOTONIC_RAW`) and writes `ap_start` to `dma_hls`.
5. Reads the `dma_hls` control register in a loop, without sleeping, and **stops the timer** when
   `ap_done` is set. All of C is in DDR at that point, so there is no separate wait for the graph.
6. Compares every element of C with the reference.

The DART time therefore includes reading A and B from DDR, reordering B in the PL, the AIE
computation and writing C to DDR. It does not include steps 1 to 3. Because step 3 configures the
AIE array from scratch, the program can be run repeatedly without rebooting.

## If something fails

| Problem | What to do |
|---|---|
| `settings64.sh not found`, `platform not found` | run `make platform`, fix the paths in `settings.sh`, check with `make check-env` |
| A build step fails | the error names the log file to read |
| `register map changed` | HLS moved the `dma_hls` registers: update the offsets in `app*/main.cpp` |
| `missing boot component` | `v++ --package` failed: see `cmt_<n>_300/package/package.log` |
| No output from the board | open a serial terminal on its USB/UART port at 115200 baud and look at the boot messages |
| `/dev/aie0 not found` on the board | the board did not boot with this `BOOT.BIN`, or its kernel has no AI Engine driver |
| `dma_hls is busy` | reboot the board |

`make clean SIZE=<n>` removes all build outputs of one size.

## Layout

| Path | Contents |
|---|---|
| `Makefile`, `scripts/` | build and test flow |
| `platform/` | TE0950 platform (`base_pfm_ve2302.zip`) and its description |
| `settings.sh.example` | template for the tool and platform paths |
| `cmt_<n>_300/aie` | AIE graph and `matmult_block` kernel; `scripts/generate_stimulus_tiling.py` writes `data/` (A, B, reference C) |
| `cmt_<n>_300/pl` | `dma_hls` HLS source, testbench and config |
| `cmt_<n>_300/link/link.cfg` | v++ link config (300 MHz, stream connections) |
| `cmt_<n>_300/app_linux` | PetaLinux test program |
| `cmt_<n>_300/app` | bare-metal test program and the A72 NEON GEMM |
| `cmt_<n>_300/linux_boot` | ATF, U-Boot, device tree and `boot_linux.bif` |
| `cmt_<n>_300/aiesim_result.txt` | reference `aiesim` result |
| `board_runs` | results and logs of the board tests |

`make baremetal SIZE=<n>` builds an SD card image that runs the same test without Linux. It also
needs `BSP` in `settings.sh`.

## Paper

J. Nunez-Yanez and A. Khalili, "DART: GEMM Streaming Accelerator Design on Versal AIE-ML Edge
Devices with DMA-Descriptor-Retiled Tensors," accepted at the 35th Euromicro International
Conference on Parallel, Distributed, and Network-Based Processing
([PDP 2027](https://www.pdp2027.org)), Barcelona, Spain, March 2027.

The link to the published paper will be added here when it is available. If you use DART, please
cite:

```bibtex
@inproceedings{dart2027,
  author    = {Nunez-Yanez, Jose and Khalili, Abdolvahab},
  title     = {{DART}: {GEMM} Streaming Accelerator Design on {Versal} {AIE-ML} Edge Devices with
               {DMA}-Descriptor-Retiled Tensors},
  booktitle = {35th Euromicro International Conference on Parallel, Distributed, and
               Network-Based Processing (PDP)},
  year      = {2027},
  note      = {Accepted}
}
```

## License

Copyright (c) 2026 Jose Nunez-Yanez. Licensed under the [Apache License 2.0](LICENSE), except for the
files listed in [THIRD_PARTY.md](THIRD_PARTY.md).
