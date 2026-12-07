# 小米 14 OS4 最新依赖 Nova 构建

2026-12-01 为国行 houji OS4.0.2.0.XNCCNXM 构建。使用 OS4 原厂配置和 8,445 项原厂导出白名单，在 Ubuntu ARM64 上以 Clang/LLD 18.1.3 编译。保留 ACK 的 DRM 检查。内核输出为 `6.1.176-android14-11-houji-os4-nova-r10`。

| 依赖 | 锁定版本 |
| --- | --- |
| ACK | `android14-6.1-2026-09_r10` · `6e799b788f4944c27fbaa6648be3150adf12983f` |
| Nova 内核 | `v3.0.0-r1-ff3502b1@builtin` · 35134 · `ff3502b14d701d4151d8d77caa8360ceca1a1967` |
| SUSFS | 2.4.0 · `795ea7abd1049927665d36935b546a13a9d04a4f` |
| KPM | 0.14.0 / ABI v2 · `dcd905d4f484040fb3fa119b555702c2b4c701bc` |

KPM 工具读回 `patched=true` 与 `version=0xe00`。OS4 原厂 785 个模块文件与新 `Module.symvers` 比对，39,084 条内核符号 CRC 引用匹配，零冲突、零未解析。Mac 用原始模块文件独立复跑，结果一致。

`houji-os4-nova-r10-temp-boot.img` 使用 OS4 原厂 boot v4 头和本次的 `Image`，用于后续临时启动验证。构建阶段未连接、重启或刷写手机。设备兼容性尚待实测。
