# Nova migration — 2026-11-16

Independent experimental candidate. Legacy project and images are not modified.

- Mac: `/Users/wpy/Documents/Codex/houji-sukisu-nova-20261116`
- Ubuntu: `/home/parallels/houji-nova-20261116`
- ACK remains the validated 6.1.176 r4 commit; Xiaomi DRM/CWB patch retained.
- Nova uses pinned `builtin`, not the separately reworked `builtin-new`. Version metadata pinned to 30000 / 3.0.0.
- SUSFS 2.4.0 from upstream GitLab; compatibility requires compilation and ABI validation.
- KPM 0.14.0 source snapshot uses ABI v2. Build kpimg and kptools together; compare all bridge framing constants with the driver. Do not reuse the old kpimg.
- No phone installation, reboot, temporary boot or flashing is included in this build task.
- Preserve Zygisk Next and DeepSeek workarounds; do not enable Nova built-in Zygisk alongside another provider without a separate migration test.

`README.md`, `docs/`, and `configs/manager.json` were copied as legacy reference. Their old validation claims DO NOT apply to Nova.

Build entry point in Ubuntu: `bash /media/psf/houji-nova-20261116/scripts/bootstrap-ubuntu.sh`.

## Completed build

- Ubuntu clang/LLD 18.1.3, 4 jobs. Kernel release: `6.1.176-android14-11-houji-nova`.
- Nova driver reports `30000 / v3.0.0-4bec532d@builtin`. No preinit-disabled warning.
- KPM 0.14.0 loader and tools built locally from the locked source; driver/loader bridge ABI v2 constants matched. `patched=true`, `version=0xe00`.
- First KPM build exposed Ubuntu GCC's default stack protector referencing libc guards. Rebuilt freestanding loader with explicit `-fno-stack-protector -fno-pie`; the final build script includes this correction. No stub functions were added.
- ABI: 774 stock 307 modules, 38,393 kernel-resolved references; zero CRC mismatches and zero unresolved symbols. `module_layout=0xea759d7f` matched all modules.
- Mac candidate directory: `build/candidate/`. SHA256SUMS verified after transfer. Image SHA-256: `759a0632faa7151776476aa3cfd9fdac2dd0c161f8ac9a01302de883de1f5cf4`.
- Boot candidate SHA-256: `8693f4580898c0ea5783e9c08dba1230c39e30a32b3d58e29bafd56b0537f84a`. Uses stock 307 boot container with replacement kernel and stale stock footer, following the legacy packaging workflow; it is **not** a newly signed or device-validated image.
- Build/ABI success is not proof of runtime compatibility. Display/CWB, root authorization, KPM operations, SUSFS, DeepSeek, USB NCM, suspend/resume and module startup still require separately authorized temporary boot testing.
- This is a pinned-source build recipe, not a claim of bit-for-bit reproducibility: kernel/KPImg compile timestamps are still included.

## Manager / userspace

Source checkout `source/Nova-userspace` is pinned to release `c60f21b9e00e35e898f8d21e0612465b76b9beec`; BuiltZygisk submodule pinned to `dfe0b4d2cac3d91a72880b073c3f1d95bc8953d4`. The manager was **not locally rebuilt**. Its official release APK is in `build/manager/`, with details in `configs/nova-manager.json`. Hash matches the GitHub asset digest, signing certificate matches the formerly used official Ultra certificate. Package changed to `com.sukisu.nova`, so this does not establish an in-place manager-data migration. Nothing was installed on the phone.

## Authorized temporary boot test — 2026-11-16

Following the user's separate authorization, used `fastboot boot` on houji OS3.0.307 slot B. Android reached `sys.boot_completed=1`; `/proc/version` confirmed `6.1.176-android14-11-houji-nova`. Root succeeded, 494 kernel modules loaded, KPM queries returned 0.14.0 and zero loaded KPMs, SUSFS returned v2.4.0/status true. Wi-Fi obtained an address; display/camera/audio services were running. No actual panic/Oops, module symbol/CRC rejection, or `Commit IOCTL failed` was found in the captured kernel log; crash log buffer was empty. This is a short smoke test, not full functional or long-term validation.

boot_b and init_boot_b hashes remained identical before/after. No partition was flashed. Existing Zygisk Next and LSPosed processes were present, and the Nova built-in Zygisk switch was off in the screenshot. Nova manager was already installed; observed ksud changed from 4.2.1-r1 to 3.0.0 during startup. Temporary kernel boot does not guarantee automatic userspace rollback. Evidence is in `build/device-test-20261116/validation.json`, logs and screenshot. Candidate filename retains UNTESTED to avoid silently renaming hashed artifacts; this section records the subsequent limited device test.

