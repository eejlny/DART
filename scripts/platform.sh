#!/bin/bash
# Copyright (c) 2026 Jose Nunez-Yanez
# SPDX-License-Identifier: Apache-2.0
# Unpacks the TE0950 platform stored in platform/. usage: platform.sh
set -euo pipefail
. "$(dirname "$0")/common.sh"
NAME=base_pfm_ve2302
cd "$ROOT/platform"
if [ -f "$NAME/$NAME.xpfm" ]; then log "already unpacked: $PWD/$NAME"; exit; fi
unzip -q "$NAME.zip"
[ -f "$NAME/$NAME.xpfm" ] || die "$NAME.xpfm not found in the zip file"
log "platform ready: $PWD/$NAME/$NAME.xpfm"
