# 从零构建

以下命令在 **ARM64 Linux** 上验证通过（Ubuntu 24.04 ARM64 虚拟机，
系统 clang 18.1.3）。宿主架构不影响结论，但注意 Google 的 prebuilt clang
是 x86_64 的，在 ARM64 上无法直接执行。

## 2026-10-22 环境更新记录

- 已升级 Ubuntu 构建相关 Git、curl/libcurl、binutils、xz/liblzma 软件包，
  未执行全系统升级。Clang/LLVM/LLD 保持软件源中的 18.1.3。
- 已安装 `python3-pyelftools=0.30-1`；`zlib1g-dev` 已存在，支持新版 kptools 静态链接。
- 新环境：`/home/parallels/houji-6.1.176-r4-20261022`。旧环境
  `/home/parallels/houji-6.1.176` 及旧产物保留，源码工作区未覆盖。
- 新 ACK checkout 使用旧仓库的共享对象库以节约空间；不要删除旧仓库对象库，
  除非先在新仓库执行 `git repack -a` 并验证对象完整性、解除 alternates 依赖。
- 新 SUSFS 补丁以 `-F0` 应用成功；驱动、preinit runner、exec、namespace、
  SELinux 编译检查通过。KPM 原生 ARM64 工具在旧 Image 的独立测试副本上
  验证成功：KPImg 哈希匹配、`patched=true`、`version=0xd09`。
- `kpm-tool-test-only.Image` 仅用于工具检查，不是新组合发布产物。
- 后续完整构建完成：Image SHA-256 为
  `e9247e056f077322bda3c033e0c43d31c1b972c25bd5f538b91fc6198d957e03`。
  307 OTA 原厂配置与旧基准的 6002 个配置项完全一致；从三处镜像提取的
  774 个模块、38,393 个符号引用全量检查通过，零 CRC 不匹配、零 unresolved。
- 新镜像已通过 `fastboot boot` 在 B 槽临时启动：`sys.boot_completed=1`，
  493 个模块已加载，root 为 `u:r:ksu:s0`，Wi-Fi 已连接，显示、相机、音频、
  媒体服务运行。灭屏唤醒后的日志中真实 DRM atomic/IOCTL 错误为 0，
  CWB 成功回调 401 次；未观察到内核 panic/Oops、模块 ABI 错误或用户空间致命崩溃。
- KPM 通过新扩展接口探针返回 `3337`（0.13.9），模块数为 0，未触发 stub；
  SUSFS 初始化、v2.3.0 版本查询成功。未测试任意第三方 KPM 模块加载或全部隐藏策略。
- **配套问题已解决**：旧管理器 40994 / UAPI 5、旧 ksud UAPI 2 使用的
  KPM ioctl 已移除，导致 ENOTTY。改用官方 main CI run `39801126675`
  产物：管理器 41047 / UAPI 6、ksud `4.2.1-55-g64a896c6 / UAPI 6`。
  下载 ZIP 的 SHA-256 与 GitHub artifact digest 一致，APK 签名与旧管理器
  一致；使用 `adb install -r` 覆盖保留数据，管理器自动更新了 ksud。
  普通 `ksud kpm version/num/list` 和 `ksud susfs status/version` 均已成功，
  并经过再次重启验证。该产物是官方 CI，不是新的正式 release；精确记录见
  `configs/manager.json`。没有为解决配套问题而降低驱动 UAPI 或替换内核。
- 按用户后续授权，仅将同一测试镜像 flash 到活动 `boot_b`，没有切换槽位。
  固化后及管理器更新后两次重启均成功；boot_b SHA-256 为
  `074de2f0486c06d0701e9d741690c8a08ac3e4b09c98e1d85b5cecc9f842673f`，
  与测试镜像一致。init_boot_b 保持原厂哈希，未改 vbmeta。
- 原 boot_b、旧管理器 APK 和旧 ksud 已备份在 `build/20261022-r4/`。
  原有 14 个模块的 ID 列表未变，管理器可见原 19 个超级用户授权。
  新 ksud 恢复加载了已有 SUSFS uname 配置，`uname` 因而显示原厂 6.1.138；
  dmesg 的真实启动 banner 仍是新 6.1.176，不能据伪装后的 uname 判断刷写失败。
  本机产物及日志保存在 `build/20261022-r4/`，尚未进行长期稳定性验证。

虚拟机内继续构建（不会自动刷机）：

```sh
cd /home/parallels/houji-6.1.176-r4-20261022
WORK="$PWD/project" ACK="$PWD/src/common" CFG="$PWD/stock-kernel.config" \
    OUT="$PWD/out" bash project/scripts/build-kernel.sh
```

