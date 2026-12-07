#!/bin/bash
set -euo pipefail
BASE=/home/parallels/houji-nova-20261116
WORK=$BASE/project
STOCK=/home/parallels/houji-6.1.176-r4-20261022/stock307
DEST=/media/psf/houji-nova-20261116/build/candidate
mkdir -p "$DEST"
test -s "$BASE/out/arch/arm64/boot/Image"
python3 "$WORK/scripts/compare-module-abi.py" "$BASE/out/Module.symvers" \
    "$STOCK/system_dlkm" "$STOCK/vendor_dlkm" "$STOCK/vendor_boot" > "$DEST/abi-stock307.json"
python3 - "$DEST/abi-stock307.json" <<'PY'
import json, sys
r = json.load(open(sys.argv[1]))
assert r['module_count'] > 0, 'No stock modules found'
assert r['mismatched_symbol_count'] == 0, r
assert r['unresolved_symbol_count'] == 0, r
print('ABI passed:', r['module_count'], 'modules,', r['matched_reference_count'], 'references')
PY
"$WORK/source/KernelPatch/tools/kptools" -l -i "$BASE/out/arch/arm64/boot/Image" > "$DEST/kpm-info.txt"
grep -qx patched=true "$DEST/kpm-info.txt"
cp "$BASE/out/arch/arm64/boot/Image" "$DEST/Image"
cp "$BASE/out/Module.symvers" "$DEST/Module.symvers"
cp "$BASE/out/.config" "$DEST/kernel.config"
cp "$WORK/source/KernelPatch/kernel/kpimg" "$DEST/kpimg"
cp "$WORK/configs/dependencies.env" "$DEST/dependencies.env"
cp "$BASE/logs/build.log" "$DEST/build.log"
python3 "$WORK/scripts/make-stale-boot.py" --stock "$STOCK/boot.img" \
    --kernel "$DEST/Image" --output "$DEST/houji-307-6.1.176-nova3-susfs2.4-kpm0.14-UNTESTED-boot.img"
cd "$DEST"
sha256sum Image Module.symvers kernel.config kpimg dependencies.env *.img > SHA256SUMS
echo 'Build/ABI candidate only. No device boot validation and no flashing performed.'
