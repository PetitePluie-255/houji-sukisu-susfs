# DeepSeek 启动闪退排查（2026-10-23）

## 已验证的临时修复

### 当前采用：DeepSeek 应用级豁免

后续测试已验证无需全局关闭功能：在 SukiSU 41049 管理器中，进入「超级用户 → DeepSeek → App Profile」，保持超级用户及临时 Root 关闭，切换为「自定义」，关闭该应用的「卸载模块」。随后重新启用全局 `mount_hide` 并冷启动 DeepSeek，正常进入聊天页面，进程持续存活，未新增同类崩溃记录。

```sh
su -c '/data/adb/ksud feature set 16 1'
su -c '/data/adb/ksud feature save'
```

这是借用现有配置的应用级例外，不是内核缺陷的根治。因为当前实现以 `ksu_uid_should_umount(uid)` 决定普通应用是否被拒绝读取挂载视图，关闭该应用卸载模块同时绕过了此过滤。DeepSeek 仍无 Root 权限，但可能看到模块文件修改及更多挂载信息；其他应用仍按原规则处理。隔离子进程另有强制隐藏逻辑，此例外不保证覆盖所有隔离进程。尚未验证重启后的行为。

### 前一阶段：全局关闭功能（备用回退）

设备：小米 14 / HyperOS 3.0.307 / Android 16。内核为本项目 ACK 6.1.176 r4，SukiSU 41044。DeepSeek 为小米应用商店安装的 2.6.3（283）。

关闭 SukiSU 独立的 `mount_hide`（feature ID 16），DeepSeek 不再复现启动崩溃，用户确认正常使用。未清除数据、替换 APK 或刷写镜像。

```sh
su -c '/data/adb/ksud feature set 16 0'
su -c '/data/adb/ksud feature save'
su -c 'am force-stop --user 0 com.deepseek.chat'
```

随后正常打开 DeepSeek。当前设置已保存至 `/data/adb/ksu/.feature_config`；本轮没有重启手机，尚未实测重启后的加载。

## 证据与边界

- 原故障为 `sm-thread-http1/2` 的 SIGSEGV，访问地址 `0x8`。
- 固定崩溃位置：`libsmsdk.so + 0x31944`，上游经过 `com.ishumei.smantifraud.dfp.SMSDK.v1`。
- 库 Build ID：`e5bc1dca578a6007753ab5aeaefcc51f446fd7cf`。
- 崩溃指令是 `ldr x8, [x8, #8]`，当时 `x8=0`。
- 静态分析追踪到该指针由读取 `/proc/mounts` 的函数生成；动态文件访问跟踪实际捕获该应用打开 `/proc/mounts`、`/proc/self/mounts` 返回 `ENOENT`。
- 单独关闭 SUSFS 的 `hide-sus-mnts-for-non-su-procs`，未跟踪启动测试仍出现同一崩溃；该开关随后恢复为 `1`。
- 随后仅关闭 SukiSU 的独立 `mount_hide`，不带跟踪工具启动，进程持续存活，且用户确认正常使用。

证据指向 SukiSU 独立挂载视图隐藏与此应用风控库的兼容问题。后续核查锁定提交 `ce75122bec7423e0f1fa06e3e9a174085c5231ab` 的 `kernel/feature/mount_hide.c`，确认 `ksu_mount_hide_file_open()` 在 LSM file_open 路径对目标进程直接返回 `-ENOENT`，而非过滤输出记录；匹配还仅使用文件名。不能将此结论推广到所有设备、应用或 SUSFS 版本。

## 保留的环境及副作用

SUSFS、HMA 和 Zygisk 仍保留；此前 DeepSeek 的 HMA 配置已与备份逐项核对恢复一致。本轮没有关闭 SELinux 或授予 DeepSeek Root。

备用的关闭 feature 16 是全局兼容性措施，不是仅对 DeepSeek 生效。当前已恢复全局开启，仅使用上述 DeepSeek 应用配置例外。feature 16 与 SUSFS 的挂载隐藏不是同一个开关。

## 回退

```sh
su -c '/data/adb/ksud feature set 16 1'
su -c '/data/adb/ksud feature save'
```

若 DeepSeek 的「卸载模块」也恢复为默认开启，上述全局开启设置可能再次触发该应用崩溃。恢复原始应用配置时应先全局关闭 feature 16。后续更完善的方案是修复独立 `mount_hide` 的 proc 挂载视图兼容性，或提供不与模块卸载绑定的应用级例外；尚未实施内核补丁。

原始跟踪含应用私有路径，仅保留在 Mac 的临时目录中，不应直接提交公开仓库。
