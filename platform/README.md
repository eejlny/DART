# TE0950 platform

`base_pfm_ve2302` is the Vitis platform for the Trenz TE0950 (VE2302) that all DART designs are
built on. It was made with Vitis 2024.2. It is a large binary, so it is published as a release
file instead of being stored in git.

## Use it

```bash
make platform      # downloads it, checks it and unpacks it here
```

The build scripts then find it without any setting. To use a copy from somewhere else, set
`PLATFORM` in `settings.sh`.

Vitis 2025.2 warns that a platform made with 2024.2 is not supported. The DART builds use this
combination; the warning can be ignored.

## Use another platform

DART depends on these properties of the platform, so another TE0950 platform, such as
`platform_edge_hwemu` in GFADES_TRAINING (156 MHz clock only, an interrupt controller at 0xA4000000),
does not work without changes:

| Property | Where DART uses it |
|---|---|
| Free AXI-Lite address 0xA4000000, where `dma_hls` is placed | `DMA_HLS_PHYS` in `app_linux/main.cpp` and `app_linux/dart_status.c` |
| 300 MHz clock | `link/link.cfg` |
| Top-level design named `vu_sys` | `scripts/link.sh`, if timing fails |

## Publish it (maintainers)

1. On the machine that has the platform, set `PLATFORM` in `settings.sh` to
   `.../export/base_pfm_ve2302/base_pfm_ve2302.xpfm` and run `make pack-platform`.
2. On GitHub, create a release with the tag `platform-v1` and attach `platform/base_pfm_ve2302.zip`.
3. Commit `platform/base_pfm_ve2302.zip.sha256`.
