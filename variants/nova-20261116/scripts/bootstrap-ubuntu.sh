#!/bin/bash
set -euo pipefail
BASE=/home/parallels/houji-nova-20261116
SHARE=/media/psf/houji-nova-20261116
OLD=/home/parallels/houji-6.1.176-r4-20261022
test -d "$SHARE/source/SukiSU-Nova/.git"
mkdir -p "$BASE/project" "$BASE/src" "$BASE/logs"
if [ ! -e "$BASE/src/common" ]; then
    git clone --no-hardlinks --dissociate --no-checkout "$OLD/src/common" "$BASE/src/common"
    git -C "$BASE/src/common" checkout --detach 6937a39e99f78a07944d5ced7ca2cebbcac5e696
fi
test ! -e "$BASE/src/common/.git/objects/info/alternates"
rsync -a --exclude=source --exclude=build --exclude=out --exclude=.git --exclude='retired-*' "$SHARE/" "$BASE/project/"
mkdir -p "$BASE/project/source"
for repo in SukiSU-Nova susfs4ksu KernelPatch; do
    if [ ! -e "$BASE/project/source/$repo" ]; then
        cp -a "$SHARE/source/$repo" "$BASE/project/source/$repo"
    fi
done
test -f "$OLD/stock-kernel.config"
if [ ! -e "$BASE/stock-kernel.config" ]; then
    cp "$OLD/stock-kernel.config" "$BASE/stock-kernel.config"
fi
chmod +x "$BASE/project/scripts/patch-kpm-nova.sh"
cd "$BASE"
export WORK="$BASE/project" ACK="$BASE/src/common" CFG="$BASE/stock-kernel.config" OUT="$BASE/out" JOBS=4
date -Is
df -h "$BASE"
clang --version | head -1
bash "$WORK/scripts/build-kernel.sh" 2>&1 | tee "$BASE/logs/build.log"
