# PixelOS 17.2 (Android 17 QPR2) 刷入指南 — Coolpad CPDAY11

本文档介绍如何在 **Coolpad CPDAY11 (`MT6789`)** 上从原厂 Android 16 首次全新刷入 PixelOS 17.2，以及如何保留数据进行覆盖更新与故障排查。

- **当前版本**：PixelOS 17.2 (`CP4A.261205.010`, Android 17 QPR2 / SDK 37)
- **安全补丁**：`2026-12-05`
- **内核版本**：`6.12.92-android16-6-ga4392e362871-4k` (`KMI_GENERATION=6`, 匹配全部 362 个原厂 `.ko` 模块)
- **SELinux**：`Enforcing`（`user` 构建，`ro.adb.secure=1`，`ro.debuggable=0`）
- **Release 下载**：[pixelos-17.2-20261220](https://github.com/cpday11-dev/ota/releases/tag/pixelos-17.2-20261220)

---

## 1. 刷前必读与前提条件

1. **底包要求（非常重要）**：
   - 设备必须基于**原厂 Android 16 (`BP2A.250605.031.A3`)**。
   - 本发布包**不包含**、也**不会改动**原厂 `super` 中的 `vendor`、`vendor_dlkm`、`odm_dlkm` 分区及底层 `dtbo` / `md1img` / `lk`。内核 ABI 必须保持 `KMI_GENERATION=6`。
2. **Bootloader 必须已解锁**：
   - 进入 Bootloader Fastboot 后执行 `fastboot getvar unlocked`，确认返回 `unlocked: yes`。
3. **工具与驱动**：
   - 安装最新 [Android SDK Platform-Tools](https://developer.android.com/tools/releases/platform-tools)（要求 `adb` / `fastboot` ≥ r35）。
   - **Windows 用户**：请提前安装 MediaTek / Google USB Driver，并确保手机在 Bootloader `fastboot` 和用户态 `fastbootd` 两种模式下都能被 `fastboot devices` 正常识别。
4. **备份个人数据**：
   - 首次从原厂系统刷入 PixelOS 必须执行 `fastboot -w`（清空 `userdata` 与 `metadata`）。
   - **切勿**在刷机前跨系统直接保留原厂 `/data` 启动。

---

## 2. 下载镜像与完整性校验

前往 [GitHub Release: pixelos-17.2-20261220](https://github.com/cpday11-dev/ota/releases/tag/pixelos-17.2-20261220) 下载全部 11 个文件并放入同一目录：

| 文件名 | 大小 | 刷入分区 | 说明 |
| --- | ---: | --- | --- |
| `vbmeta_disabled.img` | 4 KB | `vbmeta`, `vbmeta_system`, `vbmeta_vendor` | 纯净 AOSP 空 AVB 镜像 (`flags=3`) |
| `boot.img` | 20 MB | `boot` | 自编译 GKI 内核 (`6.12.92-android16-6`) |
| `init_boot.img` | 2.5 MB | `init_boot` | header v4，`Coolpad`/`CPDAY11` 标识 + `snapuserd` |
| `vendor_boot.img` | 26 MB | `vendor_boot` | 120Hz 原厂驱动模块 + PixelOS 17 Recovery + `fastbootd` |
| `system.img` | 790 MB | `system` | PixelOS 17 系统分区（EROFS） |
| `system_ext.img` | 309 MB | `system_ext` | 扩展系统分区，含 MTK IMS 兼容层与原生 eUICC |
| `product.img` | 1.89 GB | `product` | 产品与 Google 应用分区（EROFS） |
| `system_dlkm.img` | 8.4 MB | `system_dlkm` | 与内核配套的 111 个 GKI 内核模块 |
| `flash_pixelos.sh` | — | — | Linux / macOS 一键刷入脚本 |
| `flash_pixelos.bat` | — | — | Windows 一键刷入脚本 |
| `SHA256SUMS.txt` | — | — | 全部 8 个 `.img` 文件的 SHA-256 校验值 |

> 提示：由于 GitHub Release 单文件上限为 2 GiB，本包提供独立分区镜像（每个均 < 2 GiB），通过 `fastboot` + `fastbootd` 刷入，同时也避免分发原厂 `vendor` 二进制镜像。

### 校验文件完整性

- **Linux**：
  ```bash
  sha256sum -c SHA256SUMS.txt
  ```
- **macOS**：
  ```bash
  shasum -a 256 -c SHA256SUMS.txt
  ```
- **Windows (PowerShell)**：
  ```powershell
  Get-Content .\SHA256SUMS.txt | ForEach-Object {
      $expected, $file = $_ -split '\s+', 2
      $actual = (Get-FileHash ".\$file" -Algorithm SHA256).Hash.ToLower()
      if ($actual -eq $expected) { "OK: $file" } else { "FAILED: $file" }
  }
  ```

---

## 3. 方式一：一键脚本刷入（推荐）

脚本会自动检测当前活跃槽位（`a` 或 `b`，不会强制切槽，避免通过原厂 OTA 升级过的设备丢失匹配的 `vendor_b`），并在刷完底层分区后重启进入 PixelOS 17 `fastbootd` 按先缩后扩顺序刷入动态分区。

1. 将上述全部 11 个文件放到同一目录，打开终端进入该目录。
2. 手机开启 USB 调试后重启进入 Bootloader Fastboot：
   ```bash
   adb reboot bootloader
   ```
   （或关机后按住电源键 + 音量下键进入 Fastboot 模式）
3. 执行对应系统的脚本：

   - **Linux / macOS**：
     ```bash
     chmod +x flash_pixelos.sh
     # 首次从原厂刷入（会提示输入 YES 确认清空用户数据）：
     ./flash_pixelos.sh --clean

     # 已在 PixelOS 17.2 上覆盖更新（保留用户数据）：
     ./flash_pixelos.sh --dirty
     ```
     （如需跳过 SHA-256 校验可加 `--skip-verify`；`--clean` 可加 `--yes` 跳过确认提示。）

   - **Windows**：
     ```bat
     REM 首次从原厂刷入（会提示输入 YES 确认清空用户数据）：
     flash_pixelos.bat clean

     REM 已在 PixelOS 17.2 上覆盖更新（保留用户数据）：
     flash_pixelos.bat dirty
     ```

脚本完成后设备会自动重启进入 PixelOS 17.2（首次开机约 1～2 分钟，请耐心等待）。

---

## 4. 方式二：手动分步刷入

### 阶段 A — Bootloader `fastboot`

先查询当前活跃槽位：

```bash
fastboot getvar current-slot
```

假设输出为 `current-slot: a`（若为 `b`，将下面所有 `_a` 替换为 `_b`；切勿强制 `set_active` 到空槽）：

```bash
fastboot --disable-verity --disable-verification flash vbmeta_a vbmeta_disabled.img
fastboot --disable-verity --disable-verification flash vbmeta_system_a vbmeta_disabled.img
fastboot --disable-verity --disable-verification flash vbmeta_vendor_a vbmeta_disabled.img
fastboot flash boot_a boot.img
fastboot flash init_boot_a init_boot.img
fastboot flash vendor_boot_a vendor_boot.img
```

然后重启进入刚刚刷入的 PixelOS 17 用户态 `fastbootd`：

```bash
fastboot reboot fastboot
```

### 阶段 B — Userspace `fastbootd`

先确认设备已进入用户态 `fastbootd`：

```bash
fastboot getvar is-userspace
```

必须返回 `is-userspace: yes` 才继续。**按先缩后扩顺序**刷入逻辑分区（原厂 `system` 约 2.63 GB → 790 MB，`system_ext` 约 585 MB → 309 MB，腾出空间后再刷入变大的 `product` 1.89 GB）：

```bash
fastboot flash system_a system.img
fastboot flash system_ext_a system_ext.img
fastboot flash product_a product.img
fastboot flash system_dlkm_a system_dlkm.img
```

> **绝对不要**刷写或删除当前活跃槽的 `vendor`、`vendor_dlkm`、`odm_dlkm` 分区。

### 阶段 C — 清空数据（仅首次）并重启

- **首次从原厂系统刷入（必做）**：
  ```bash
  fastboot -w
  ```
  （或者进入 PixelOS Recovery 后选择 **Factory reset → Format data/factory reset**）
- **同系 PixelOS 17.2 覆盖更新（脏刷保留数据）**：**跳过 `fastboot -w`**。

最后重启进入系统：

```bash
fastboot reboot
```

---

## 5. 系统特性与使用说明

- **平板模式与屏幕**：默认 `240dpi` 平板布局，原生支持 60 / 90 / 120Hz 刷新率，内置基于实测数据校准的自动亮度曲线与 `power_profile.xml`（2946 mAh、6×A55 + 2×A76）。已适配顶部居中挖孔与 `AppHandle` 胶囊位置。
- **可移动 eSIM（eUICC）**：已集成无桌面图标的原生 `OpenEUICC` 服务，并修复了单 eUICC 卡槽下的 Profile 切换逻辑。插入可移动 eSIM 卡后，直接打开 **设置 → 网络和互联网 → SIM 卡** 即可下载、启用、切换 eSIM Profile，无需额外安装第三方管理 App。
- **VoLTE / VoWiFi (IMS)**：已内置干净自包含的原厂 MTK `ImsService` 及 Android 17 兼容层，SELinux `Enforcing` 模式下稳定运行（`com.mediatek.ims` 零崩溃、零 `avc: denied`）。
- **PixelOS 17 Recovery 与 OTA 更新**：
  - `vendor_boot.img` 已集成干净的 PixelOS 17 Recovery（支持 `fastbootd` 与 `adb sideload`）。
  - 系统内置 PixelOS `Updater`，已指向 [cpday11-dev/ota](https://github.com/cpday11-dev/ota)。**说明**：本次 `pixelos-17.2-20261220` 为 Fastboot 分区镜像首发包，不包含 `payload.bin` A/B OTA ZIP，因此 `cpday11.json` 暂时保持 `[]`（应用内更新显示“已是最新版本”属正常现象）；后续发布正式 `payload.bin` OTA 包后将自动启用应用内更新。

---

## 6. 常见问题与救砖回退

### Q1: `fastboot reboot fastboot` 后 Windows 找不到设备
- 打开 **设备管理器**，找到带黄色感叹号的 Android 设备 → 右键 **更新驱动程序** → **浏览我的电脑以查找驱动程序** → **让我从计算机上的可用驱动程序列表中选取** → 选择 **Android Device → Android Bootloader Interface**（Google USB Driver）。

### Q2: 提示 `Not enough space to resize partition`
- 在 `fastbootd` 中先执行 `fastboot getvar current-slot` 确认活跃槽（如为 `a`）。
- **仅删除非活跃槽**上的残留逻辑分区（以下以活跃槽 `a` 为例，切勿删除当前活跃槽的 `vendor` / `vendor_dlkm` / `odm_dlkm`）：
  ```bash
  fastboot delete-logical-partition system_b
  fastboot delete-logical-partition system_ext_b
  fastboot delete-logical-partition product_b
  fastboot delete-logical-partition system_dlkm_b
  ```
- 然后重新执行阶段 B 刷入命令。

### Q3: 提示 `snapshot-update` 正在进行，无法刷写逻辑分区
- 在 `fastbootd` 中取消挂起的 Virtual A/B 快照状态：
  ```bash
  fastboot snapshot-update cancel
  ```

### Q4: 刷入后无限重启（Bootloop）
- 确认首次从原厂刷入时已执行 `fastboot -w`（或在 Recovery 中恢复出厂设置）。
- 确认 `vbmeta`、`vbmeta_system`、`vbmeta_vendor` 三个分区均已使用 `--disable-verity --disable-verification` 刷入。
- 确认设备底包为原厂 Android 16 (`BP2A.250605.031.A3`)，与 `KMI_GENERATION=6` 匹配。
- 确认 `SHA256SUMS.txt` 校验全部通过。

### Q5: 如何回退到原厂 Android 16
1. 进入 Bootloader Fastboot 模式。
2. 刷回你备份或原厂线刷包中的 `vbmeta`、`vbmeta_system`、`vbmeta_vendor`、`boot`、`init_boot`、`vendor_boot` 及原厂 `super.img`（注意：如使用 MTK 原厂 `fastboot` 刷写 sparse `super`，请确保镜像由 `/usr/bin/lpmake --sparse` 或原厂工具生成，避免部分工具生成的尾部 `DONT_CARE` 块触发 `sparse image write failure`）。
3. 执行 `fastboot -w` 清空数据后 `fastboot reboot`。
