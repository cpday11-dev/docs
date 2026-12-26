# Coolpad CPDAY11 (`MT6789`) 文档与刷入指南

本仓库是 **Coolpad CPDAY11** 第三方系统多形态文档中心，统一维护 **Android（PixelOS 17.2）** 与 **主线 Linux（Nura Duranium / postmarketOS）** 的设备说明、刷入指南、从零编译指南及辅助脚本。

## 设备硬件规格

| 项目 | 规格 |
| --- | --- |
| **机型 / 代号** | Coolpad CPDAY11 (`cpday11`) |
| **SoC** | MediaTek MT6789V/CD / Helio G99 (6× Cortex-A55 + 2× Cortex-A76) |
| **架构** | 64-bit only (`aarch64` / `arm64-v8a`) |
| **内存 / 存储** | 12 GB RAM / UFS（`4096` 字节逻辑扇区，不同存储容量版本均自适应） |
| **屏幕** | 720 × 1158 IPS LCD (`IL79505A`), 60 / 90 / 120Hz |
| **GPU** | ARM Mali-G57 MC2（`Panfrost` OpenGL ES + `PanVK` Vulkan 1.4，实机 CTS `1.4.7.2` 有效通过率 100%） |
| **电池** | 2946 mAh (设计容量) |
| **SIM / eSIM** | 双卡双待 (DSDS) + 可移动 eUICC 原生管理支持 |
| **分区架构** | Virtual A/B (`super` 分区，精确 `9.00 GiB` = `9,663,676,416` 字节) |
| **原厂底包基线** | 原厂 Android 16 (`BP2A.250605.031.A3`) |

## 可用系统与指南

