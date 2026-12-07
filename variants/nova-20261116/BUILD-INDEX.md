# Nova 构建版本索引

该目录分别保存 11 月 OS3 Nova、12 月 OS4 r29 和 OS4 r10 的构建输入。根目录 Ultra 的构建脚本和依赖锁不用于覆盖这些版本。版本记录为历史验收结果，不能替代当前设备读回。

| 版本 | 构建入口与依赖锁 | 验证记录 |
| --- | --- | --- |
| OS3.0.307 / 6.1.176 r4 / Nova 3.0.0 | `scripts/build-kernel.sh`、`configs/dependencies.env`、`scripts/bootstrap-ubuntu.sh` | [MIGRATION.md](MIGRATION.md)：774 个模块 ABI 通过，后续临时启动及 B 槽固化重启通过 |
| OS4.0.2 / 6.1.157 r29 / 11 月 Nova 依赖 | `os4-r29-20261201/input/guest-build.sh` 及同目录 `scripts/`、`configs/dependencies.env` | [构建摘要](os4-r29-20261201/results/BUILD.md)、[临时启动](os4-r29-20261201/temporary-boot-20261201/validation.md)、[退役归档](os4-r29-20261201/ARCHIVE.md) |
| OS4.0.2 / 6.1.176 r10 / 12 月 Nova 依赖 | `os4-latest-20261201/input/guest-build.sh` 及同目录 `scripts/`、`configs/dependencies.env` | [构建摘要](os4-latest-20261201/results/BUILD.md)、[临时启动](os4-latest-20261201/temporary-boot-20261201/validation.md)、[A 槽固化重启](os4-latest-20261201/persistent-20261201/validation.md) |

两个 OS4 版本均保留 785 个原厂模块、39,084 条内核符号 CRC 引用的 ABI 报告，CRC 冲突及未解析引用均为零。r10 的独立 Mac 复核报告与原构建报告一致。两者使用 OS4 原厂导出白名单并保留 ACK 原生 DRM 检查；OS3 脚本中的 DRM 回退补丁不应套到此 OS4 配方。

## Git 与本地归档

Git 保存各版本构建脚本、精确依赖提交、配置、导出白名单、ABI JSON、镜像校验清单、验收摘要及迁移审计。不纳入内核完整 checkout、原厂 OTA/回退镜像、编译输出、管理器 APK、缓存和设备原始日志；这些仍保留在本机目录，未被本次 Git 整理删除。

`results/SHA256SUMS` 包含未纳入 Git 的镜像和符号表哈希，属于原始构建归档清单，不表示全新 checkout 自带这些二进制。部分 r29 产物已按独立授权退役，见其 ARCHIVE.md。OS3 的 `README.md`、`docs/` 和 `configs/manager.json` 中复制的早期 Ultra 段落仍作为历史参考，Nova 实际状态以 MIGRATION.md 后续章节和对应 OS4 验收记录为准。

源码依赖根据各版本 `configs/dependencies.env` 恢复。ACK、Nova、SUSFS 的仓库地址见对应 `scripts/build-kernel.sh`。11 月 KernelPatch checkout 的 origin 为 `https://github.com/SukiSU-Nova/SukiSU_KernelPatch_patch.git`，12 月 r10 checkout 的 origin 为 `https://git.zako.shirkneko.top:20004/shirkneko/SukiSU_KernelPatch_patch.git`，各自提交锁在对应依赖文件中。构建前应核对提交，不能沿用其他版本的 KPImg。原厂配置及模块需从对应 OTA 重新提取，不能把历史 ABI 通过当作新 OTA 的结果。

宿主入口迁入 `variants/nova-20261116/`，旧绝对路径有兼容符号链接；Parallels 共享名仍为 `houji-nova-20261116`，客机路径仍为 `/media/psf/houji-nova-20261116`。2026-12-07 仅更新了共享路径，尚未通过启动虚拟机验证挂载，详见 [迁移说明](MERGE-20261207.txt)。
