#!/bin/bash
set -euo pipefail
ARCHIVE=/media/psf/houji-nova-20261116/retired-138
SOURCE=/home/parallels/houji-sukisu/src/common
OUTPUT=/home/parallels/out-protect-off
mkdir -p "$ARCHIVE"
test "$(sed -n 's/^SUBLEVEL = //p' "$SOURCE/Makefile")" = 138
# Archive before removal; preserve full source including local edits and git.
test ! -e "$ARCHIVE/source-6.1.138.tar.gz"
tar -czf "$ARCHIVE/source-6.1.138.tar.gz.partial" -C /home/parallels/houji-sukisu/src common
gzip -t "$ARCHIVE/source-6.1.138.tar.gz.partial"
mv "$ARCHIVE/source-6.1.138.tar.gz.partial" "$ARCHIVE/source-6.1.138.tar.gz"
cp "$OUTPUT/arch/arm64/boot/Image" "$ARCHIVE/Image-6.1.138"
cp "$OUTPUT/.config" "$ARCHIVE/kernel.config"
cp "$OUTPUT/Module.symvers" "$ARCHIVE/Module.symvers"
sha256sum "$ARCHIVE/source-6.1.138.tar.gz" "$ARCHIVE/Image-6.1.138" > "$ARCHIVE/SHA256SUMS"
# Explicit, verified legacy targets only. Never touch 6.1.176 or Nova trees.
rm -rf -- /home/parallels/houji-sukisu/src/common /home/parallels/out-protect-off
df -h /home/parallels
