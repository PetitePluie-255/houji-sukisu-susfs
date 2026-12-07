# OS4 r29 构建归档

2026-12-01，同一 OS4 OTA 的 Nova r10 完成 A 槽固化与正常重启验证后，回收本构建的 Ubuntu 工作树、Mac 内核编译产物、临时启动镜像和原厂模块重复归档。保留构建输入、依赖锁、日志、ABI 结果以及 OTA 和临时启动验证记录。原校验文件作为历史记录保存。

如需复现，从项目目录的 `build/ota-compare-20261201/houji` 重新归档三个原厂模块目录。在 Mac 上运行 `COPYFILE_DISABLE=1 tar -C /Users/wpy/projects/houji-sukisu-susfs/build/ota-compare-20261201/houji -cf /Users/wpy/Documents/Codex/houji-sukisu-nova-20261116/os4-r29-20261201/input/os4-modules.tar vendor_boot vendor_dlkm system_dlkm`，再运行保留的 Ubuntu 构建脚本。三个目录合计 785 个模块。
