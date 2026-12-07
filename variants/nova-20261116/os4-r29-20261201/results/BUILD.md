# 小米 14 OS4.0.2 Nova 构建结果

目标为小米 14 国行 `houji` OS4.0.2.0.XNCCNXM。构建于 2026-12-01，基线为 ACK `android14-6.1-2025-12_r29` / `14047afecd8bfcb7685edf2d88bb65bbffa31f25`，使用此 OTA 的 stock 配置和从原厂内核恢复的 8,445 项导出白名单。沿用 11 月锁定的 Nova 3.0.0、SUSFS 2.4.0、KPM 0.14.0 ABI v2。构建使用 Ubuntu arm64 原生 Clang/LLD 18.1.3，并保留 r29 原厂 DRM 行为。

`Image` 是已合入 KPM 的 ARM64 内核，版本为 `6.1.157-android14-11-houji-os4-nova`，35,217,008 字节。KPM 工具读回 `patched=true` 和 `version=0xe00`。输出 SHA-256 为 `793e18784c715cc841f823d35204aa3c1220e16bdb0840663f557054fabfdf73`。

原厂 OS4 的 785 个模块文件均通过静态 ABI 校验，39,084 条内核 CRC 引用匹配，零冲突，零未解析符号，`module_layout=0xea759d7f`。Mac 上使用原始提取文件复跑，报告与 Ubuntu 结果一致。首次检查误读 Mac 归档附带的元数据条目，排除这些非 ELF 条目后重跑通过，使用同一内核产物。

该自编内核留在电脑上，未做实机启动验证。ABI 结果不能代替原厂模块加载、显示和 KPM 的实测。
