# Third-party files

DART is licensed under the Apache License 2.0 (see [LICENSE](LICENSE)). The files below come from
other projects and keep their own licences. The Apache licence of DART does not apply to them.

| Files | Origin | Licence |
|---|---|---|
| `cmt_<n>_300/app/lscript.ld` | AMD linker script | MIT, see the file header |
| `cmt_<n>_300/linux_boot/u-boot.elf` | U-Boot 2024.01, AMD/Xilinx version | GPL-2.0, some files GPL-2.0+ |
| `cmt_<n>_300/linux_boot/bl31.elf` | Arm Trusted Firmware-A 2.10, AMD/Xilinx version, commit `4f82b6134` | BSD-3-Clause, see below |
| `cmt_<n>_300/linux_boot/system*.dts`, `system.dtb` | device tree of the TE0950 PetaLinux system, with a reserved memory region added for DART | from AMD/Xilinx device-tree sources, which are GPL-2.0 |
| `platform/base_pfm_ve2302.zip` | TE0950 platform, made with AMD Vivado and Vitis | AMD tool output, IP configuration and firmware under AMD's terms; the device-tree files in it are GPL-2.0 (see their headers) |

`u-boot.elf` and `bl31.elf` are unmodified binaries from the PetaLinux system of the board. Their
sources are published by AMD:

- U-Boot: <https://github.com/Xilinx/u-boot-xlnx>
- Arm Trusted Firmware-A: <https://github.com/Xilinx/arm-trusted-firmware>

## Arm Trusted Firmware-A

Copyright (c) Arm Limited and Contributors. All rights reserved.

Redistribution and use in source and binary forms, with or without modification, are permitted
provided that the following conditions are met:

- Redistributions of source code must retain the above copyright notice, this list of conditions
  and the following disclaimer.
- Redistributions in binary form must reproduce the above copyright notice, this list of
  conditions and the following disclaimer in the documentation and/or other materials provided
  with the distribution.
- Neither the name of Arm nor the names of its contributors may be used to endorse or promote
  products derived from this software without specific prior written permission.

THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS" AND ANY EXPRESS OR
IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE IMPLIED WARRANTIES OF MERCHANTABILITY AND
FITNESS FOR A PARTICULAR PURPOSE ARE DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT HOLDER OR
CONTRIBUTORS BE LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL
DAMAGES (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES; LOSS OF USE,
DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER
IN CONTRACT, STRICT LIABILITY, OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT
OF THE USE OF THIS SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
