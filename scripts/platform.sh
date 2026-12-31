#!/bin/bash
# TE0950 platform as a release file: it is too large for the git repository.
# usage: platform.sh get     download it, check it and unpack it into platform/
#        platform.sh pack    make the release files from the platform in PLATFORM
set -euo pipefail
. "$(dirname "$0")/common.sh"
NAME=base_pfm_ve2302
: "${PLATFORM_URL:=https://github.com/eejlny/DART/releases/download/platform-v1/$NAME.zip}"
cd "$ROOT/platform"
case "${1:-}" in
get)
  if [ -f "$NAME/$NAME.xpfm" ]; then log "already there: $PWD/$NAME"; exit; fi
  [ -f "$NAME.zip.sha256" ] || die "platform/$NAME.zip.sha256 is missing: the platform is not published yet"
  if ! [ -f "$NAME.zip" ] || ! sha256sum -c --status "$NAME.zip.sha256"; then
    log "downloading $PLATFORM_URL"
    curl -fL --retry 3 -o "$NAME.zip" "$PLATFORM_URL" || die "download failed"
  fi
  sha256sum -c "$NAME.zip.sha256" || die "wrong checksum: delete platform/$NAME.zip and try again"
  unzip -q "$NAME.zip"
  [ -f "$NAME/$NAME.xpfm" ] || die "$NAME.xpfm not found in the zip file"
  log "platform ready: $PWD/$NAME/$NAME.xpfm"
  ;;
pack)
  need_platform
  [ "$(basename "$PLATFORM")" = "$NAME.xpfm" ] || die "PLATFORM must be $NAME.xpfm, the platform DART was built with (got $PLATFORM)"
  src=$(cd "$(dirname "$PLATFORM")" && pwd)
  [ "$(basename "$src")" = "$NAME" ] || die "expected the exported platform, .../export/$NAME/$NAME.xpfm"
  out=$PWD/$NAME.zip
  rm -f "$out"
  ( cd "$src/.." && zip -qr "$out" "$NAME" )
  sha256sum "$NAME.zip" > "$NAME.zip.sha256"
  log "upload $out to the release platform-v1, and commit platform/$NAME.zip.sha256"
  ;;
*) die "usage: platform.sh get|pack" ;;
esac
