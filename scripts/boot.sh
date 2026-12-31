#!/bin/bash
# Copyright (c) 2026 Jose Nunez-Yanez
# SPDX-License-Identifier: Apache-2.0
# v++ package + boot files (Vitis 2025.2).
# usage: boot.sh <size> linux       BOOT.BIN for a PetaLinux SD card
#        boot.sh <size> baremetal   complete bare-metal SD card image
set -euo pipefail
. "$(dirname "$0")/common.sh"
D=$(design_dir "$1"); need_platform
mkdir -p "$D/package"; cd "$D/package"; rm -rf package package.build
# v++ --package can return an error after writing everything that is needed, so its exit
# code is only reported: the callers check the files it must produce.
pack() {
  run_with "$VITIS_HW" "$PWD/package.log" v++ -p -t hw --platform "$PLATFORM" --save-temps \
    --temp_dir package.build --package.out_dir package --package.boot_mode=sd "$@" \
    ../link/dart.xsa ../aie/build/libadf.a -o dart.xclbin || log "v++ --package returned an error, checking its output"
}
if [ "$2" = baremetal ]; then
  log "packaging the bare-metal SD image, N=$1"
  pack --package.ps_elf "$D/app/build/dart_app_component.elf,a72-0"
  [ -f package/sd_card.img ] || die "no sd_card.img produced, see $PWD/package.log"
  log "SD image: $PWD/package/sd_card.img"
  exit
fi
log "packaging for Linux, N=$1"
pack --package.defer_aie_run --package.no_image
sed "s#@DIR@#$D#" "$D/linux_boot/boot_linux.bif" > boot_linux.bif
grep -oE 'file=[^ }]+' boot_linux.bif | cut -d= -f2 | while read -r f; do
  [ -f "$f" ] || die "missing boot component: $f (see $PWD/package.log)"
done
run_with "$VITIS_HW" "$PWD/bootgen.log" bootgen -arch versal -image boot_linux.bif -w on -o "$D/linux_boot/BOOT.BIN"
log "boot image: $D/linux_boot/BOOT.BIN"
