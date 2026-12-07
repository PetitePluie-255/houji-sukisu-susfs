# 小米 14 OS4 Nova r10 临时启动

2026-12-01，国行 OS4.0.2.0.XNCCNXM，A 槽。使用 `fastboot boot` 临时启动 `6.1.176-android14-11-houji-os4-nova-r10`。Android 已完成启动，结束时仍运行该内核。

Root 正常，SELinux Enforcing，设备上原有 ksud 3.0.0 / UAPI 6 可用，Manager 版本仍为 v3.0.0。KPM 0.14.0 查询成功，未加载额外的 KPM 模块。SUSFS 2.4.0 查询为 true。500 个内核模块已加载，包括六个重点模块 `mi_wq_dynamic_priority`、`node_cache`、`zram`、`mi_mtmr`、`mi_reclaim`、`mi_mempool`。

Wi-Fi 已取得 IPv4。显示、相机和音频服务存在，1200 × 2670 截图及 5 秒录屏均返回有效数据。短时内核日志未发现崩溃、模块符号或 CRC 拒绝，以及 DRM 提交失败。日志有一条 `spmi_pmic_arb` 签名或密钥警告，该模块仍已加载。系统崩溃日志为空。

`boot_a` 和 `init_boot_a` 前后哈希相同，仍与原厂包一致。未刷写分区，未开启旧版清理。上述检查为短时启动验证。
