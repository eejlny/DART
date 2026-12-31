# TE0950 platform

`base_pfm_ve2302.zip` is the Vitis platform for the Trenz TE0950 (VE2302) that all DART designs
are built on. It was made by Jose Nunez-Yanez with Vivado and Vitis 2024.2.

```bash
make platform      # unpacks it here; the build scripts then find it without any setting
```

To use a copy from somewhere else, set `PLATFORM` in `settings.sh`.

| Property | Value |
|---|---|
| Device | xcve2302-sfva784-1LP-e-S |
| PL clocks | 100, 150, 200, 250 and 300 MHz (300 MHz is clock id 19) |
| DDR | DDR4-3200, 64 bits, one memory controller |
| Software | AI Engine runtime only, no Linux or bare-metal domain |

Linux comes from the PetaLinux SD card and the boot files in `cmt_<n>_300/linux_boot`.
`make baremetal` needs a separate standalone BSP.

The DART designs are built with the same version, 2024.2. Vitis 2025.2 also works, but warns that a
platform made with 2024.2 is not supported.

## Use another platform

DART depends on these properties, so another TE0950 platform may need changes:

| Property | Where DART uses it |
|---|---|
| Free AXI-Lite address 0xA4000000, where `dma_hls` is placed | `DMA_HLS_PHYS` in `app_linux/main.cpp` and `app_linux/dart_status.c` |
| 300 MHz clock | `link/link.cfg` |
| Top-level design named `vu_sys` | `scripts/link.sh`, if timing fails |
