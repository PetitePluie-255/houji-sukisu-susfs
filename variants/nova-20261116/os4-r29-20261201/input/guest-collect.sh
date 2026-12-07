#!/bin/bash
set -euo pipefail
share=/media/psf/houji-nova-20261116/os4-r29-20261201
base=/home/parallels/houji-os4-r29-20261201
WORK="$base/project"
OUT="$base/out"
exec > >(tee -a "$share/results/build.log") 2>&1
test -s "$OUT/arch/arm64/boot/Image"
test -s "$OUT/Module.symvers"
count=$(find "$base/stock-modules" -type f -name '._*.ko' | wc -l)
printf 'Ignoring %s Mac archive metadata entries in the guest copy.\n' "$count"
find "$base/stock-modules" -type f -name '._*' -delete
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
