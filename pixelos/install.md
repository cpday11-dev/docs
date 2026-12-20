# PixelOS 17.2 (Android 17 QPR2) 完整包刷入指南 — Coolpad CPDAY11

本文档介绍如何在 **Coolpad CPDAY11 (`MT6789`)** 上使用 **完整 A/B OTA 包（`payload.bin`，含全部 14 个分区）** 通过 PixelOS 17 Recovery `adb sideload` 刷入与更新系统。

- **当前版本**：PixelOS 17.2 (`CP4A.261205.010`, Android 17 QPR2 / SDK 37，**已实机验证槽位 `_b` 与 Virtual A/B 合并**)
- **安全补丁**：`2026-12-05`
- **内核版本**：`6.12.92-android16-6-ga4392e362871-4k` (`KMI_GENERATION=6`, 362/362 模块匹配)
- **完整包名**：`PixelOS_cpday11-17.2-20261220-0938.zip`（`2,757,514,397` 字节 / `2.57 GiB`）
- **SHA-256**：`7d0e6176d736e13b9794cacf53b0430ff4a278b9e18d26bc903c1e62689ae072`
- **单文件直链（推荐，Cloudflare R2）**：[PixelOS_cpday11-17.2-20261220-0938.zip](https://cpday11-ota.hcgstudio.com/pixelos/seventeen/PixelOS_cpday11-17.2-20261220-0938.zip)
- **GitHub Release（分卷镜像 + 首刷工具）**：[pixelos-17.2-20261220](https://github.com/cpday11-dev/ota/releases/tag/pixelos-17.2-20261220)
- **在线系统更新 (`cpday11.json`)**：已启用（**设置 → 系统 → 软件更新**）
- **从零编译指南**：[build.md](../build.md)

---

## 1. 刷前准备

1. **解锁 Bootloader**：进入 Bootloader Fastboot 后执行 `fastboot getvar unlocked`，确认返回 `unlocked: yes`。
2. **安装 Platform-Tools**：下载最新 [Android SDK Platform-Tools](https://developer.android.com/tools/releases/platform-tools)（`adb` / `fastboot` ≥ r35）。
   - **Windows 用户**：请确保已安装 MediaTek / Google USB Driver，使 Bootloader `fastboot` 与 Recovery `adb` 均能识别设备。
3. **备份重要数据**：首次从原厂系统刷入 PixelOS 必须格式化 `userdata`（Recovery → Factory reset）。

---

## 2. 下载完整 OTA 包与首刷文件

### 方式 A（推荐，单文件直链，免合并）
直接从 **Cloudflare R2** 下载完整未分卷 OTA 包（支持 HTTP Range 断点续传与 PixelOS `Updater` 在线更新）：
- `https://cpday11-ota.hcgstudio.com/pixelos/seventeen/PixelOS_cpday11-17.2-20261220-0938.zip`

同时从 [pixelos-17.2-20261220](https://github.com/cpday11-dev/ota/releases/tag/pixelos-17.2-20261220) 下载首刷所需的 `copy-partitions-cpday11.zip`、6 个 `.img` 镜像和 `flash_recovery.{sh,bat}`。

### 方式 B（GitHub Release 分卷镜像）
由于 GitHub Release 单文件上限为 2 GiB，完整包被拆分为 `.part00`（`1.8 GiB`）和 `.part01`（`828 MiB`）两卷。前往 [pixelos-17.2-20261220](https://github.com/cpday11-dev/ota/releases/tag/pixelos-17.2-20261220) 下载全部文件到同一目录：

| 文件名 | 大小 | 说明 |
| --- | ---: | --- |
| `PixelOS_cpday11-17.2-20261220-0938.zip.part00` | 1.8 GiB | 完整 OTA 包第 1 卷 |
| `PixelOS_cpday11-17.2-20261220-0938.zip.part01` | 828 MiB | 完整 OTA 包第 2 卷 |
| `copy-partitions-cpday11.zip` | 4 KiB | 首次从原厂刷入必刷：同步 11 个非 Android 固件分区至槽位 `_b` |
| `boot.img` | 64 MiB | 首刷用 GKI 6.12 内核 (`6.12.92-android16-6`) |
| `init_boot.img` | 8 MiB | 首刷用 header v4 `init_boot` (`Coolpad`/`CPDAY11` + `snapuserd`) |
| `vendor_boot.img` | 64 MiB | 首刷用 `vendor_boot`（含 120Hz 模块 + PixelOS 17 Recovery） |
| `vbmeta.img` / `vbmeta_system.img` / `vbmeta_vendor.img` | 各 64 KiB | 首刷用 AVB 镜像（`flags=3`） |
| `merge_ota.sh` / `merge_ota.bat` | — | 自动校验并合并两卷 OTA 包 |
| `flash_recovery.sh` / `flash_recovery.bat` | — | 自动刷入首刷 AVB + Recovery 并重启进 Recovery |
| `SHA256SUMS.txt` / `SHA256SUMS_ZIP.txt` | — | 分卷及工具校验值 / 合并后完整 ZIP 校验值 |

### 校验并合并分卷（仅方式 B 需要）

- **Linux / macOS（推荐脚本）**：
  ```bash
  chmod +x merge_ota.sh flash_recovery.sh
  ./merge_ota.sh
  ```
  或手动合并校验：
  ```bash
  sha256sum -c SHA256SUMS.txt
  cat PixelOS_cpday11-17.2-20261220-0938.zip.part00 PixelOS_cpday11-17.2-20261220-0938.zip.part01 > PixelOS_cpday11-17.2-20261220-0938.zip
  sha256sum -c SHA256SUMS_ZIP.txt
  ```

- **Windows（推荐脚本）**：
  ```bat
  merge_ota.bat
  ```
  或手动合并：
  ```bat
  copy /b PixelOS_cpday11-17.2-20261220-0938.zip.part00+PixelOS_cpday11-17.2-20261220-0938.zip.part01 PixelOS_cpday11-17.2-20261220-0938.zip
  ```

合并后完整 ZIP 的 SHA-256 应为：`7d0e6176d736e13b9794cacf53b0430ff4a278b9e18d26bc903c1e62689ae072`。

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

## 4. 同步槽位固件并 `adb sideload` 完整包

设备重启进入 **PixelOS 17 Recovery** 后：

1. **首次从原厂系统刷入必做：同步 `_b` 槽位固件分区**
   > **为什么必须执行？** 原厂 CPDAY11 的 11 个非 Android A/B 固件分区（`dpm`、`gz`、`lk`、`logo`、`mcupm`、`modem`、`pi_img`、`scp`、`spmfw`、`sspm`、`tee`）在槽位 `_b` 全为零；不先同步将导致 A/B OTA 切到 `_b` 槽后无法启动或基带丢失。
   - 在 Recovery 中选择 **Apply update → Apply from ADB**；
   - 在电脑终端执行：
     ```bash
     adb sideload copy-partitions-cpday11.zip
     ```
   - 完成后屏幕会显示 `All 11 firmware partitions synced to slot _b!`。
   - **必须重启一次 Recovery**：选择 **Advanced → Reboot to recovery**。
     > 非 A/B 刷机包会触发 Recovery 挂载逻辑分区（`map_logical_partitions()`），若不重启 Recovery，紧接着刷入 A/B OTA 包会提示 `Logical partitions are mapped. Please reboot recovery before installing an OTA update.`。
   > 若是从旧版 PixelOS 17.2 升级（槽位 `_b` 固件已同步），**跳过此步**。

2. **首次全新刷入（必做）**：选择 **Factory reset → Format data/factory reset** 确认清空用户数据。
   > 若是从旧版 PixelOS 17.2 覆盖升级（脏刷保留数据），**跳过此步**。

3. 返回主菜单，选择 **Apply update → Apply from ADB**。
4. 在电脑终端执行：
   ```bash
   adb sideload PixelOS_cpday11-17.2-20261220-0938.zip
   ```
   完整包内含全部 14 个分区：`boot`、`dtbo`、`init_boot`、`odm_dlkm`、`product`、`system`、`system_dlkm`、`system_ext`、`vbmeta`、`vbmeta_system`、`vbmeta_vendor`、`vendor`、`vendor_boot`、`vendor_dlkm`。
5. 完成后（若提示是否重启到另一槽位安装附加包，选 **No**），返回主菜单点击 **Reboot system now**。

首次开机约 1～2 分钟（后台自动完成 Virtual A/B 快照合并）。

---

## 5. 系统特性说明

- **在线 OTA 更新**：已启用原生 PixelOS `Updater`（**设置 → 系统 → 软件更新**），元数据来自 [`cpday11-dev/ota`](https://raw.githubusercontent.com/cpday11-dev/ota/main/pixelos/seventeen/API/updater/cpday11.json)，安装包托管于 Cloudflare R2（`cpday11-ota.hcgstudio.com`，支持 HTTP Range 流式下载）。
- **平板模式与屏幕**：默认 `240dpi`，原生 60 / 90 / 120Hz，校准亮度曲线与顶部挖孔 `AppHandle` 胶囊位置。
- **功耗模型**：实测 OPP 校准 `power_profile.xml`（`2946 mAh`、6×A55 + 2×A76）。
- **可移动 eSIM（eUICC）**：内置无桌面图标的原生 `OpenEUICC` 服务与切换修复，直接前往 **设置 → 网络和互联网 → SIM 卡** 管理 eSIM Profile。
- **VoLTE / VoWiFi (IMS)**：自包含原厂 MTK `ImsService` + 开源 Android 17 兼容层（SELinux `Enforcing`）。

---

## 6. 常见问题

### Q1: `adb sideload` 进度条停在 `~47%` 很久没有变化
这是 12 GB 内存设备在 A/B `adb sideload` 时的正常现象：
- `0% → 47%` 期间，签名校验已将完整 `2.57 GiB` 包读入手机内存页缓存（Page Cache）；
- 进入手机屏幕的 **`Step 1/2`** 后，`update_engine_sideload` 直接从内存缓存解压并写入槽位 `_b` 的全部 14 个分区，宿主机不再发送新字节，因此电脑端会一直停在 `~47%`（通常 3～6 分钟）；
- 跑完 `Step 1/2` 与 `Step 2/2` 后，电脑端会直接输出 `Total xfer: 1.00x` 并正常结束。

### Q2: 提示 `Logical partitions are mapped. Please reboot recovery before installing an OTA update.`
刚刷完 `copy-partitions-cpday11.zip` 后未重启 Recovery。在手机上选择 **Advanced → Reboot to recovery**，进入后再选择 **Apply update → Apply from ADB** 刷入完整 OTA 包即可。

### Q3: 提示 `adb: sideload connection failed: no devices/emulators found`
在 Windows 设备管理器中将 Recovery 状态下的设备更新为 **Android Composite ADB Interface**，并确认 Recovery 界面已进入 **Apply from ADB**。

### Q4: 如何回退到原厂 Android 16
进入 Bootloader Fastboot 后刷回原厂 `vbmeta`、`vbmeta_system`、`vbmeta_vendor`、`boot`、`init_boot`、`vendor_boot` 与原厂 `super.img`，执行 `fastboot -w` 后重启。
