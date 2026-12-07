# Xiaomi 14 (houji) · SukiSU Nova + KPM + SUSFS 内核

## Nova 主线与版本入口（2026-12-07）

后续内核工作以 `codex/nova` 为主线；Ultra 的独立维护分支为 `codex/ultra`。
Nova 构建入口和依赖锁位于 `variants/nova-20261116/`；根目录原有 `scripts/` 与
`configs/` 继续保留为 Ultra 历史基线，不用于替代 Nova 的版本配方。

- [Nova 构建版本索引：OS3、OS4 r29、OS4 r10](variants/nova-20261116/BUILD-INDEX.md)
- [Nova 独立版本合并说明](variants/nova-20261116/MERGE-20261207.txt)
- [OS4 r10 固化验证](variants/nova-20261116/os4-latest-20261201/persistent-20261201/validation.md)
- [原 Nova 迁移与实测记录](variants/nova-20261116/MIGRATION.md)

Nova 的源码、依赖锁、构建脚本、OS3/OS4 实测与回退资料位于 `variants/nova-20261116/`，与根目录 Ultra 基线分别保留。共同文件采用写时复制共享存储，两个版本以后仍可独立修改。下文继续保留原 Ultra 基线说明，不代表当前 Nova 或设备状态。

## Ultra 历史基线说明
从 **stock OTA 提取内核基线**，自行编译并**持久刷入**一个可用的
`SukiSU Ultra + KPM + SUSFS` 内核的完整记录。

项目面向的是小米 14（`houji` / SM8650）在 HyperOS 3（Android 16 用户空间、
GKI `android14-11` 内核基线）上的定制内核构建。

2026-10-22 依赖更新：当前脚本采用 ACK `2026-09_r4`（仍为 6.1.176）、
SukiSU `builtin` 的 `ce75122bec74`、SUSFS `b57ed1998b82`、KPM `0.13.9`。
精确提交与 KPImg 哈希统一记录在 `configs/dependencies.env`。
下方实机结果和 `build/BUILD-INFO.md` 属于 10 月 5 日的旧组合。
10 月 22 日新组合已在 OS3.0.307 完成完整构建、774 个模块 ABI 校验、
`fastboot boot` 临时启动，以及固化到 `boot_b` 后的重启验证。
旧管理器/ksud 的 KPM ioctl 不兼容已通过同签名官方 CI 管理器 41047 / UAPI 6
及配套 ksud 更新解决，并再次重启验证；来源和校验值见 `configs/manager.json`。
详细结果见 `docs/03-build.md`，原始日志和镜像位于 `build/20261022-r4/`。

---

## 已验证旧组合速览（2026-10-05）

| 项目 | 结果 |
| --- | --- |
| 设备 | Xiaomi 14 `houji` / 23127PN0CC |
| ROM | `OS3.0.306.0.WNCCNXM`（Android 16 用户空间） |
| 原厂内核 | `6.1.138-android14-11-g0c3d559bcd85-ab14529422` |
| 发布构建基线 | `android14-6.1-2026-09_r2` / `6.1.176` |
| 发布 ACK 提交 | `410ffcadff3104db8fa742c852fc857abcb61d01` |
| KMI | Android 14 / 6.1，generation 11 |
| 功能 | SukiSU Ultra 40940（KPM + SUSFS v2.3.0） |
| 6.1.138 实机验证 | `sys.boot_completed=1`，模块 494，root 可用 |
| 6.1.176 当前状态 | DRM/CWB + KPM 修复版已固化到 `boot_a` 并通过重启验证；714 个 stock 模块 ABI 全量校验通过 |

四个真正的关键点，其它都是弯路：

1. **`CONFIG_MODULE_SIG_PROTECT` 必须关闭** —— 否则内核不信任厂商签名模块，
   34 个 GKI 模块被拒，WiFi/蓝牙链断裂，`vendor.cnd` 崩溃循环，永远开不了机。
2. **SUSFS 的驱动侧要用 SukiSU 的 `builtin` 分支** —— 官方 SUSFS 补丁里的
   `10_enable_susfs_for_ksu.patch` 是给另一套 KernelSU 布局写的，对不上。
3. **刷写要保留原厂 AVB footer** —— 重新生成一张无签名 footer 会被 ABL 拒绝，
   必须像 AnyKernel3 那样就地替换内核负载。
4. **回退 ACK 6.1.141 引入的 DRM valid-clones 检查** —— Xiaomi/Qualcomm 的闭源
   `msm_drm.ko` 在 CWB 路径把 `Virtual-2` 与 `DSI-1` 绑定到同一 CRTC，但没有按
   新规则声明兼容的 `possible_clones`。原生 6.1.176 因此持续返回 `-EINVAL` 并闪屏。
   `patches/0004-drm-revert-valid-clones-check.patch` 恢复 stock 6.1.138 的行为。

