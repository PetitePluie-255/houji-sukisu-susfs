# 与原厂内核配置的差异

基准：从 OTA 的 `boot.img` 中提取的内嵌配置（IKCONFIG）。
对比对象：6.1.176 初次发布构建的 `out/.config`。本文件保留当时的配置差异；
6.1.176 后续临时启动、固化和重启验证记录见 `docs/03-build.md`，不代表 Nova 的配置。

比对方式（语义比对，忽略“符号在某棵树里不存在”造成的噪声）：

```sh
python3 scripts/cfgdiff.py stock-kernel.config out/.config
```

---

## 汇总

```
common symbols = 5999    differing = 8
only in stock  = 3
only in ours   = 23
```

主动兼容改动仍然只有一项：**关闭 `CONFIG_MODULE_SIG_PROTECT`**。
其余差异来自编译器、确定性的 release 字符串、SukiSU/SUSFS，以及 6.1.138
到 6.1.176 期间新增或删除的 Kconfig 项。

---

## 一、取值不同（8 项）

```
CONFIG_CC_VERSION_TEXT
    stock = "Android (10087095, +pgo, +bolt, +lto, -mlgo, based on r487747c) clang version 17.0.2 ..."
    ours  = "Ubuntu clang version 18.1.3 (1ubuntu1)"
CONFIG_CLANG_VERSION       stock = 170002   ours = 180103
CONFIG_AS_VERSION          stock = 170002   ours = 180103
CONFIG_LLD_VERSION         stock = 170002   ours = 180103
CONFIG_PAHOLE_VERSION      stock = 123      ours = 125

CONFIG_LOCALVERSION        stock = ""       ours = "-android14-11-houji-sukisu"
CONFIG_LOCALVERSION_AUTO   stock = y        ours = n

CONFIG_MODULE_SIG_PROTECT  stock = y        ours = n      ← ★ 成败关键
```

说明：

- 四个编译器版本项是必然差异，与启动无关（本项目验证过 clang 17/18/20，
  在 `MODULE_SIG_PROTECT` 修复后都能正常工作）。
- `LOCALVERSION` 使用确定性的发布后缀。模块带 `__versions` 时，vermagic
  校验会忽略 release 字段；真正的兼容门槛是构建特性与符号 CRC。

---

## 二、仅存在于原厂配置（3 项）

```
CONFIG_BT_HS=n
CONFIG_MEMFD_ASHMEM_SHIM=y
CONFIG_MODULE_SCMVERSION=y
```

其中 `CONFIG_MODULE_SCMVERSION` 依赖 `LOCALVERSION_AUTO`，被上面那条改动连带关掉。
它只影响模块的 `scmversion` 信息字段（`modinfo` / `/sys/modules/*/scmversion`），
**与启动和 ABI 无关**。

另外两项在 6.1.176 的 Kconfig 中已不存在。

---

## 三、仅存在于我们配置（23 项）

```
CONFIG_ARCH_WANTS_DYNAMIC_TASK_STRUCT=y
CONFIG_ARM64_ERRATUM_4118414=y
CONFIG_ARM_SDE_INTERFACE=n
CONFIG_CMDLINE_LOG_WRAP_IDEAL_LEN=974
CONFIG_GKI_DYNAMIC_TASK_STRUCT_SIZE=y
CONFIG_GKI_TASK_STRUCT_VENDOR_SIZE_MAX=512
CONFIG_KSU=y
CONFIG_KSU_DEBUG=n
CONFIG_KSU_FEATURE_ADBROOT=y
CONFIG_KPM=y
CONFIG_KSU_SUSFS=y
CONFIG_KSU_SUSFS_SUS_PATH=y
CONFIG_KSU_SUSFS_SUS_MAP=y
CONFIG_KSU_SUSFS_SUS_MOUNT=y
CONFIG_KSU_SUSFS_SUS_KSTAT=y
CONFIG_KSU_SUSFS_SPOOF_UNAME=y
CONFIG_KSU_SUSFS_ENABLE_LOG=y
CONFIG_KSU_SUSFS_HIDE_KSU_SUSFS_SYMBOLS=y
CONFIG_KSU_SUSFS_SPOOF_CMDLINE_OR_BOOTCONFIG=y
CONFIG_KSU_SUSFS_OPEN_REDIRECT=y
CONFIG_PAGE_BLOCK_ORDER=11
CONFIG_PAHOLE_HAS_LANG_EXCLUDE=y
CONFIG_QCOM_LMH=n
```

KernelSU/SUSFS 项由 `builtin` 分支驱动与内核侧 SUSFS 补丁引入；其余项来自
6.1.176 ACK 的 Kconfig 演进，并不是额外的设备定制。

注意：`CONFIG_KPM=y` 只启用 SukiSU 的 KPM 桥接层。发布 Image 还必须经过
`scripts/patch-kpm.sh` 注入 KernelPatch/KPImg；否则运行时入口仍是 stub。

> `CONFIG_KSU_SUSFS_AUTO_ADD_SUS_KSU_DEFAULT_MOUNT`、
> `CONFIG_KSU_SUSFS_AUTO_ADD_SUS_BIND_MOUNT`、
> `CONFIG_KSU_SUSFS_TRY_UMOUNT`、
> `CONFIG_KSU_SUSFS_AUTO_ADD_TRY_UMOUNT_FOR_BIND_MOUNT`
> 为默认开启项，未出现在 diff 中。

---

## 四、保持不变的关键项（供核对）

以下项曾一度被怀疑，实测与原厂一致，无需改动：

```
CONFIG_CFI_CLANG=y
CONFIG_SHADOW_CALL_STACK=y
CONFIG_LTO_NONE=y            # 原厂也没用 LTO
CONFIG_MODULE_SIG=y
# CONFIG_MODULE_SIG_FORCE is not set
CONFIG_DEBUG_INFO_BTF=y
CONFIG_TRIM_UNUSED_KSYMS=y
CONFIG_UNUSED_KSYMS_WHITELIST="abi_symbollist.raw"
CONFIG_ARM64_4K_PAGES=y
CONFIG_ARM64_VA_BITS=39
CONFIG_GUNYAH=y
CONFIG_GUNYAH_PLATFORM_HOOKS=y
# CONFIG_GUNYAH_QCOM_PLATFORM is not set
CONFIG_KPROBES=y
CONFIG_EXT4_FS=y
```
