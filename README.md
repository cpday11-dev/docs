# Coolpad CPDAY11 (`MT6789`) 文档与刷入指南

本仓库是 **Coolpad CPDAY11** 第三方 ROM 多系统文档中心，统一存放设备说明、刷入指南、从头编译指南及辅助脚本。

## 设备硬件规格

| 项目 | 规格 |
| --- | --- |
| **机型 / 代号** | Coolpad CPDAY11 (`cpday11`) |
| **SoC** | MediaTek MT6789V/CD (6× Cortex-A55 + 2× Cortex-A76) |
| **架构** | 64-bit only (`arm64-v8a`) |
| **内存** | 12 GB RAM |
| **屏幕** | 720 × 1158 IPS LCD (`IL79505A`), 60 / 90 / 120Hz |
| **电池** | 2946 mAh (设计容量) |
| **SIM / eSIM** | 双卡双待 (DSDS) + 可移动 eUICC 原生管理支持 |
| **分区架构** | Virtual A/B (`super` 动态分区，约 9.0 GiB) |
| **底包基线** | 原厂 Android 16 (`BP2A.250605.031.A3`) |
| **内核 KMI ABI** | `6.12.92-android16-6` (`KMI_GENERATION=6`) |

## 可用 ROM 与指南

| ROM | Android 版本 | 刷入指南 | 编译指南 | Release 下载 |
| --- | --- | --- | --- | --- |
| **PixelOS 17.2** | Android 17 QPR2 (SDK 37) | [pixelos/install.md](pixelos/install.md) | [build.md](build.md) | [pixelos-17.2-20261220](https://github.com/cpday11-dev/ota/releases/tag/pixelos-17.2-20261220) |

> 后续新增其他 ROM 移植（如 LineageOS 等）时，将按独立目录扩展（例如 `lineageos/install.md`）。

## 组织全部 7 个仓库一览

| 仓库 | 分支 | 用途 |
| --- | --- | --- |
| [cpday11-dev/kernel_manifest](https://github.com/cpday11-dev/kernel_manifest) | `android16-6.12-kmi6` | 锁定 `KMI_GENERATION=6` 的 AOSP Kleaf 内核源码 Manifest + ABI 门禁脚本 |
| [cpday11-dev/android_device_coolpad_cpday11-kernel](https://github.com/cpday11-dev/android_device_coolpad_cpday11-kernel) | `android16-6.12-kmi6` | 编译好的 GKI 6.12 `Image`、111 `system_dlkm` `.ko`、174 `vendor_ramdisk` `.ko`、`dtb`、`dtbo.img` |
| [cpday11-dev/android_device_coolpad_cpday11](https://github.com/cpday11-dev/android_device_coolpad_cpday11) | `pixelos-17-qpr2` | 纯源码设备树（每 ROM 一个分支）+ `patches/` |
| [cpday11-dev/proprietary_vendor_coolpad_cpday11](https://github.com/cpday11-dev/proprietary_vendor_coolpad_cpday11) | `android-17` | ROM 无关通用 Vendor 仓（MTK IMS、Recovery HAL、`202504` SELinux CIL、分片 `vendor.img` + `dlkm`） |
| [cpday11-dev/local_manifests](https://github.com/cpday11-dev/local_manifests) | `main` | 多 ROM 编译 Manifest（`pixelos-17-qpr2.xml` 等） |
| [cpday11-dev/ota](https://github.com/cpday11-dev/ota) | `main` | 多 ROM OTA 元数据与完整 Release 包发布 |
| [cpday11-dev/docs](https://github.com/cpday11-dev/docs) | `main` | 多 ROM 刷入指南、从零编译指南与辅助脚本（本仓库） |

## 刷前通用前提

1. **已解锁 Bootloader**（`fastboot getvar unlocked` 返回 `yes`）。
2. **工具环境**：最新 [Android SDK Platform-Tools](https://developer.android.com/tools/releases/platform-tools)（`adb` / `fastboot` ≥ r35）。Windows 用户需安装 MediaTek / Google USB 驱动，确保 `fastboot`、`fastbootd` 与 Recovery `adb sideload` 均可识别设备。

## 免责声明

刷机存在风险，操作前请务必备份个人重要数据。使用本组织发布的镜像、源码与脚本即表示您自行承担相关风险。