这里的 stock 配置沿用旧环境，已确认与 307 stock 配置完全一致。未来更换 OTA
仍须重新提取配置、boot 和完整模块，不可沿用此次 ABI 结论。

---

## 0. 取得内核基线信息

从设备的 OTA 包里拿 `boot.img` 与 `vendor_boot.img`，然后：

```sh
# 内核版本字符串 / KMI / 编译器
strings boot-kernel | grep -m1 'Linux version'

# 启动头（本机为 v4，页大小 4096，boot 内 ramdisk 为空）
python3 - <<'PY'
import struct
head = open("boot.img","rb").read(4096)
print("magic      ", head[:8])
print("kernel_size", struct.unpack_from("<I", head, 8)[0])
print("ramdisk_sz ", struct.unpack_from("<I", head, 12)[0])
print("header_ver ", struct.unpack_from("<I", head, 40)[0])
PY

# 内嵌的完整内核配置（IKCONFIG）
python3 scripts/extract-ikconfig.py boot-kernel > stock-kernel.config
```

本项目的原厂镜像得到：

```
6.1.138-android14-11-g0c3d559bcd85-ab14529422
```

即原厂 ACK 提交 `0c3d559bcd85c64dae9c9c9687abbe5347fff3ad`，
KMI generation 11。它用于还原原厂行为和排错，不再作为发布构建的源码基线。

---

## 1. 源码

当前依赖以 `configs/dependencies.env` 为准（2026-10-22 更新）。旧实机验证
结果保留用于对照，不代表新组合已通过验证。请新建工作树，不在旧集成树覆盖更新。
构建脚本也固定 SukiSU 版本元数据为 `41044 / v4.2.1-ce75122b@builtin`，
避免上游 Makefile 在线计算版本造成漂移，或误把外层 ACK 提交当成驱动提交。

```sh
git clone --filter=blob:none https://android.googlesource.com/kernel/common.git
git -C common checkout android14-6.1-2026-09_r4
git -C common rev-parse HEAD
# 6937a39e99f78a07944d5ced7ca2cebbcac5e696

make -s -C common kernelversion
# 6.1.176
```

**用纯 ACK 即可**，不需要合并厂商树。

这里选正式月度标签而不是滚动的 `android14-6.1` 分支，确保源码基线可复现。
原厂仍是同一条 Android 14 / 6.1 KMI generation 11；小版本从 138 前移到
176 本身不是限制。

---

## 2. SukiSU 驱动（用 `builtin` 分支）

```sh
git init SukiSU-Ultra
git -C SukiSU-Ultra remote add origin https://github.com/SukiSU-Ultra/SukiSU-Ultra.git
git -C SukiSU-Ultra fetch --depth 1 origin ce75122bec7423e0f1fa06e3e9a174085c5231ab
git -C SukiSU-Ultra checkout --detach FETCH_HEAD

# 此处要求干净 ACK 工作树，无现有 drivers/kernelsu
cp -R SukiSU-Ultra/kernel common/drivers/kernelsu

grep -q 'drivers/kernelsu/Kconfig' common/drivers/Kconfig || \
  printf '\nsource "drivers/kernelsu/Kconfig"\n' >> common/drivers/Kconfig

grep -q 'kernelsu' common/drivers/Makefile || \
  printf 'obj-$(CONFIG_KSU) += kernelsu/\n' >> common/drivers/Makefile
```

> `builtin` 分支的 `kernel/Kconfig` 里已经带有 19 个 `KSU_SUSFS` 选项，
> 以及 `KPM`。这是它和 `main` 的关键区别。

---

## 3. 内核侧 SUSFS 补丁

```sh
git init susfs4ksu
git -C susfs4ksu remote add origin https://github.com/ShirkNeko/susfs4ksu.git
git -C susfs4ksu fetch --depth 1 origin b57ed1998b82c4e3a2a81cdbf11172a560979c40
git -C susfs4ksu checkout --detach FETCH_HEAD

cp susfs4ksu/kernel_patches/fs/*            common/fs/
cp susfs4ksu/kernel_patches/include/linux/* common/include/linux/

( cd common && patch --batch -p1 -F0 < \
    ../susfs4ksu/kernel_patches/50_add_susfs_in_gki-android14-6.1.patch )
```

新 SUSFS 补丁已重新基于 ACK 6.1.176，包含 namespace 的 trace hook 上下文，
不再应用历史 `patches/0003-susfs-6.1.176-namespace.patch`。任何 reject 都必须停止。

**不要**再打 `kernel_patches/KernelSU/10_enable_susfs_for_ksu.patch`。

