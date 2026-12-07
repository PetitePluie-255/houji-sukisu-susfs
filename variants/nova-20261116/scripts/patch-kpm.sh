#!/bin/bash
# Inject SukiSU's KernelPatch/KPImg runtime into a compiled arm64 Image.
# CONFIG_KPM=y only builds the SukiSU bridge; without this step its entry
# points remain stubs and `ksud kpm version` returns no usable loader.
set -euo pipefail

if [ "$#" -ne 2 ]; then
  echo "usage: $0 INPUT_IMAGE OUTPUT_IMAGE" >&2
  exit 2
fi

INPUT=$1
OUTPUT=$2
WORK=${WORK:-$(cd "$(dirname "$0")/.." && pwd)}
. "$WORK/configs/dependencies.env"

KPM_REPO=${KPM_REPO:-https://github.com/SukiSU-Ultra/SukiSU_KernelPatch_patch.git}
KPM_DIR=${KPM_DIR:-$WORK/SukiSU_KernelPatch_patch}
KPM_CACHE=${KPM_CACHE:-$WORK/.cache/kpm-$KPM_TAG}
KPIMG_URL=${KPIMG_URL:-https://github.com/SukiSU-Ultra/SukiSU_KernelPatch_patch/releases/download/$KPM_TAG/kpimg}

if [ ! -f "$INPUT" ]; then
  echo "!! input Image not found: $INPUT" >&2
  exit 1
fi
if [ "$INPUT" = "$OUTPUT" ]; then
  echo "!! input and output must be different paths" >&2
  exit 1
fi

if [ ! -d "$KPM_DIR/.git" ]; then
  git init "$KPM_DIR"
  git -C "$KPM_DIR" remote add origin "$KPM_REPO"
fi
if ! git -C "$KPM_DIR" cat-file -e "$KPM_COMMIT^{commit}" 2>/dev/null; then
  git -C "$KPM_DIR" fetch --depth 1 origin "$KPM_COMMIT"
fi
if [ -n "$(git -C "$KPM_DIR" status --porcelain --untracked-files=no)" ]; then
  echo "!! KernelPatch 跟踪文件有改动，拒绝覆盖；请指定新的 KPM_DIR" >&2
  exit 1
fi
git -C "$KPM_DIR" checkout --detach "$KPM_COMMIT"

mkdir -p "$KPM_CACHE"
KPIMG=$KPM_CACHE/kpimg
if [ ! -f "$KPIMG" ]; then
  if command -v curl >/dev/null; then
    curl -fL "$KPIMG_URL" -o "$KPIMG"
  elif command -v wget >/dev/null; then
    wget -O "$KPIMG" "$KPIMG_URL"
  else
    echo "!! curl or wget is required to download kpimg" >&2
    exit 1
  fi
fi

actual_kpimg_sha=$(sha256sum "$KPIMG" | awk '{print $1}')
if [ "$actual_kpimg_sha" != "$KPIMG_SHA256" ]; then
  echo "!! kpimg SHA-256 mismatch" >&2
  echo "   expected: $KPIMG_SHA256" >&2
  echo "   actual:   $actual_kpimg_sha" >&2
  exit 1
fi

# Build kptools natively. This works on both x86_64 and ARM64 Ubuntu and avoids
# accidentally executing the release page's x86_64-only patch_linux on ARM64.
# Do not run the upstream clean target in a fresh tree (its rm commands fail
# when objects do not exist). Restore preset.h only when the tree needs it.
if [ ! -f "$KPM_DIR/tools/preset.h" ]; then
  cp "$KPM_DIR/kernel/include/preset.h" "$KPM_DIR/tools/preset.h"
fi
make -C "$KPM_DIR/tools" -j"${JOBS:-$(nproc)}"
KPTOOLS=$KPM_DIR/tools/kptools

mkdir -p "$(dirname "$OUTPUT")"
"$KPTOOLS" -p -s 123 -i "$INPUT" -k "$KPIMG" -o "$OUTPUT"

info=$("$KPTOOLS" -l -i "$OUTPUT")
printf '%s\n' "$info"
printf '%s\n' "$info" | grep -q '^patched=true$'
printf '%s\n' "$info" | grep -qx "version=$KPM_VERSION_HEX"

echo "== KPM-patched Image =="
sha256sum "$OUTPUT"
