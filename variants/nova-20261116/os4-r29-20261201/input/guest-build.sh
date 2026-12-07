#!/bin/bash
set -euo pipefail
share=/media/psf/houji-nova-20261116/os4-r29-20261201
old=/home/parallels/houji-nova-20261116
base=/home/parallels/houji-os4-r29-20261201
export WORK="$base/project" ACK="$base/src/common" CFG="$base/project/stock-kernel.config" OUT="$base/out" JOBS=6
mkdir -p "$WORK" "$base/src" "$base/stock-modules"
exec > >(tee -a "$share/results/build.log") 2>&1
date -Is
df -h "$base"
clang --version | sed -n '1p'
ls -l /home/parallels/tc
rsync -a --exclude=os4-modules.tar "$share/input/" "$WORK/"
mkdir -p "$WORK/source"
for repo in SukiSU-Nova susfs4ksu KernelPatch; do
 if [ ! -e "$WORK/source/$repo" ]; then
  cp -a "$old/project/source/$repo" "$WORK/source/"
 fi
done
source "$WORK/configs/dependencies.env"
if [ ! -d "$ACK/.git" ]; then
 git init "$ACK"
 git -C "$ACK" remote add origin https://android.googlesource.com/kernel/common
fi
if ! git -C "$ACK" cat-file -e "$ACK_COMMIT^{commit}" 2>/dev/null; then
 oldack="$old/src/common"
 if git -C "$oldack" cat-file -e "$ACK_COMMIT^{commit}" 2>/dev/null; then
  git -C "$ACK" fetch --depth=1 "$oldack" "$ACK_COMMIT"
 else
  git -C "$ACK" -c http.version=HTTP/1.1 fetch --depth=1 --no-tags origin "refs/tags/$ACK_TAG" ||
   git -C "$ACK" -c http.version=HTTP/1.1 fetch --depth=1 --no-tags https://github.com/aosp-mirror/kernel_common "$ACK_COMMIT"
 fi
fi
if [ "$(git -C "$ACK" rev-parse HEAD 2>/dev/null || true)" != "$ACK_COMMIT" ]; then
 git -C "$ACK" checkout --detach "$ACK_COMMIT"
fi
if [ ! -f "$base/stock-modules/.extracted" ]; then
 tar -xf "$share/input/os4-modules.tar" -C "$base/stock-modules"
 touch "$base/stock-modules/.extracted"
fi
chmod +x "$WORK/scripts/patch-kpm-nova.sh"
cd "$base"
bash "$WORK/scripts/build-kernel.sh"
python3 "$WORK/scripts/compare-module-abi.py" "$OUT/Module.symvers" \
 "$base/stock-modules/vendor_boot" "$base/stock-modules/vendor_dlkm" "$base/stock-modules/system_dlkm" > "$share/results/abi-os4.0.2.json"
cat "$share/results/abi-os4.0.2.json"
python3 - "$share/results/abi-os4.0.2.json" <<'PY'
import json,sys
from pathlib import Path
r=json.loads(Path(sys.argv[1]).read_text())
assert r['module_count']==785
assert r['mismatched_symbol_count']==0
assert r['unresolved_symbol_count']==0
PY
"$WORK/source/KernelPatch/tools/kptools" -l -i "$OUT/arch/arm64/boot/Image" > "$share/results/kpm-info.txt"
grep -qx 'patched=true' "$share/results/kpm-info.txt"
cp "$OUT/arch/arm64/boot/Image" "$OUT/Module.symvers" "$WORK/configs/dependencies.env" "$WORK/configs/abi_symbollist.raw" "$share/results/"
cp "$OUT/.config" "$share/results/kernel.config"
cp "$OUT/include/config/kernel.release" "$share/results/kernel.release"
cd "$share/results"
sha256sum Image Module.symvers dependencies.env abi_symbollist.raw abi-os4.0.2.json kernel.config kernel.release kpm-info.txt > SHA256SUMS
echo 'Build and ABI validation complete.'
