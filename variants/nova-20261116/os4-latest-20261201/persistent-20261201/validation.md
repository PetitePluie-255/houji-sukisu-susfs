# 2026-12-01 Nova r10 固化验证

- Xiaomi 14（houji），HyperOS OS4.0.2.0.XNCCNXM，Android 17，A 槽。
- Fastboot 写入 boot_a 成功。普通重启完成，启动 ID 变化，设备运行 6.1.176-android14-11-houji-os4-nova-r10。
- boot_a 读回 SHA-256 为 6d02096e2300c8647d7118dc9c2aa6b8053c106420ee3ea3f8d5749023d5e42e，与刷入文件一致。init_boot_a、vbmeta_a、vbmeta_system_a 刷写前后校验值一致。
- 原厂 boot_a 备份 SHA-256 为 ccb0c025600fe43b96bc34b7687ec35403aab01102c2bd55edc284882321f5bd，与 OTA 原厂镜像一致。
- 785 个原厂模块 ABI 校验通过，39,084 条符号引用匹配，CRC 不匹配和未解析引用均为 0。
- 设备已加载 500 个模块，六个 OS4 重点模块均已加载。Root 可用，SELinux Enforcing。ksud 3.0.0（UAPI 6），KPM 返回 3584（内核组件为 0.14.0），SUSFS v2.4.0 状态为 true。
- Wi-Fi 在系统启动后取得 IPv4，截图与 5 秒录屏输出有效。相机和音频服务已注册。未进行拍摄、通话或长时间稳定性测试。
- Android crash 缓冲区为空。内核日志的已知 spmi_pmic_arb 签名警告与临时测试一致，该模块已加载。指定模式未命中符号 CRC、内核崩溃或 DRM/CWB 错误。
