#!/bin/bash
set -euo pipefail
base=/home/parallels/houji-os4-latest-20261201
src="$base/src/common"
mkdir -p "$base/src"
test -d "$src/.git" || git init "$src"
if ! git -C "$src" cat-file -e '6e799b788f4944c27fbaa6648be3150adf12983f^{commit}' 2>/dev/null; then
  git -C "$src" -c http.version=HTTP/1.1 fetch --depth=1 --no-tags https://android.googlesource.com/kernel/common refs/tags/android14-6.1-2026-09_r10
fi
git -C "$src" -c advice.detachedHead=false checkout --detach 6e799b788f4944c27fbaa6648be3150adf12983f
make -s -C "$src" kernelversion