### 3.1 使用驱动自带的 post-execveat / preinit

新版 `builtin` 已提供 `ksu_handle_post_execveat_sucompat`，并增加 preinit runner。
新 SUSFS 的 exec 补丁也调用 preinit 钩子，两者必须配套。不再追加旧空实现，
也不要应用历史 `patches/0002-sukisu-susfs-post-execveat-stub.sh`。

### 3.2 回退 DRM valid-clones 检查

ACK 6.1.141 引入了提交
`ffb55ddf26850a8af666d9c04086ad9b34b6a8a4`（`drm: Add valid clones check`）。
它要求同一 CRTC 上的所有 encoder 都通过 `possible_clones` 掩码互相声明兼容。

Xiaomi/Qualcomm 的闭源 `msm_drm.ko` 在并发回写路径把实体屏 `DSI-1` 与
`Virtual-2` 绑定到同一 CRTC，但没有按这个新规则设置掩码。未经处理的
6.1.176 会在 `drm_atomic_check_only()` 返回 `-EINVAL`，SurfaceFlinger 随即
反复 flush/null commit，表现为持续闪屏。

应用兼容补丁以恢复 stock 6.1.138 的行为：

```sh
( cd common && patch -p1 < \
    ../patches/0004-drm-revert-valid-clones-check.patch )
```

该回退仅删除一个静态检查函数及其调用，不改变导出符号或 KMI。AngelBeats
6.1.158 二进制同样不含该检查，可作为独立对照。

### 3.3 历史实机验证结果（10 月 5 日旧依赖组合）

修复版 6.1.176 先通过 `fastboot boot` 临时启动验证，随后固化到活动槽
`boot_a` 并通过重启验证。不要用包含查询字符串的
`adbd: in ShellService` 行统计错误；`adbd` 会把命令中的
`AtomicCommit failed` 等字样原样写进 logcat，造成一条假阳性。排除这些命令
回显后，开关屏测试期间真实的 SDM atomic/IOCTL 失败均为 0；同时 CWB 路径
连续出现以下成功结果：

```text
HWCSession::PostBuffer: CWB config passed
CompManager::NotifyCwbDone: ... status = 0
HWCSession::NotifyCWBStatus: ... status 0
```

验证时实际运行版本为 `6.1.176-android14-11-houji-sukisu`，Android 完成启动，
493 个 stock/vendor 模块已加载，Wi-Fi 与显示正常，SurfaceFlinger、相机、音频
和媒体服务均为 `running`。SukiSU root 上下文为 `u:r:ksu:s0`；KPM ioctl 已注册，
SUSFS 的路径隐藏、挂载隐藏和存储监听均有成功日志。

---

## 4. 配置

以 stock 内嵌配置为基准，只改这几项：

```
# CONFIG_MODULE_SIG_PROTECT is not set
CONFIG_KSU=y
CONFIG_KPM=y
CONFIG_KSU_SUSFS=y
CONFIG_KSU_SUSFS_SUS_MAP=y
CONFIG_KSU_SUSFS_SUS_MOUNT=y
CONFIG_KSU_SUSFS_AUTO_ADD_SUS_KSU_DEFAULT_MOUNT=y
CONFIG_KSU_SUSFS_AUTO_ADD_SUS_BIND_MOUNT=y
CONFIG_KSU_SUSFS_SUS_KSTAT=y
CONFIG_KSU_SUSFS_TRY_UMOUNT=y
CONFIG_KSU_SUSFS_AUTO_ADD_TRY_UMOUNT_FOR_BIND_MOUNT=y
CONFIG_KSU_SUSFS_SPOOF_UNAME=y
CONFIG_KSU_SUSFS_ENABLE_LOG=y
CONFIG_KSU_SUSFS_HIDE_KSU_SUSFS_SYMBOLS=y
CONFIG_KSU_SUSFS_SPOOF_CMDLINE_OR_BOOTCONFIG=y
CONFIG_KSU_SUSFS_OPEN_REDIRECT=y
```

`CONFIG_MODULE_SIG_PROTECT` 是**成败关键**，原因见 `01-root-cause.md`。

原厂配置还启用了 `CONFIG_TRIM_UNUSED_KSYMS=y`，直接调用 `make` 前需要把
原厂构建使用的导出符号白名单放到源码根目录：

```sh
cp /path/to/stock/abi_symbollist.raw common/abi_symbollist.raw
```

本项目已验证的白名单包含 8466 个符号。不要用关闭
`CONFIG_TRIM_UNUSED_KSYMS` 的方式绕过，否则会改变 GKI 导出面，也会降低后续
ABI 对比的参考价值。使用脚本时也可以传入
`KMI_SYMBOL_LIST=/path/to/abi_symbollist.raw`。

