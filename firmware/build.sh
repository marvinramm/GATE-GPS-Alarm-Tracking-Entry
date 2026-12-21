#!/usr/bin/env bash
# Builds the GATE firmware with arduino-cli and writes the release images to firmware/build/.
#   GATE_vX.Y.Z.bin       application only, for updates over Wi-Fi or BLE
#   GATE_vX.Y.Z_full.bin  bootloader + partition table + app, for an empty board at 0x0
set -euo pipefail
cd "$(dirname "$0")"
VERSION=$(grep -oP '#define FW_VERSION\s+"\K[^"]+' GATE/config.h)
FQBN="esp32:esp32:esp32:PSRAM=enabled,FlashSize=4M,PartitionScheme=custom"
OUT=build
# strip local paths from assert messages in the binary
DATA=$(arduino-cli config get directories.data 2>/dev/null || true)
MAP="-ffile-prefix-map=$PWD=/gate"
[ -n "$DATA" ] && MAP="$MAP -ffile-prefix-map=$DATA=/arduino"
arduino-cli compile --clean -b "$FQBN" \
  --build-property "compiler.c.extra_flags=$MAP" --build-property "compiler.cpp.extra_flags=$MAP" \
  --output-dir "$OUT/tmp" GATE
cp "$OUT/tmp/GATE.ino.bin" "$OUT/GATE_v$VERSION.bin"
cp "$OUT/tmp/GATE.ino.merged.bin" "$OUT/GATE_v${VERSION}_full.bin"
rm -rf "$OUT/tmp"
ls -l "$OUT"
