# PixelOS 17.2 (Android 17 QPR2) 完整包刷入指南 — Coolpad CPDAY11

本文档介绍如何在 **Coolpad CPDAY11 (`MT6789`)** 上使用 **完整 A/B OTA 包（`payload.bin`，含全部 14 个分区）** 通过 PixelOS 17 Recovery `adb sideload` 刷入与更新系统。

- **当前版本**：PixelOS 17.2 (`CP4A.261205.010`, Android 17 QPR2 / SDK 37)
- **安全补丁**：`2026-12-05`
- **内核版本**：`6.12.92-android16-6-ga4392e362871-4k` (`KMI_GENERATION=6`, 362/362 模块匹配)
- **完整包名**：`PixelOS_cpday11-17.2-20261220-0756.zip`（`2.57 GiB`）
- **Release 下载**：[pixelos-17.2-20261220](https://github.com/cpday11-dev/ota/releases/tag/pixelos-17.2-20261220)
- **从零编译指南**：[build.md](../build.md)

---

## 1. 刷前准备

1. **解锁 Bootloader**：进入 Bootloader Fastboot 后执行 `fastboot getvar unlocked`，确认返回 `unlocked: yes`。
2. **安装 Platform-Tools**：下载最新 [Android SDK Platform-Tools](https://developer.android.com/tools/releases/platform-tools)（`adb` / `fastboot` ≥ r35）。
   - **Windows 用户**：请确保已安装 MediaTek / Google USB Driver，使 Bootloader `fastboot` 与 Recovery `adb` 均能识别设备。
3. **备份重要数据**：首次从原厂系统刷入 PixelOS 必须格式化 `userdata`（Recovery → Factory reset）。

---

## 2. 下载与合并完整 OTA 包

由于 GitHub Release 单文件上限为 2 GiB，完整包被拆分为 `.part00`（`1.8 GiB`）和 `.part01`（`828 MiB`）两卷。前往 [pixelos-17.2-20261220](https://github.com/cpday11-dev/ota/releases/tag/pixelos-17.2-20261220) 下载全部文件到同一目录：

| 文件名 | 大小 | 说明 |
| --- | ---: | --- |
| `PixelOS_cpday11-17.2-20261220-0756.zip.part00` | 1.8 GiB | 完整 OTA 包第 1 卷 |
| `PixelOS_cpday11-17.2-20261220-0756.zip.part01` | 828 MiB | 完整 OTA 包第 2 卷 |
| `boot.img` | 64 MiB | 首刷用 GKI 6.12 内核 (`6.12.92-android16-6`) |
| `init_boot.img` | 8 MiB | 首刷用 header v4 `init_boot` (`Coolpad`/`CPDAY11` + `snapuserd`) |
| `vendor_boot.img` | 64 MiB | 首刷用 `vendor_boot`（含 120Hz 模块 + PixelOS 17 Recovery） |
| `vbmeta.img` / `vbmeta_system.img` / `vbmeta_vendor.img` | 各 64 KiB | 首刷用 AVB 镜像（`flags=3`） |
| `merge_ota.sh` / `merge_ota.bat` | — | 自动校验并合并两卷 OTA 包 |
| `flash_recovery.sh` / `flash_recovery.bat` | — | 自动刷入首刷 AVB + Recovery 并重启进 Recovery |
| `SHA256SUMS.txt` / `SHA256SUMS_ZIP.txt` | — | 分卷镜像校验值 / 合并后完整 ZIP 校验值 |

### 校验并合并完整包

- **Linux / macOS（推荐脚本）**：
  ```bash
  chmod +x merge_ota.sh flash_recovery.sh
  ./merge_ota.sh
  ```
  或手动合并校验：
  ```bash
  sha256sum -c SHA256SUMS.txt
  cat PixelOS_cpday11-17.2-20261220-0756.zip.part00 PixelOS_cpday11-17.2-20261220-0756.zip.part01 > PixelOS_cpday11-17.2-20261220-0756.zip
  sha256sum -c SHA256SUMS_ZIP.txt
  ```

- **Windows（推荐脚本）**：
  ```bat
  merge_ota.bat
  ```
  或手动合并：
  ```bat
  copy /b PixelOS_cpday11-17.2-20261220-0756.zip.part00+PixelOS_cpday11-17.2-20261220-0756.zip.part01 PixelOS_cpday11-17.2-20261220-0756.zip
  ```

合并后完整 ZIP 的 SHA-256 应为：`414b6f37ec7d43beb50011faec9324ba94781021c5a3041b182dbbed13f65ef4`。

---

## 3. 刷入 PixelOS 17 Recovery（首次刷入必需）

手机进入 Bootloader Fastboot 模式（`adb reboot bootloader` 或关机按住电源键 + 音量下键）。

- **一键脚本**：
  - Linux / macOS：`./flash_recovery.sh`
  - Windows：`flash_recovery.bat`

- **或手动命令**（先用 `fastboot getvar current-slot` 确认活跃槽位，下方以 `a` 为例，若为 `b` 则将 `_a` 替换为 `_b`）：
  ```bash
  fastboot --disable-verity --disable-verification flash vbmeta_a vbmeta.img
  fastboot --disable-verity --disable-verification flash vbmeta_system_a vbmeta_system.img
  fastboot --disable-verity --disable-verification flash vbmeta_vendor_a vbmeta_vendor.img
  fastboot flash boot_a boot.img
  fastboot flash init_boot_a init_boot.img
  fastboot flash vendor_boot_a vendor_boot.img
  fastboot reboot recovery
  ```

---

## 4. 通过 Recovery `adb sideload` 刷入完整包

设备重启进入 **PixelOS 17 Recovery** 后：

1. **首次全新刷入（必做）**：选择 **Factory reset → Format data/factory reset** 确认清空用户数据。
   > 若是从旧版 PixelOS 17.2 覆盖升级（脏刷保留数据），**跳过此步**。
2. 返回主菜单，选择 **Apply update → Apply from ADB**。
3. 在电脑终端执行：
   ```bash
   adb sideload PixelOS_cpday11-17.2-20261220-0756.zip
   ```
   完整包内含全部 14 个分区：`boot`、`dtbo`、`init_boot`、`odm_dlkm`、`product`、`system`、`system_dlkm`、`system_ext`、`vbmeta`、`vbmeta_system`、`vbmeta_vendor`、`vendor`、`vendor_boot`、`vendor_dlkm`。
4. 提示完成后（若提示是否重启到另一槽位安装附加包，选 **No**），返回主菜单点击 **Reboot system now**。

首次开机约 1～2 分钟，请耐心等待。

---

## 5. 系统特性说明

- **平板模式与屏幕**：默认 `240dpi`，原生 60 / 90 / 120Hz，校准亮度曲线与顶部挖孔 `AppHandle` 胶囊位置。
- **功耗模型**：实测 OPP 校准 `power_profile.xml`（`2946 mAh`、6×A55 + 2×A76）。
- **可移动 eSIM（eUICC）**：内置无桌面图标的原生 `OpenEUICC` 服务与切换修复，直接前往 **设置 → 网络和互联网 → SIM 卡** 管理 eSIM Profile。
- **VoLTE / VoWiFi (IMS)**：自包含原厂 MTK `ImsService` + 开源 Android 17 兼容层（SELinux `Enforcing`）。
- **应用内 Updater**：当前 Release 为 GitHub 分卷上传，`cpday11.json` 暂时保持 `[]`（单文件直链托管后可启用流式 OTA）。

---

## 6. 常见问题

### Q1: `adb sideload` 卡在 47% 或提示 `Total xfer: 1.00x`
这是 A/B `adb sideload` 的正常结束表现（`update_engine_sideload` 完成全部 14 个分区写入后返回 47%/94%），只要手机屏幕提示 `Step 2/2` 完成即可直接重启。

### Q2: 提示 `adb: sideload connection failed: no devices/emulators found`
在 Windows 设备管理器中将 Recovery 状态下的设备更新为 **Android Composite ADB Interface**，并确认 Recovery 界面已进入 **Apply from ADB**。

### Q3: 如何回退到原厂 Android 16
进入 Bootloader Fastboot 后刷回原厂 `vbmeta`、`vbmeta_system`、`vbmeta_vendor`、`boot`、`init_boot`、`vendor_boot` 与原厂 `super.img`，执行 `fastboot -w` 后重启。
