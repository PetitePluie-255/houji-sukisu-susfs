#!/bin/bash
# Build a SukiSU + KPM + SUSFS kernel for Xiaomi 14 (houji) from a pure ACK tree.
#
# Layout assumed (adjust AOSP/ACK/SRC to match your checkout):
#
#   ACK/                     git clone of kernel/common at the selected ACK tag
#   stock-kernel.config      config extracted from the stock boot image
#   out/                     build output
#
# Usage:  ./build-kernel.sh
set -euo pipefail

ACK=${ACK:-/path/to/common}
if [ -f "$ACK/Makefile" ]; then
  SRC=${SRC:-$ACK}
else
  SRC=${SRC:-$ACK/common}
fi
CFG=${CFG:-$PWD/stock-kernel.config}
OUT=${OUT:-$PWD/out}
JOBS=${JOBS:-$(nproc)}
WORK=${WORK:-$(cd "$(dirname "$0")/.." && pwd)}
. "$WORK/configs/dependencies.env"
KMI_SYMBOL_LIST=${KMI_SYMBOL_LIST:-$WORK/configs/abi_symbollist.raw}

# Stable, reproducible forward-port base. The annotated tag peels to this commit.

SUSFS_REPO=${SUSFS_REPO:-https://gitlab.com/simonpunk/susfs4ksu.git}
SUSFS_PATCH=50_add_susfs_in_gki-android14-6.1.patch

KSU_REPO=${KSU_REPO:-https://github.com/SukiSU-Nova/SukiSU-Nova.git}
KSU_DIR=$WORK/source/SukiSU-Nova
SUSFS_DIR=$WORK/source/susfs4ksu
DRM_CLONES_PATCH=$WORK/patches/0004-drm-revert-valid-clones-check.patch

# --- 0. 前置检查 -------------------------------------------------------------
if [ ! -f "$SRC/Makefile" ] || [ ! -d "$SRC/kernel" ]; then
  echo "!! 找不到 ACK 内核树：$SRC" >&2
  exit 1
fi

# Never silently reuse the old embedded driver/SUSFS when pins change.
SOURCE_LOCK=$SRC/.houji-sukisu-source-lock
expected_lock=$(printf '%s\n' "$ACK_COMMIT" "$KSU_COMMIT" "$SUSFS_COMMIT")
if [ -d "$SRC/drivers/kernelsu" ] || [ -f "$SRC/fs/susfs.c" ]; then
  if [ ! -f "$SOURCE_LOCK" ] || [ "$(<"$SOURCE_LOCK")" != "$expected_lock" ]; then
    echo "!! 旧集成树或依赖锁不匹配；请使用独立、干净的 ACK checkout，保留旧树" >&2
    exit 1
  fi
elif [ -n "$(git -C "$SRC" status --porcelain --untracked-files=no)" ]; then
  echo "!! 新集成要求干净的 ACK 跟踪文件，拒绝覆盖现有改动" >&2
  exit 1
fi

actual_commit=$(git -C "$SRC" rev-parse HEAD)
if [ "$actual_commit" != "$ACK_COMMIT" ]; then
  echo "!! ACK 基线不匹配" >&2
  echo "   期望 $ACK_TAG ($ACK_COMMIT)" >&2
  echo "   实际 $actual_commit" >&2
  exit 1
fi

actual_version=$(make -s -C "$SRC" kernelversion)
if [ "$actual_version" != "$EXPECTED_VERSION" ]; then
  echo "!! 内核版本不匹配：期望 $EXPECTED_VERSION，实际 $actual_version" >&2
  exit 1
fi

# ACK 6.1.141 introduced a generic encoder possible_clones validation that is
# incompatible with Xiaomi/Qualcomm's closed msm_drm CWB path.  The vendor
# driver attaches DSI and Virtual writeback encoders to the same CRTC without
# declaring the clone mask expected by the new helper, so atomic check returns
# -EINVAL and the panel continuously flickers.  Stock 6.1.138 and the working
# AngelBeats 6.1.158 binary both retain the pre-check behavior.
if grep -q 'drm_atomic_check_valid_clones' "$SRC/drivers/gpu/drm/drm_atomic_helper.c"; then
  if [ ! -f "$DRM_CLONES_PATCH" ]; then
    echo "!! 缺少 DRM/CWB 兼容补丁：$DRM_CLONES_PATCH" >&2
    exit 1
  fi
  echo "== revert DRM valid-clones check for vendor CWB compatibility =="
  ( cd "$SRC" && patch --no-backup-if-mismatch -p1 < "$DRM_CLONES_PATCH" )
fi
if grep -q 'drm_atomic_check_valid_clones' "$SRC/drivers/gpu/drm/drm_atomic_helper.c"; then
  echo "!! DRM valid-clones 检查仍然存在，停止构建" >&2
  exit 1
fi

if grep -q '^CONFIG_TRIM_UNUSED_KSYMS=y$' "$CFG" && \
   [ ! -f "$SRC/abi_symbollist.raw" ]; then
  if [ -z "$KMI_SYMBOL_LIST" ] || [ ! -f "$KMI_SYMBOL_LIST" ]; then
    echo "!! 原厂配置启用了 TRIM_UNUSED_KSYMS，但缺少 abi_symbollist.raw" >&2
    echo "   请通过 KMI_SYMBOL_LIST 指向原厂已验证的导出符号白名单" >&2
    exit 1
  fi
  cp "$KMI_SYMBOL_LIST" "$SRC/abi_symbollist.raw"
fi

# SukiSU 的版本号由 GitHub API 计算；没有 curl 会退化成 13000
if ! command -v curl >/dev/null; then
  echo "!! 缺少 curl：SukiSU 版本号会退化成 13000（apt-get install -y curl）" >&2
fi

# --- 1. 驱动：换成 SukiSU builtin 分支 ---------------------------------------
if [ ! -d "$SRC/drivers/kernelsu" ] || [ ! -f "$SRC/drivers/kernelsu/Kconfig" ]; then
  echo "== clone SukiSU ($KSU_BRANCH) =="
  if [ ! -e "$KSU_DIR" ]; then
    git init "$KSU_DIR"
    git -C "$KSU_DIR" remote add origin "$KSU_REPO"
    git -C "$KSU_DIR" fetch --depth 1 origin "$KSU_COMMIT"
    git -C "$KSU_DIR" checkout --detach FETCH_HEAD
  fi
  test "$(git -C "$KSU_DIR" rev-parse HEAD)" = "$KSU_COMMIT"
  test -z "$(git -C "$KSU_DIR" status --porcelain)"
  cp -R "$KSU_DIR/kernel" "$SRC/drivers/kernelsu"
fi

grep -q 'drivers/kernelsu/Kconfig' "$SRC/drivers/Kconfig" || \
  printf '\nsource "drivers/kernelsu/Kconfig"\n' >> "$SRC/drivers/Kconfig"
grep -q 'kernelsu' "$SRC/drivers/Makefile" || \
  printf 'obj-$(CONFIG_KSU) += kernelsu/\n' >> "$SRC/drivers/Makefile"

echo "== KSU_SUSFS options in driver Kconfig: $(grep -c KSU_SUSFS "$SRC/drivers/kernelsu/Kconfig")"

# --- 2. 内核侧 SUSFS 补丁（只打一次） ----------------------------------------
if [ ! -f "$SRC/fs/susfs.c" ]; then
  echo "== clone susfs4ksu ($SUSFS_BRANCH) =="
  if [ ! -e "$SUSFS_DIR" ]; then
    git init "$SUSFS_DIR"
    git -C "$SUSFS_DIR" remote add origin "$SUSFS_REPO"
    git -C "$SUSFS_DIR" fetch --depth 1 origin "$SUSFS_COMMIT"
    git -C "$SUSFS_DIR" checkout --detach FETCH_HEAD
  fi
  test "$(git -C "$SUSFS_DIR" rev-parse HEAD)" = "$SUSFS_COMMIT"
  test -z "$(git -C "$SUSFS_DIR" status --porcelain)"

  cp "$SUSFS_DIR"/kernel_patches/fs/*            "$SRC/fs/"
  cp "$SUSFS_DIR"/kernel_patches/include/linux/* "$SRC/include/linux/"
  # Updated upstream patch targets 6.1.176 already; no legacy namespace repair.
  ( cd "$SRC" && patch --batch --no-backup-if-mismatch -p1 -F0 < "$SUSFS_DIR/kernel_patches/$SUSFS_PATCH" )
fi

# --- 3. 新 builtin 必须提供真实的 post-execveat / preinit 实现 -------------
SUCOMPAT=$SRC/drivers/kernelsu/feature/sucompat.c
grep -q '^int ksu_handle_post_execveat_sucompat' "$SUCOMPAT"
test -f "$SRC/drivers/kernelsu/preinit/preinit.c"
printf '%s\n' "$expected_lock" > "$SOURCE_LOCK"

# --- 4. 配置 -----------------------------------------------------------------
mkdir -p "$OUT"
cp "$CFG" "$OUT/.config"

python3 - "$OUT/.config" <<'PY'
import sys
p = sys.argv[1]
keys = {
    "CONFIG_KSU", "CONFIG_KPM", "CONFIG_MODULE_SIG_PROTECT",
    "CONFIG_LOCALVERSION", "CONFIG_LOCALVERSION_AUTO",
}
lines = []
for line in open(p).read().splitlines():
    if any(line.startswith(key + "=") or
           line == f"# {key} is not set" for key in keys):
        continue
    if line.startswith("CONFIG_KSU_") or line.startswith("# CONFIG_KSU_"):
        continue
    lines.append(line)
lines += [
    "# CONFIG_MODULE_SIG_PROTECT is not set",   # 成败关键
    'CONFIG_LOCALVERSION="-android14-11-houji-nova"',
    "# CONFIG_LOCALVERSION_AUTO is not set",
    "CONFIG_KSU=y",
    "CONFIG_KPM=y",
    "CONFIG_KSU_SUSFS=y",
    "CONFIG_KSU_SUSFS_SUS_PATH=y",
    "CONFIG_KSU_SUSFS_PRIORITY_UID_FILTER=y",
    "CONFIG_KSU_SUSFS_SUS_MAP=y",
    "CONFIG_KSU_SUSFS_SUS_MOUNT=y",
    "CONFIG_KSU_SUSFS_AUTO_ADD_SUS_KSU_DEFAULT_MOUNT=y",
    "CONFIG_KSU_SUSFS_AUTO_ADD_SUS_BIND_MOUNT=y",
    "CONFIG_KSU_SUSFS_SUS_KSTAT=y",
    "CONFIG_KSU_SUSFS_TRY_UMOUNT=y",
    "CONFIG_KSU_SUSFS_AUTO_ADD_TRY_UMOUNT_FOR_BIND_MOUNT=y",
    "CONFIG_KSU_SUSFS_SPOOF_UNAME=y",
    "CONFIG_KSU_SUSFS_ENABLE_LOG=y",
    "CONFIG_KSU_SUSFS_HIDE_KSU_SUSFS_SYMBOLS=y",
    "CONFIG_KSU_SUSFS_SPOOF_CMDLINE_OR_BOOTCONFIG=y",
    "CONFIG_KSU_SUSFS_OPEN_REDIRECT=y",
]
open(p, "w").write("\n".join(lines) + "\n")
PY

# --- 5. 编译 ----------------------------------------------------------------
cd "$SRC"
make_args=(O="$OUT" ARCH=arm64 LLVM=1 LOCALVERSION=
  "KSU_VERSION=$KSU_VERSION_CODE"
  "KSU_VERSION_FULL=v$KSU_VERSION_NAME-${KSU_COMMIT:0:8}@$KSU_BRANCH"
  "KSU_GITHUB_VER=$KSU_VERSION_NAME" "GITHUB_COMMITS=$KSU_MAIN_COMMIT_COUNT")
make "${make_args[@]}" olddefconfig

echo "== resolved config =="
grep -E '^CONFIG_(KSU|KPM|KSU_SUSFS)=' "$OUT/.config" | head
grep -E '^# CONFIG_MODULE_SIG_PROTECT' "$OUT/.config" || true
grep -E '^CONFIG_MODVERSIONS=y$' "$OUT/.config" >/dev/null || {
  echo "!! CONFIG_MODVERSIONS 未启用，不能安全复用原厂模块" >&2
  exit 1
}

if [ "${PREPARE_ONLY:-0}" = 1 ]; then
  echo "== source integration and olddefconfig verified; build not requested =="
  exit 0
fi

make "${make_args[@]}" -j"$JOBS" Image

# CONFIG_KPM only compiles SukiSU's bridge and stub entry points. Inject the
# real KernelPatch/KPImg runtime after compilation, then make the patched Image
# the only release candidate.
"$WORK/scripts/patch-kpm-nova.sh" \
  "$OUT/arch/arm64/boot/Image" \
  "$OUT/arch/arm64/boot/Image.kpm"
mv "$OUT/arch/arm64/boot/Image.kpm" "$OUT/arch/arm64/boot/Image"

echo "== result =="
strings "$OUT/arch/arm64/boot/Image" | grep -m1 'Linux version'
ls -l "$OUT/arch/arm64/boot/Image"
