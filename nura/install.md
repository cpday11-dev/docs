# Nura Duranium (主线 Linux 7.4 / Plasma Mobile) 刷入与使用指南 — Coolpad CPDAY11

本文档介绍如何将 **Coolpad CPDAY11 (`MT6789`)** 从原厂 Android / PixelOS 首次线刷至 **Nura Duranium（不可变 postmarketOS / 主线 Linux 7.4）**，以及后续通过 **Discover（发现） / `updatectl`** 进行 A/B OTA 在线升级。

- **当前版本**：`20261226.0303`（`edge` / `plasma-mobile`，**Type-C 双角色 OTG 主机与 5V/1.2A VBUS 切换、UPM6922 充电健康/故障上报修复、MT6789 CONNSYS GPS `opengps-mtk r2` 协议与 RF/PLL 调优修复、Plasma Mobile 冷启动 0 崩溃 + `vvmd` 去重 + PowerDevil 零 DDC 延迟、KDE Discover `6.8.4-r1` 自动/手动 R2 OTA 更新检测、双卡 VoLTE/IMS/eSIM、硬件视频编解码 `mt6789-vdec`/`mt6789-venc`、Vulkan 1.4 CTS 100% 通过、前后双摄与默认 EDK2 UEFI 引导**）
- **主线内核与核心包**：Linux `7.4.0`（`linux-postmarketos-mediatek-g99 7.4-r14`、`device-coolpad-cpday11 1-r36`、`postmarketos-ui-plasma-mobile 6-r13`、`opengps-mtk 0_git20261110-r2`、`modemmanager 1.25.95_git20261117-r8`、`discover 6.8.4-r1`）
- **引导架构**：魔改 KVM `lk.img` 链式引导 **EDK2 / Project Mu（Silicium UEFI）** → `systemd-boot` → UKI，搭配 9.00 GiB `super` 内嵌 4K 扇区 GPT（512 MiB ESP + A/B 双槽只读 EROFS `/usr` + `dm-verity` 完整性校验）+ `userdata` 独立裸 LUKS2 加密可变卷（按设备实际存储容量自动铺满）
- **首刷线刷包（含魔改 KVM `lk.img` 与 EDK2 UEFI）**：`nura-duranium-cpday11-20261226.0303-first-flash.zip`（`1,554,307,524` 字节 / `1.45 GiB`）
- **首刷包 SHA-256**：`b2878695021438b7abbab41051fee7da5390be5b5ed38cd1864c743d81d5292d`
- **Cloudflare R2 直链**：[nura-duranium-cpday11-20261226.0303-first-flash.zip](https://cpday11-ota.hcgstudio.com/nura/duranium/releases/nura-duranium-cpday11-20261226.0303-first-flash.zip)（[`.sha256`](https://cpday11-ota.hcgstudio.com/nura/duranium/releases/nura-duranium-cpday11-20261226.0303-first-flash.zip.sha256)）
- **GitHub Release**：[nura-duranium-20261226.0303](https://github.com/cpday11-dev/ota/releases/tag/nura-duranium-20261226.0303)
- **在线 OTA 源（`systemd-sysupdate`）**：`https://cpday11-ota.hcgstudio.com/nura/duranium/coolpad-cpday11/edge/immutable/plasma-mobile/`（[`latest.json`](https://cpday11-ota.hcgstudio.com/nura/duranium/coolpad-cpday11/edge/immutable/plasma-mobile/latest.json) / [`metainfo.xml`](https://cpday11-ota.hcgstudio.com/nura/duranium/coolpad-cpday11/edge/immutable/plasma-mobile/eco.nura.duranium.cpday11.metainfo.xml)，`usrhash=117722927421341adf92e7f64f46e136b6acc4ec832ac8662b75dec7a4b5beba`，Ed25519 GPG 签名密钥指纹 `E5DA5799A2A1357510EEDEAAFB6140FAD5760500`）
- **从零编译指南**：[build.md](build.md)

---

## 1. 硬件与功能支持状态

| 子系统 / 功能 | 状态 | 说明 |
| --- | :---: | --- |
| 根文件系统 | 🟢 | 不可变只读 EROFS `/usr`（`dm-verity`）+ `userdata` 裸 LUKS2 加密 ext4，支持 A/B 原子 OTA |
| Wi-Fi | 🟢 | 主线树内 `mtk-connsys` + `mtk-connsys-wifi`（`mac80211`，2.4 GHz & 5 GHz HT40 WPA2/WPA3，实测 5 GHz 66.7 Mbps，自动读取每台设备只读 `nvdata` 射频校准） |
| 蓝牙 | 🟢 | 主线树内 `btmtk_stp`（原生 BlueZ Classic + BLE 5.0，自动读取每台设备只读 `nvdata` 出厂 BD_ADDR） |
| 4G LTE / 双卡 VoLTE & eSIM | 🟢 | 内核 CCCI 6-DLCI CMUX / DPMAIF（`mtk_if_id`）+ `ModemManager r8` 内置 `mtk-ccci` 插件 + 双卡 VoLTE/IMS（`mtk-imsd` / `mtk-imsd-sim2`）+ 可移动 eUICC 管理（`mtk-euicc-atd` + `cpday11-esim` / `lpac`）+ 自动 APN（`cpday11-apn-autoprov`） |
| 音频 | 🟢 | MT6789 AFE + MT6366 + AW88394 功放（外放/听筒/麦克风/通话音频 + ALSA UCM2 & PipeWire） |
| 显示 | 🟢 | MT6789 DRM/DSI + `IL79505A` 720×1158 面板，支持 60 / 90 / 120Hz、背光调光与触控 |
| GPU | 🟢 | ARM Mali-G57 MC2（`Panfrost` OpenGL ES 硬件加速，流畅驱动 KWin Wayland） |
| Vulkan | 🟢 | Mesa `PanVK` Valhall v9 JM 独立 Vulkan 1.4 ICD（`mesa-vulkan-panfrost r7` + 同步容器用 Ubuntu 24.04 glibc 版 + 内核 `VM_BIND` v1.8 与 `MFG_TIMESTAMP`），**实机 Khronos Vulkan CTS `1.4.7.2` 有效通过率 100.00%（0 Fail / 0 GPU 缺页）**，详见下方 [1.1 节](#11-vulkan-14-cts-与-vkpeak-实机验证) |
| RTC | 🟢 | MT6358 PMIC 硬件实时时钟 |
| 电池与 USB-C OTG | 🟢 | `UPM6922` (`bq256xx`) 充电管理（已修复故障/健康状态上报并新增 5V/1.2A `upm6922-otg-vbus` 升压）+ `UPM7610` USB-C + `MUSB` 双角色 OTG 主机/设备切换（已实机验证 YubiKey 5 插拔循环并恢复 USB NCM 与充电）+ `MT6358 FGADC` 电量计 |
| 温控 | 🟢 | MT6789 LVTS + MT6358 PMIC eFuse 热区传感器 |
| 深度待机 | 🟢 | PSCI `s2idle` 协同 ATF BL31 / SPM 低功耗挂起与唤醒；连接 USB 时由 `cpday11-usb-awake` 自动保持唤醒防休眠 |
| 传感器 | 🟢 | MT6789 SCP RV55 SensorHub IIO 驱动（加速度计、陀螺仪、光感、距感等） |
| 手电筒 | 🟢 | 闪光灯 LED 节点支持，可在 Plasma Mobile 快捷面板开关 |
| KVM 虚拟化 | 🟢 | 配套魔改 `lk.img`（保留 EL2 Hypervisor 入口）+ GICv3/EL2 虚拟定时器，支持原生 `/dev/kvm` VHE 硬件虚拟化 |
| GPS | 🟢 | 主线树内 `mtk-connsys-gps`（`/dev/stpgps` + `VCN28` 2.8V + `GPIO25` 外置 LNA）+ `opengps-mtk r2`（修复 `FE10` 符号位与实测 `tref`、完整 MT6789 `FE08` RF/PLL 调优且 `u16[51]=1` 保持 Wi-Fi 0% 丢包与蓝牙共存、66 分片 `FE0C`、`FE01`/`FE02` 32 位 Z-count、`FE03`/`FE04` 协议长度、离线 BRDC 星历缓存回退与冷启动选星排序）+ Geoclue NMEA socket（`/run/opengps/nmea.sock`）；室内 RF/捕获与并发共存已验证，户外开阔天空 3D 锁星（TTFF）待室外实测 |
| 桌面与 OTA 更新 | 🟢 | Plasma Mobile（`postmarketos-ui-plasma-mobile 6-r13` + `device-coolpad-cpday11 1-r36`：冷启动 0 崩溃、0 失败单元，消除 X11 代理 10 次崩溃与 `vvmd` 重复自启冲突，设置 `POWERDEVIL_NO_DDCUTIL=1` 消除 ~3.1s DDC/CI I2C 探测延迟）+ **KDE Discover（`6.8.4-r1`）** 完整 `systemd-sysupdate` 进度/刷新按钮与 `SystemdSysupdateNotifier` 开机自动后台更新检测（已实机验证 R2 OTA 自动与手动检测及升级） |
| 摄像头 | 🟢 | 后置 `SC5000CS`（4096×3072）+ `GT9772` 自动对焦 / 前置 `OV8856`（3280×2464），MT6789 `SENINF`/`CAMSV` + `libcamera` Panfrost GPU SoftISP（`plasma-camera` 前后双摄已实机验证） |
| 视频硬编解码 | 🟢 | 主线树内 V4L2 M2M 硬件解码 `mt6789-vdec`（`/dev/video3`，H.264 / HEVC / VP9 / VP8，支持零拷贝 DMA-BUF 导出与 Firefox `V4L2_SUPPORTED=TRUE` 硬解）+ 硬件编码 `mt6789-venc`（`/dev/video2`，H.264 / HEVC / VP8，720p H.264/HEVC 编解码环回实测 >100 fps，1080p VP9 50.9 fps） |

### 1.1 Vulkan 1.4 CTS 与 `vkpeak` 实机验证

测试环境：Coolpad CPDAY11（Mali-G57 MC2 @ 1.10 GHz），Nura Duranium `20261225.0148`（Linux `7.4.0` + 预装 `/usr/lib/libvulkan_panfrost.so`，`mesa-vulkan-panfrost 999927.0.0_git20261216-r7`，Vulkan API `1.4.370`，无任何环境变量覆盖），测试套件为 **Khronos Vulkan CTS `1.4.7.2`**：

| 测试集 | 用例总数 | 通过 (`Pass`) | 不支持 (`NotSupported`) | 失败 / 崩溃 (`Fail`/`Crash`) | 有效通过率（不含 `NotSupported`） |
| --- | :---: | :---: | :---: | :---: | :---: |
| **CTS Pass 1**（13 个核心特性大类，`cts_new_features.txt`） | 5,576 | **3,488** | 2,088 | **0** | **100.00%**（修复前 `94.35%`） |
| **CTS Pass 2**（34 个全覆盖抽样大类，`cts_broad_sample.txt`） | 6,190 | **2,298** | 3,892 | **0** | **100.00%**（修复前 `95.21%`） |
| **Arm Mali Waiver #4936 专项全集**（`waivers.xml` 全部 `MIRRORED_REPEAT` + 大偏移用例） | 504 | **504** | 0 | **0** | **100.00%**（已通过 NIR 软件绕过硬件勘误） |
| **自研 Vulkan 1.4 回归集**（`vk_full_test` 43 + `vk_test_r2` 9 + `vk_test_r3` 18，非 root 与 root 双跑） | 70 | **70** | 0 | **0** | **100.00%**（内核 `dmesg` GPU 缺页 `0`） |

> **说明**：
> - `NotSupported` 表示 Mali-G57 Valhall v9 硬件本身不具备的可选特性/扩展/格式（如光线追踪、FP64 等），属于标准跳过项；在所有受支持用例中均达到 **100.00% 通过、0 豁免（Waived）、0 GPU 硬件缺页**。
> - 针对 Arm Mali Valhall v9 硅片硬件勘误（Khronos CTS Waiver #4936：`MIRRORED_REPEAT` 采样器配合 `|offset| >= mip_extent` 偏移），驱动内置了零常驻开销的 NIR 软件降级绕过，使 504 项受影响用例无需豁免即可 100% 实机通过。
> - 同期同步编译了 Ubuntu 24.04 glibc 版 `/usr/lib/nura-glibc-vulkan/libvulkan_panfrost.so`（`GLIBC <= 2.38`），供 `nura-tricks` 内的 Steam / DXVK 及容器化应用直接使用。
> - `panvk` 目前仍为开源社区驱动（尚未向 Khronos 提交官方认证，运行时会打印上游测试提示）。

**`vkpeak` 实机峰值算力与带宽（Mali-G57 MC2 @ 1.10 GHz，PanVK `r7`）**：

| 基准项 | 实测成绩 | 硬件理论峰值利用率 |
| --- | :---: | :---: |
| `fp32-scalar` / `fp32-vec4` | **70.27** / **67.75 GFLOPS** | **99.8%**（理论 `70.40 GFLOPS`） |
| `fp16-scalar` / `fp16-vec4` | **69.95** / **138.11 GFLOPS** | **98.1%**（理论 `140.80 GFLOPS`） |
| `int8-dotprod` | **281.36 GIOPS** | **99.9%**（理论 `281.60 GIOPS`） |
| `int32-vec4` / `int16-vec4` | **17.54** / **35.10 GIOPS** | 满载 |
| `copy-h2d` / `copy-d2d` / `copy-h2h` / `copy-d2h` | **6.45** / **6.27** / **5.22** / **1.34 GB/s** | 共享 LPDDR4X 内存带宽 |

---

## 2. 首次从 Android / PixelOS 线刷至 Nura Duranium

> **警告**：首次从 Android 线刷 Nura Duranium 会覆盖 `lk_a`/`lk_b`、`vbmeta*`、`boot`、`vendor_boot`、`dtbo`、`init_boot`、`super`，并**清空 `userdata` 分区**。刷入前请务必备份手机中的个人数据！

### 2.1 刷前准备

1. 确认 Bootloader 已解锁（`fastboot getvar unlocked` 返回 `yes`）。
2. 安装最新 [Android SDK Platform-Tools](https://developer.android.com/tools/releases/platform-tools)（`fastboot` ≥ r35）。
3. 下载首刷压缩包并校验 SHA-256：
   - R2 直链：[nura-duranium-cpday11-20261226.0303-first-flash.zip](https://cpday11-ota.hcgstudio.com/nura/duranium/releases/nura-duranium-cpday11-20261226.0303-first-flash.zip)（[`.sha256`](https://cpday11-ota.hcgstudio.com/nura/duranium/releases/nura-duranium-cpday11-20261226.0303-first-flash.zip.sha256)）
   - GitHub Release：[nura-duranium-20261226.0303](https://github.com/cpday11-dev/ota/releases/tag/nura-duranium-20261226.0303)

压缩包内包含全部必需镜像与跨平台脚本：

| 文件名 | 说明 |
| --- | --- |
| `lk.img` | **魔改 KVM 版 MediaTek LK**（仅 4 字节 EL2 `hyp_unmap -> ret` 补丁，保留 EL2 以启用 `/dev/kvm`，同时刷入 `lk_a` 与 `lk_b`） |
| `boot_edk2.img` | LK 链式引导 **EDK2 / Project Mu（Silicium UEFI）**（Android Boot Header v4，含原生 MT6789 UFS、nested GPT 自动识别与 `systemd-boot` 引导） |
| `vendor_boot_edk2.img` | 配套主线 DTB（无填充 DT table 头，供 LK 注入动态 `mblock`/`videolfb`/CONNSYS/Modem 内存节点） |
| `dtbo.img` / `init_boot.img` | 空 Overlay / 空 Header v4 Ramdisk，避免原厂 Android 覆盖主线启动 |
| `vbmeta.img` / `vbmeta_system.img` / `vbmeta_vendor.img` | 关闭 AVB 校验镜像（`flags=3`） |
| `super_duranium.simg` | 适配 MTK fastboot 的稀疏 Duranium 不可变系统镜像（内含 ESP + 只读 `/usr` + `dm-verity` + 空备用槽位 B） |
| `userdata_init.img` | 64 KiB 首启哨兵镜像，首次开机自动在设备端生成独立随机 LUKS2 密钥，并按设备实际 `userdata` 分区容量自适应格式化为 ext4 |
| `flash_nura.sh` / `flash_nura.bat` | Linux/macOS 与 Windows 一键线刷脚本 |
| `SHA256SUMS.txt` / `MANIFEST.txt` | 全部单文件校验和与构建清单 |

### 2.2 执行线刷

1. 解压压缩包并校验文件完整性（Linux / macOS）：
   ```bash
   unzip nura-duranium-cpday11-20261226.0303-first-flash.zip
   cd release_first_flash_20261226.0303
   sha256sum -c SHA256SUMS.txt
   ```
2. 手机进入 Bootloader Fastboot 模式（`adb reboot bootloader` 或关机长按 **电源键 + 音量下键**），连接电脑。
3. 运行一键线刷脚本（确认提示后输入 `YES`）：
   - **Linux / macOS**：
     ```bash
     chmod +x flash_nura.sh
     ./flash_nura.sh
     ```
   - **Windows**：双击或命令行运行 `flash_nura.bat`。

脚本会自动识别当前活跃槽位（`_a` 或 `_b`），依次刷入 `lk_a`/`lk_b`、`vbmeta*`、EDK2 UEFI（`boot_edk2.img` + `vendor_boot_edk2.img`）、空 `dtbo`/`init_boot`、`super_duranium.simg` 与 `userdata_init.img`，完成后自动重启进入 Nura Duranium。

---

## 3. 首次启动：中文 OOBE 与 Nura Tricks

1. **首次初始化**：开机引导进入主线内核后，initrd 会在约 5 秒内自动为当前设备生成独立的 LUKS2 加密卷，并按设备实际 `userdata` 容量初始化 ext4 根文件系统。
2. **Nura OOBE（自研触屏开机引导）**：
   - 支持 **简体中文 / 繁體中文 / English** 实时切换，自带触屏软键盘（也支持 USB 外接键盘）；
   - 按向导设置系统语言、用户名与登录密码；
   - 可选设置 **LUKS2 磁盘加密解锁密码**（也可跳过保持无密码自动解锁）；
   - 可直接勾选 **容器内部默认使用清华大学 TUNA 国内源**。
   - 提交后自动应用系统与 Plasma Mobile 中文环境（选择中文时自动在 `plasma-keyboard` 中同时启用中文与英文输入法）并进入桌面。
3. **Nura Tricks（应用与容器工具）**：
   - 由于 Duranium 的 `/usr` 根文件系统为不可变只读分区，宿主机不再修改 APK 源；
   - 在桌面的 **Nura Tricks** 中，提供 **「容器内部使用国内源（清华 TUNA）」** 开关（无需 root 密码即可一键切换，自动同步 Distrobox / Podman 内的 Ubuntu APT 镜像源）；
   - 同时支持一键安装/管理容器化 AI 应用（Antigravity、ChatGPT、DSH Desktop）与原生 ARM64 Steam。

---

## 4. 在线系统更新（A/B OTA）

Nura Duranium 使用原生 `systemd-sysupdate` 机制实现无缝 A/B 原子升级：更新包自动下载、校验 GPG 签名（`/usr/lib/systemd/import-pubring.pgp` 与 `/etc/systemd/import-pubring.pgp`）并写入非活跃槽位，**不会修改用户数据**，重启失败可自动回退旧版本。

- **图形前端（推荐）**：打开桌面上的 **Discover（发现）→ 更新**（`discover 6.8.4-r1` 已修复 `SystemdSysupdateBackend` 更新检查进度与移动端刷新按钮，并新增 `SystemdSysupdateNotifier` 后台插件），开机约 20 秒后会自动静默检查远端签名更新并在有新版本时推送通知；手动点按刷新检测到新版本后点击更新，完成后重启生效。
- **命令行前端**：
  ```bash
  # 检查可用更新
  updatectl check
  # 查看当前与可用版本
  updatectl list
  # 下载、验签并写入备用槽位
  sudo updatectl update
  # 重启切换到新槽位
  sudo reboot
  ```

---

## 5. 实用提示与回退 Android

- **进入 EDK2 UEFI 菜单 / Fastboot**：开机出现 Project Renegade Logo 时按 **侧边快捷键（GPIO43，对应 Esc）** 或 **音量上/下键 + 电源键** 可进入 UEFI 菜单（支持 UEFI Shell 与一键重启进入 Fastboot）。
- **USB 网络与 SSH**：插入电脑后手机会通过 USB NCM 暴露 `172.16.42.1`，可直接使用 OOBE 创建的账号 `ssh <用户名>@172.16.42.1`。
- **回退到 PixelOS 17.2 或原厂 Android 16**：
  1. 进入 Bootloader Fastboot（在系统内执行 `sudo reboot bootloader`，或在关机状态下按住 **电源键 + 音量下键**）；
  2. 按 [PixelOS 刷入指南](../pixelos/install.md) 刷入 PixelOS Recovery 并 `adb sideload` 完整包（或刷回原厂 `boot`、`init_boot`、`vendor_boot`、`dtbo`、`vbmeta*` 与原厂 `super.img` 后 `fastboot -w`）；
  3. 魔改 KVM `lk.img` 仅取消了跳转内核前的 EL2 卸载调用，如需彻底还原也可在 Fastboot 中刷回原厂 `lk_a.img` 至 `lk_a`/`lk_b`。