## Authorized cleanup (details)

### Subsequent Zygisk provider test

User authorized testing built-in vs Next. Live switch to built-in NyaZygisk succeeded at daemon level but new app processes aborted in the existing HMA/LSPosed setup; live rollback alone did not restore module companion connections. With explicit user approval, performed Android framework soft reboot, preserving the temporary Nova kernel and boot_id, and recovered Next/LSPosed/Sui. Built-in is now disabled. This demonstrates a live-handover compatibility failure, not a controlled clean-boot comparison or proof of simultaneous double injection. Detailed evidence: `build/zygisk-test-20261116/RESULT.md`.

### Independent provider comparison (subsequent user request)

The user requested individual comparison rather than live handover. Rebooted through bootloader and **temporarily booted the same candidate image** with Next explicitly disabled and the built-in flag set. After completing the built-in test, cleared its flag, enabled Next and repeated temporary boot; no partition flashing. This resets adbd/Sui as well as zygote and avoids the previous handover confound.

Both providers passed 3 process-cold launches each of Settings and DeepSeek (PID alive after 3 seconds), and Settings produced fresh LSPosed HoujiNcm hook registrations. Their complete live test logs had zero matching fatal/native-abort/companion-connection error lines. Built-in had its own LSPosed/Sui companions and no Next processes; Next-only final boot had no built-in processes. This corrects any impression that built-in alone necessarily fails: the earlier reproduced failure concerned live handover.

App-reported TotalTime medians from the independent boots: Next Settings 1097 ms / DeepSeek 341 ms; built-in Settings 1303 ms / DeepSeek 362 ms. These are only 3 samples each, with uncontrolled boot background work and cache state; not a rigorous speed, battery, memory, stealth or long-term stability ranking. HMA hiding rules and full Sui API functionality were not exhaustively exercised.

Final state: only Next selected/running, Nova temporary kernel retained, boot_b/init_boot_b hashes unchanged. Raw output and machine-readable results: `build/zygisk-ab-20261116/summary.json`. Restore-phase app test logs: `next-restored/`; the preliminary `next/` phase was after framework soft reboot and is not the independent full-boot pair.

### Persistent boot installation — separate user authorization

The user subsequently authorized persistence. Rechecked houji OS3.0.307, active slot B, candidate SHA-256 and 96 MiB boot_b size. Read back and saved the original boot_b to Mac `build/persistent-20261116/boot_b-before-nova.img`, SHA-256 `074de2f0486c06d0701e9d741690c8a08ac3e4b09c98e1d85b5cecc9f842673f`.

Flashed only `boot_b` with the already tested candidate, then performed normal reboot (not fastboot boot). Android completed startup on houji-nova; root succeeded, SELinux Enforcing, ksud 3.0.0/UAPI 6, KPM 0.14.0 and SUSFS 2.4.0/status true. Zygisk Next 1.5.2 selected/running, built-in flag disabled. Readback boot_b SHA-256 equals candidate `8693f4580898c0ea5783e9c08dba1230c39e30a32b3d58e29bafd56b0537f84a`.

init_boot_b, vbmeta_b and vbmeta_system_b hashes were unchanged from pre-flash; slot remained B. Evidence and pre/post hashes are in `build/persistent-20261116/`. No other slot or partition was flashed. The artifact still carries its original UNTESTED filename for hash/provenance continuity; it has now passed the limited tests and this persistent reboot, not long-term validation.

### Cleanup archive inventory

After the user additionally authorized retiring obsolete dependencies and builds:

- Removed Ubuntu `/home/parallels/houji-sukisu/src/common` (6.1.138) and `/home/parallels/out-protect-off`; full source including Git data and edits archived to Mac `retired-138/`, alongside Image/config/Module.symvers and hashes.
- Removed Ubuntu `/home/parallels/Desktop/Xiaomi_Kernel_OpenSource` and `/home/parallels/houji-modern/shennong-u-oss-src`; all working files archived to Mac `retired-xiaomi/`, with commit/remotes/change records and hashes. Public Git object history was not archived for these two copies and must be downloaded again if needed.
- Both 6.1.176 environments and the validated fallback boot image remain. Old Mac project's key script/config hashes were checked unchanged.
- Ubuntu free space increased from roughly 9.5 GB before work to 21 GB after build and cleanup. These are guest filesystem free-space figures, not a claim that Parallels immediately compacted its host disk image.