| 系统 | 内核 / 基线 | 刷入指南 | 编译指南 | Release 下载 |
| --- | --- | --- | --- | --- |
| **Nura Duranium (Plasma Mobile)** | 主线 Linux 7.4（不可变 `/usr` + `dm-verity` + A/B OTA + EDK2 UEFI） | [nura/install.md](nura/install.md) | [nura/build.md](nura/build.md) | [nura-duranium-20261226.0303](https://github.com/cpday11-dev/ota/releases/tag/nura-duranium-20261226.0303) / [R2 直链](https://cpday11-ota.hcgstudio.com/nura/duranium/releases/nura-duranium-cpday11-20261226.0303-first-flash.zip) |
| **PixelOS 17.2** | Android 17 QPR2 (SDK 37) / GKI `6.12.92-android16-6` | [pixelos/install.md](pixelos/install.md) | [build.md](build.md) | [pixelos-17.2-20261220](https://github.com/cpday11-dev/ota/releases/tag/pixelos-17.2-20261220) |

## 组织全部仓库一览

### Nura Duranium（主线 Linux 7.4）仓库

核心内核、GPU、ModemManager 与 Plasma 仓库均保留完整上游 Git 提交历史，`pmaports` 直接拉取 GitHub 归档（零本地内核补丁）：

| 仓库 | 分支 | 用途 |
| --- | --- | --- |
| [cpday11-dev/nura-duranium-build](https://github.com/cpday11-dev/nura-duranium-build) | `main` | 独立的一键工作区初始化、软件包/EDK2 & U-Boot/Duranium 镜像构建、LK KVM 补丁、首刷线刷包打包与 R2 OTA 发布脚本 |
| [cpday11-dev/linux](https://github.com/cpday11-dev/linux) | `cpday11-7.4` | 主线 Linux 7.4 内核（Fork 自 `torvalds/linux`，含全栈树内 MT6789 CONNSYS Wi-Fi/蓝牙/GPS 驱动、V4L2 M2M 硬件视频编解码 `mt6789-vdec`/`mt6789-venc`、Type-C 双角色 OTG 主机与 5V VBUS 供电、`bq256xx`/UPM6922 充电故障修复、CCCI 6-DLCI CMUX + DPMAIF、双摄 SENINF/CAMSV/SC5000CS/OV8856/GT9772、Panfrost `VM_BIND` v1.8、KVM VHE、深度待机支持） |
| [cpday11-dev/edk2-mt6789](https://github.com/cpday11-dev/edk2-mt6789) | `cpday11` | 默认 LK 链式引导 EDK2 / Project Mu UEFI 固件（Fork 自 `Project-Silicium/Mu-Silicium`，保留全部上游 submodule 原始引用，内置 MT6789 UFS、LK FDT 修复、`super` 嵌套 GPT 识别、MT6358 RTC、UEFI Shell 与一键重启 Fastboot） |
| [cpday11-dev/u-boot-mtk-g99](https://github.com/cpday11-dev/u-boot-mtk-g99) | `cpday11-chainload` | LK 链式引导 U-Boot（Fork 自 `mnnoee/u-boot-mtk-g99`，备用引导，默认首刷包已切换至 EDK2 UEFI） |
| [cpday11-dev/mali-panvk](https://github.com/cpday11-dev/mali-panvk) | `cpday11` | Mesa PanVK Vulkan 1.4 驱动（Fork 自 `JimVulkan/mali-panvk`，含 Mali-G57 Valhall v9 JM 修复、Waiver #4936 软件绕过，实机 Vulkan CTS `1.4.7.2` 100% 通过） |
| [cpday11-dev/ModemManager](https://github.com/cpday11-dev/ModemManager) | `cpday11` | 保留完整上游历史的 ModemManager，内置 MediaTek MT6789 CCCI 4G LTE 插件、双卡 VoLTE/eUICC 与 PDN/APN 稳定性修复 |
| [cpday11-dev/plasma-mobile](https://github.com/cpday11-dev/plasma-mobile) | `cpday11-6.8.4` | 保留完整上游历史的 Plasma Mobile（含 Qt 6.12 任务切换器、快捷面板与状态栏修复） |
| [cpday11-dev/plasma-nm](https://github.com/cpday11-dev/plasma-nm) | `cpday11-6.8.4` | 保留完整上游历史的 Plasma NM（含移动 Wi-Fi / 蜂窝数据开关与双接口扫描修复） |
| [cpday11-dev/pmaports](https://github.com/cpday11-dev/pmaports) | `cpday11` | 保留完整上游历史的 Nura / postmarketOS `pmaports`（零本地内核补丁，核心仓直接引用上述 GitHub 仓库，另含 `opengps-mtk` / `discover` 等系统适配包） |
| [cpday11-dev/pmbootstrap](https://github.com/cpday11-dev/pmbootstrap) | `cpday11` | 保留完整上游历史的 Nura `pmbootstrap`（含多行 `provides`/`depends` 解析修复） |
| [cpday11-dev/nura-oobe](https://github.com/cpday11-dev/nura-oobe) | `main` | 自研触屏优先中文/英文开机引导界面（OOBE），支持内置键盘、语言切换、中文自动启用中英双输入法、用户创建、可选 LUKS2 密码与容器国内源预设 |
| [cpday11-dev/nura-tricks](https://github.com/cpday11-dev/nura-tricks) | `main` | 自研 Nura Tricks 实用工具（不可变根文件系统适配：容器内部清华 TUNA 国内源开关、AI 应用容器与原生 ARM64 Steam） |

### Android（PixelOS 17.2）仓库

| 仓库 | 分支 | 用途 |
| --- | --- | --- |
| [cpday11-dev/kernel_manifest](https://github.com/cpday11-dev/kernel_manifest) | `android16-6.12-kmi6` | 锁定 `KMI_GENERATION=6` 的 AOSP Kleaf 内核源码 Manifest + ABI 门禁脚本 |
| [cpday11-dev/android_device_coolpad_cpday11-kernel](https://github.com/cpday11-dev/android_device_coolpad_cpday11-kernel) | `android16-6.12-kmi6` | 编译好的 GKI 6.12 `Image`、111 `system_dlkm` `.ko`、174 `vendor_ramdisk` `.ko`、`dtb`、`dtbo.img` |
| [cpday11-dev/android_device_coolpad_cpday11](https://github.com/cpday11-dev/android_device_coolpad_cpday11) | `pixelos-17-qpr2` | 纯源码设备树（每 ROM 一个分支）+ `patches/` |
| [cpday11-dev/proprietary_vendor_coolpad_cpday11](https://github.com/cpday11-dev/proprietary_vendor_coolpad_cpday11) | `android-17` | ROM 无关通用 Vendor 仓（MTK IMS、Recovery HAL、`202504` SELinux CIL、分片 `vendor.img` + `dlkm`） |
| [cpday11-dev/local_manifests](https://github.com/cpday11-dev/local_manifests) | `main` | 多 ROM 编译 Manifest（`pixelos-17-qpr2.xml` 等） |

### 公共仓库

| 仓库 | 分支 | 用途 |
| --- | --- | --- |
| [cpday11-dev/ota](https://github.com/cpday11-dev/ota) | `main` | 多系统 OTA 元数据、公钥与 Release 包发布索引 |
| [cpday11-dev/docs](https://github.com/cpday11-dev/docs) | `main` | 多系统刷入指南、从零编译指南与辅助脚本（本仓库） |

## 刷前通用前提

1. **已解锁 Bootloader**（`fastboot getvar unlocked` 返回 `yes`）。
2. **工具环境**：最新 [Android SDK Platform-Tools](https://developer.android.com/tools/releases/platform-tools)（`adb` / `fastboot` ≥ r35）。Windows 用户需安装 MediaTek / Google USB 驱动。

## 免责声明

刷机存在风险，操作前请务必备份个人重要数据。使用本组织发布的镜像、源码与脚本即表示您自行承担相关风险。