修复版先通过真机临时启动验证，随后固化到活动槽 `boot_a` 并重启成功：
`sys.boot_completed=1`，实际内核为
`6.1.176-android14-11-houji-sukisu`，493 个模块已加载，Wi-Fi、显示、相机、
音频和媒体服务正常；开关屏后没有真实的 `AtomicCommit failed` 或
`Commit IOCTL failed`，Qualcomm CWB 回调持续返回 `status = 0`。SukiSU
管理器签名验证成功，root、KPM ioctl 和 SUSFS 路径/挂载隐藏均已工作。

小版本不受原厂 `6.1.138` 锁定。10 月 5 日已验证的 forward-port 采用
`android14-6.1-2026-09_r2`（Linux `6.1.176`），当前脚本已前移到 r4。在 `CONFIG_MODVERSIONS=y`
且模块带 `__versions` 表时，vermagic 校验会忽略 release 字段，兼容性由符号
CRC 决定；因此无需把 6.1.176 伪装成 6.1.138，但必须执行全量 ABI 校验。

详细分析见 [`docs/01-root-cause.md`](docs/01-root-cause.md)，
踩坑清单见 [`docs/02-pitfalls.md`](docs/02-pitfalls.md)。

---

## 目录

```
.
├── README.md                 本文
├── docs/
│   ├── 01-root-cause.md      根因分析（三个关键点）
│   ├── 02-pitfalls.md        踩坑与错误结论清单
│   ├── 03-build.md           从零构建
│   └── 04-flash.md           刷写、固化与回退
├── scripts/
│   ├── build-kernel.sh       配置改动 + 编译
│   ├── patch-kpm.sh          向编译后的 Image 注入 KernelPatch/KPImg
│   ├── make-stale-boot.py    打包（保留原厂 footer）★
│   ├── repack-boot-v4.py     旧打包方式（会失败，仅作对照）
│   ├── compare-module-abi.py 与 stock 模块逐符号 CRC 校验
│   ├── cfgdiff.py            两份 .config 的语义差异
│   ├── flash-boot.sh         刷入内核
│   └── rollback.sh           回退到原厂
├── patches/
│   ├── 0001-disable-module-sig-protect.md
│   ├── 0002-sukisu-susfs-post-execveat-stub.sh
│   ├── 0003-susfs-6.1.176-namespace.patch
│   └── 0004-drm-revert-valid-clones-check.patch
└── configs/
    ├── abi_symbollist.raw         已验证的 8466 项 KMI 导出白名单
    └── kernel-config-changes.md   与原厂配置的差异
```

---

## 快速开始

### 0. 依赖

```sh
# 构建
apt-get install -y curl git make gcc clang-18 llvm-18 lld-18 \
    bc bison flex libssl-dev libelf-dev dwarves zlib1g-dev python3-pyelftools
# Android 工具
#   avbtool / magiskboot / fastboot / adb
# Python 辅助脚本
# Ubuntu 24.04 使用上面的 python3-pyelftools，不修改系统 Python 的 pip 环境
```

### 1. 准备

```sh
# 内核源码（纯 ACK）
git clone --filter=blob:none https://android.googlesource.com/kernel/common
git -C common checkout android14-6.1-2026-09_r4
git -C common rev-parse HEAD
# 6937a39e99f78a07944d5ced7ca2cebbcac5e696

# 工具链：官方 prebuilt clang（或系统 clang 亦可，见 docs/03-build.md）
# 关键：确保 curl 存在，否则 SukiSU 版本号会退化为 13000
```

当前可复现依赖版本：

```
SukiSU builtin: ce75122bec7423e0f1fa06e3e9a174085c5231ab
susfs4ksu:      b57ed1998b82c4e3a2a81cdbf11172a560979c40
```

### 2. 打补丁

```sh
# SukiSU 驱动用本次验证的 builtin 提交（原生带 SUSFS）
git init SukiSU-Ultra
git -C SukiSU-Ultra remote add origin https://github.com/SukiSU-Ultra/SukiSU-Ultra.git
git -C SukiSU-Ultra fetch --depth 1 origin ce75122bec7423e0f1fa06e3e9a174085c5231ab
git -C SukiSU-Ultra checkout --detach FETCH_HEAD
# 使用新的干净 ACK 工作树；不要覆盖旧的集成目录
cp -R SukiSU-Ultra/kernel common/drivers/kernelsu
# drivers/Kconfig 增加:  source "drivers/kernelsu/Kconfig"
# drivers/Makefile 增加: obj-$(CONFIG_KSU) += kernelsu/

# 内核侧 SUSFS 补丁（固定到本次验证提交）
git init susfs4ksu
git -C susfs4ksu remote add origin https://github.com/ShirkNeko/susfs4ksu.git
git -C susfs4ksu fetch --depth 1 origin b57ed1998b82c4e3a2a81cdbf11172a560979c40
git -C susfs4ksu checkout --detach FETCH_HEAD
cp susfs4ksu/kernel_patches/fs/*             common/fs/
cp susfs4ksu/kernel_patches/include/linux/*  common/include/linux/
(cd common && patch --batch -p1 -F0 < ../susfs4ksu/kernel_patches/50_add_susfs_in_gki-android14-6.1.patch)

# 新补丁已适配 6.1.176，且新驱动已有 post_execveat/preinit：不再应用 0002/0003

# 闭源 msm_drm 的 CWB 兼容：回退 ACK 6.1.141 新增的 valid-clones 检查
(cd common && patch -p1 < ../patches/0004-drm-revert-valid-clones-check.patch)
```

