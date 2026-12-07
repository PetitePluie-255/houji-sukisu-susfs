#!/bin/bash
set -euo pipefail
DEST=/media/psf/houji-nova-20261116/retired-xiaomi
DESKTOP=/home/parallels/Desktop/Xiaomi_Kernel_OpenSource
COPY=/home/parallels/houji-modern/shennong-u-oss-src
mkdir -p "$DEST"
test "$(git -C "$DESKTOP" rev-parse HEAD)" = 317e609aa4fb956c3aff565b62215e5a8041ca0c
test "$(sed -n 's/^SUBLEVEL = //p' "$COPY/Makefile")" = 25
git -C "$DESKTOP" remote -v > "$DEST/remotes.txt"
git -C "$DESKTOP" show -s --format=fuller HEAD > "$DEST/commit.txt"
git -C "$DESKTOP" status --porcelain=v1 > "$DEST/status.txt"
git -C "$DESKTOP" diff --binary HEAD > "$DEST/local-changes.patch"
# Preserve all working files, including untracked files, but omit regenerable
# public git history. Archive each explicit target before deleting either.
test ! -e "$DEST/desktop-source.tar.gz"
test ! -e "$DEST/shennong-experiment-source.tar.gz"
tar --exclude=.git -czf "$DEST/desktop-source.tar.gz.partial" -C /home/parallels/Desktop Xiaomi_Kernel_OpenSource
gzip -t "$DEST/desktop-source.tar.gz.partial"
mv "$DEST/desktop-source.tar.gz.partial" "$DEST/desktop-source.tar.gz"
tar --exclude=.git -czf "$DEST/shennong-experiment-source.tar.gz.partial" -C /home/parallels/houji-modern shennong-u-oss-src
gzip -t "$DEST/shennong-experiment-source.tar.gz.partial"
mv "$DEST/shennong-experiment-source.tar.gz.partial" "$DEST/shennong-experiment-source.tar.gz"
sha256sum "$DEST/desktop-source.tar.gz" "$DEST/shennong-experiment-source.tar.gz" > "$DEST/SHA256SUMS"
rm -rf -- /home/parallels/Desktop/Xiaomi_Kernel_OpenSource /home/parallels/houji-modern/shennong-u-oss-src
df -h /home/parallels
