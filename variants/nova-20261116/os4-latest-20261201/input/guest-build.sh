#!/bin/bash
set -euo pipefail
share=/media/psf/houji-nova-20261116/os4-latest-20261201
base=/home/parallels/houji-os4-latest-20261201
stock="$base/stock-modules"
export WORK="$base/project" ACK="$base/src/common" CFG="$base/project/stock-kernel.config" OUT="$base/out" JOBS=6
mkdir -p "$WORK" "$base/src"
exec > >(tee -a "$share/results/build.log") 2>&1
date -Is
df -h "$base"
clang --version | sed -n '1p'
ls -l /home/parallels/tc
rsync -a --exclude=os4-modules.tar "$share/input/" "$WORK/"
mkdir -p "$WORK/source"
for repo in SukiSU-Nova susfs4ksu KernelPatch; do
 if [ ! -e "$WORK/source/$repo" ]; then
  cp -a "$share/sources/$repo" "$WORK/source/"
 fi
done
source "$WORK/configs/dependencies.env"
test "$(git -C "$ACK" rev-parse HEAD)" = "$ACK_COMMIT"
test -f "$stock/.extracted"
chmod +x "$WORK/scripts/patch-kpm-nova.sh"
cd "$base"
if [ "${COLLECT_ONLY:-0}" != 1 ]; then
 bash "$WORK/scripts/build-kernel.sh"
fi
python3 "$WORK/scripts/compare-module-abi.py" "$OUT/Module.symvers" \
 "$stock/vendor_boot" "$stock/vendor_dlkm" "$stock/system_dlkm" > "$share/results/abi-os4.0.2.json"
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