推荐在干净 ACK 工作树直接运行 `scripts/build-kernel.sh`，不要先手动集成再运行它。
脚本拒绝无依赖锁的旧集成树，补丁冲突立即停止；`PREPARE_ONLY=1` 可只准备源码和配置。

### 3. 配置

以 stock 内嵌配置为基准，只改这几项（完整差异见
`configs/kernel-config-changes.md`）：

```
# CONFIG_MODULE_SIG_PROTECT is not set     ← 必须
CONFIG_KSU=y
CONFIG_KPM=y
CONFIG_KSU_SUSFS=y
CONFIG_KSU_SUSFS_SUS_MOUNT=y
CONFIG_KSU_SUSFS_SUS_KSTAT=y
CONFIG_KSU_SUSFS_TRY_UMOUNT=y
CONFIG_KSU_SUSFS_SPOOF_UNAME=y
CONFIG_KSU_SUSFS_SPOOF_CMDLINE_OR_BOOTCONFIG=y
CONFIG_KSU_SUSFS_OPEN_REDIRECT=y
CONFIG_KSU_SUSFS_HIDE_KSU_SUSFS_SYMBOLS=y
```

### 4. 编译

```sh
make O=out ARCH=arm64 LLVM=1 LOCALVERSION= olddefconfig
make O=out ARCH=arm64 LLVM=1 LOCALVERSION= -j"$(nproc)" Image
```

`CONFIG_KPM=y` 只会编译 SukiSU 的 KPM 桥接层和占位入口，不能单独提供可用的
KPM Loader。编译后还必须注入 SukiSU KernelPatch/KPImg：

```sh
scripts/patch-kpm.sh \
    out/arch/arm64/boot/Image \
    out/arch/arm64/boot/Image.kpm
mv out/arch/arm64/boot/Image.kpm out/arch/arm64/boot/Image
```

`build-kernel.sh` 已自动执行这一步，并固定使用 KernelPatch `0.13.9`、提交
`72bf62025e9c72e07b64c77db0801891f1088429` 和经过 SHA-256 校验的 `kpimg`。
新版本的预期 loader 版本为 `0xd09`（3337），尚需新组合真机验证；
若 dmesg 出现 `Stub function called`，说明只开了配置但没有完成注入。

### 5. 打包（关键）

**不要**用 `avbtool add_hash_footer` 生成新 footer：

```sh
# ✗ 这样刷进去会被 ABL 拒绝并回落到 fastboot
avbtool add_hash_footer --image boot.img --partition_name boot --partition_size 0x6000000
```

**要**保留原厂镜像的 footer，只替换内核负载：

```sh
python3 scripts/make-stale-boot.py \
    --stock stock-boot.img \
    --kernel out/arch/arm64/boot/Image \
    --output houji-sukisu-susfs-boot.img
```

### 6. 刷入

```sh
fastboot flash boot_a houji-sukisu-susfs-boot.img
fastboot set_active a          # 重要：清除可能残留的 unbootable 标记
fastboot reboot
```

`vbmeta` / `vbmeta_system` **保持原厂，不要动**。

---

## 许可与致谢

- [SukiSU-Ultra](https://github.com/SukiSU-Ultra/SukiSU-Ultra)（GPL-2.0）
- [SukiSU KernelPatch patch](https://github.com/SukiSU-Ultra/SukiSU_KernelPatch_patch)（GPL-2.0）
- [susfs4ksu](https://gitlab.com/simonpunk/susfs4ksu) / [ShirkNeko fork](https://github.com/ShirkNeko/susfs4ksu)
- [AnyKernel3](https://github.com/osm0sis/AnyKernel3)（保留原厂 footer 的思路来源）
- Android Common Kernel、AOSP `avbtool`

本项目文档与脚本**不包含**任何厂商私有密钥或原厂镜像二进制，
只包含自己编写的脚本、配置差异与复现说明。
发布到 GitHub 前请自行选定许可证（SukiSU / susfs4ksu 均为 GPL-2.0，
若你的脚本衍生自它们，建议同样使用 GPL-2.0）。
