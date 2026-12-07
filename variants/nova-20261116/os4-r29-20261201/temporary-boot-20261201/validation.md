# 小米 14 OS4 Nova 临时启动

2026-12-01，国行 OS4.0.2.0.XNCCNXM，A 槽。通过解锁设备的 `fastboot boot` 从本地的 boot v4 镜像临时启动。镜像未写入分区。

设备完成启动，`/proc/version` 读回 `6.1.157-android14-11-houji-os4-nova`。Root 正常，SELinux Enforcing，ksud 3.0.0 / UAPI 6，KPM 0.14.0 查询成功，SUSFS 2.4.0 状态为 true。500 个内核模块已加载。ABI 相关的 `mi_wq_dynamic_priority`、`node_cache`、`zram`、`mi_mtmr`、`mi_reclaim`、`mi_mempool` 均已加载。Wi-Fi 获得 IPv4，显示、相机和音频服务存在。截图可解码为 1200 × 2670，5 秒录屏输出 1,125,971 字节，主机仅统计字节数。

短时采样没有发现内核崩溃、模块符号或 CRC 拒绝、DRM 校验失败或提交错误。日志有一条 `rt_mod` 签名或信任密钥相关的 taint 警告，该模块仍成功加载。系统崩溃日志为空。相机和音频只核对了服务。未做长时间稳定性、休眠唤醒及第三方 KPM 模块测试。

设备读回 `boot_a` 和 `init_boot_a` 的 SHA-256 与原厂 OTA 逐项一致。结束时仍运行临时 Nova。