---

## 5. 编译

```sh
cp stock-kernel.config out/.config
make O=out ARCH=arm64 LLVM=1 LOCALVERSION= olddefconfig

# 确认改动生效
grep -E '^CONFIG_(KSU|KPM|KSU_SUSFS)=' out/.config
grep -E '^# CONFIG_MODULE_SIG_PROTECT' out/.config

make O=out ARCH=arm64 LLVM=1 LOCALVERSION= -j"$(nproc)" Image
strings out/arch/arm64/boot/Image | grep -m1 'Linux version'
```

### 三个容易被忽略的前置条件

**a) 装上 `curl`。** SukiSU 的 `kernel/Makefile` 通过 GitHub API 计算版本号，
没有 `curl` 且没有 git 历史时会退化成 `13000`：

```sh
apt-get install -y curl
# 构建日志里必须出现真实版本，而不是退化版本 13000
```

**b) KPM 必须进行 Image 后处理。** `CONFIG_KPM=y` 只编译桥接层；未注入
KernelPatch/KPImg 时，`sukisu_kpm_version`、load、unload 等入口仍是 stub。

```sh
scripts/patch-kpm.sh \
    out/arch/arm64/boot/Image \
    out/arch/arm64/boot/Image.kpm
mv out/arch/arm64/boot/Image.kpm out/arch/arm64/boot/Image
```

脚本固定 SukiSU KernelPatch `0.13.9`（提交
`72bf62025e9c72e07b64c77db0801891f1088429`），本机构建 `kptools`（依赖 zlib1g-dev），校验下载的
`kpimg` SHA-256，并强制确认 `patched=true` 和 `version=0xd09`。
`scripts/build-kernel.sh` 已默认调用该脚本。

新组合真机验证预期为 `KP KernelPatch Version: d09`、KPM Loader `3337`，且
`dmesg | grep "Stub function called"` 没有输出。

**c) `LOCALVERSION` 与 vermagic。** 6.1.176 不需要、也不应伪装成
6.1.138。使用确定性的发布后缀：

```
CONFIG_LOCALVERSION="-android14-11-houji-sukisu"
# CONFIG_LOCALVERSION_AUTO is not set
```

原厂模块带 `CONFIG_MODVERSIONS` 生成的 `__versions` 表。Linux 在这种情况下
比较 vermagic 时会忽略第一个 release 字段，所以 `6.1.138-...` 的模块可以由
`6.1.176-...` 内核加载；后面的 `SMP`、`preempt`、`mod_unload`、
`modversions`、架构等构建特性仍须一致，逐符号 CRC 也必须匹配。

这不是关闭 ABI 检查。相反，下面的全量 CRC 校验是 forward-port 的发布门槛。

`CONFIG_MODULE_SCMVERSION` 会因关闭 `LOCALVERSION_AUTO` 连带关闭；它只影响
模块展示的 `scmversion` 字段，与启动和 KMI 无关。

---

## 6. 编译后校验（强烈建议）

把新内核的导出符号 CRC 与 `vendor_boot` / `vendor_dlkm` / `system_dlkm`
里所有模块逐一比对：

```sh
python3 scripts/compare-module-abi.py out/Module.symvers \
    vendor_dlkm/lib/modules \
    system_dlkm/lib/modules/<kernel-release> \
    vendor_boot/lib/modules
```

旧 OS3.0.306 / 10 月 5 日构建的历史结果如下。新 OS3.0.307 须重新提取
完整模块并验证零 CRC 不匹配和零 unresolved；模块数不能硬编码沿用：

```json
{
  "module_count": 714,
  "matched_reference_count": 34802,
  "mismatched_symbol_count": 0,
  "unresolved_symbol_count": 0,
  "module_layout_crcs": { "0xea759d7f": 714 },
  "new_module_layout_crc": "0xea759d7f"
}
```

必须把 `vendor_boot` 的早期模块也纳入。只检查 `vendor_dlkm` / `system_dlkm`
会把模块间引用误报成内核未导出符号。

这一步只能证明 **ABI 层面**兼容，不能证明运行期行为正确——
`rfkill` 那次就是 ABI 全过但运行期被策略拒绝的典型例子。

配置层面的比对用 `scripts/cfgdiff.py`（语义比对，忽略缺失符号造成的噪声）：

```sh
python3 scripts/cfgdiff.py stock-kernel.config out/.config
```

---

## 7. 打包

见 `04-flash.md`。一句话：**保留原厂 footer，只换内核负载**。
