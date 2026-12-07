# 2026-12-01 OS4 r29 清理

按项目 AGENTS.md，在 Nova r10 固化、普通重启、读回和功能检查通过后执行。

- Ubuntu 删除 `/home/parallels/houji-os4-r29-20261201`，删除时客户机可用空间增加 4,848,568 KiB（4.62 GiB）。扣除清理前复制的 190,160 KiB 共用模块，整轮净增加约 4.44 GiB。未压缩宿主虚拟磁盘文件。
- Mac 从 `/Users/wpy/Documents/Codex/houji-sukisu-nova-20261116/os4-r29-20261201` 删除 `input/os4-modules.tar`、`results/Image`、`results/Module.symvers` 和 `temporary-boot-20261201/houji-os4-r29-nova-temp-boot.img`，目录实际占用减少 260,000 KiB（约 254 MiB）。
- 共用原厂模块已复制到 r10 的 `stock-modules` 路径，重新执行 ABI 校验的 JSON 与原报告完全相同。r10 的 Mac 和 Ubuntu 构建入口均使用该新路径。
- 保留旧版本构建输入、依赖锁和验证记录，原厂 OTA 与原厂 boot_a 回退镜像，以及独立的 OS3 B 槽资料。
