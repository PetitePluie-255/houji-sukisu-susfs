#!/bin/bash
# Build loader and tools together from a pinned ABI v2 source snapshot.
set -euo pipefail
test "$#" = 2 || { echo 'usage: patch-kpm-nova.sh INPUT OUTPUT' >&2; exit 2; }
INPUT=$1
OUTPUT=$2
test "$INPUT" != "$OUTPUT"
WORK=${WORK:-$(cd "$(dirname "$0")/.." && pwd)}
. "$WORK/configs/dependencies.env"
KPM_DIR=$WORK/source/KernelPatch
test "$(git -C "$KPM_DIR" rev-parse HEAD)" = "$KPM_COMMIT"
test -z "$(git -C "$KPM_DIR" status --porcelain --untracked-files=no)"
DRIVER_BRIDGE=$WORK/source/SukiSU-Nova/kernel/extension/kpm/bridge.h
LOADER_BRIDGE=$KPM_DIR/kernel/patch/sukisu/supercall.h
for key in SUKISU_KPM_ABI_VERSION SUKISU_KPM_SUPERCALL_MAGIC SUKISU_KPM_SUPERCALL_MAGIC2 SUKISU_KPM_SUPERCALL_MAGIC3; do
    test "$(awk -v k="$key" '$2==k {print $3}' "$DRIVER_BRIDGE")" = "$(awk -v k="$key" '$2==k {print $3}' "$LOADER_BRIDGE")" || {
        echo "Bridge mismatch: $key" >&2; exit 1;
    }
done
# Avoid upstream build.sh: it hardcodes private NDK paths and cleans trees.
# Ubuntu GCC enables stack protection by default; this freestanding loader
# has no libc guard/failure runtime. Force rebuilding with explicit flags.
make -B -C "$KPM_DIR/kernel" TARGET_COMPILE=aarch64-linux-gnu- \
    CC='aarch64-linux-gnu-gcc -fno-stack-protector -fno-pie' -j"${JOBS:-4}"
if [ ! -f "$KPM_DIR/tools/preset.h" ]; then
    cp "$KPM_DIR/kernel/include/preset.h" "$KPM_DIR/tools/preset.h"
fi
make -C "$KPM_DIR/tools" -j"${JOBS:-4}"
mkdir -p "$(dirname "$OUTPUT")"
"$KPM_DIR/tools/kptools" -p -s 123 -i "$INPUT" -k "$KPM_DIR/kernel/kpimg" -o "$OUTPUT"
info=$("$KPM_DIR/tools/kptools" -l -i "$OUTPUT")
printf '%s\n' "$info"
printf '%s\n' "$info" | grep -qx 'patched=true'
printf '%s\n' "$info" | grep -qx "version=$KPM_VERSION_HEX"
sha256sum "$KPM_DIR/kernel/kpimg" "$OUTPUT"
