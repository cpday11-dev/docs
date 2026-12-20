# Coolpad CPDAY11 (`MT6789`) 文档与刷入指南

本仓库是 **Coolpad CPDAY11** 第三方 ROM 多系统文档中心，统一存放设备说明、各 ROM 刷入指南及辅助刷机脚本。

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
| **底包要求** | 原厂 Android 16 (`BP2A.250605.031.A3`) |
| **内核 KMI ABI** | `6.12.x-android16-6` (`KMI_GENERATION=6`) |

## 可用 ROM 索引

| ROM | Android 版本 | 刷入指南 | Release 下载 | 设备树 |
| --- | --- | --- | --- | --- |
| **PixelOS 17.2** | Android 17 QPR2 (SDK 37) | [pixelos/install.md](pixelos/install.md) | [pixelos-17.2-20261220](https://github.com/cpday11-dev/ota/releases/tag/pixelos-17.2-20261220) | [pixelos-17-qpr2](https://github.com/cpday11-dev/android_device_coolpad_cpday11/tree/pixelos-17-qpr2) |

> 后续新增其他 ROM 移植（如 LineageOS 等）时，将按独立目录扩展（例如 `lineageos/install.md`）。

## 组织仓库一览

| 仓库 | 用途 |
| --- | --- |
| [cpday11-dev/ota](https://github.com/cpday11-dev/ota) | 多 ROM OTA 元数据（`main` 分支按 ROM 分命名空间）与 Release 镜像发布 |
| [cpday11-dev/docs](https://github.com/cpday11-dev/docs) | 多 ROM 刷入指南、常见问题与辅助刷机脚本（本仓库） |
| [cpday11-dev/android_device_coolpad_cpday11](https://github.com/cpday11-dev/android_device_coolpad_cpday11) | 纯源码设备树（每 ROM 一个分支）+ `patches/` + `scripts/` |
| [cpday11-dev/proprietary_vendor_coolpad_cpday11](https://github.com/cpday11-dev/proprietary_vendor_coolpad_cpday11) | ROM 无关通用 Vendor 树（`android-17` 分支） |
| [cpday11-dev/local_manifests](https://github.com/cpday11-dev/local_manifests) | 多 ROM 编译 manifest（每 ROM 一个 XML） |

## 刷前通用前提

1. **已解锁 Bootloader**（`fastboot getvar unlocked` 返回 `yes`）。
2. **底包版本匹配**：必须基于原厂 Android 16 (`BP2A.250605.031.A3`)，第三方 ROM 会直接复用原厂 `vendor` / `vendor_dlkm` / `odm_dlkm` 及底层固件，依赖 `KMI_GENERATION=6` ABI。
3. **工具环境**：最新 [Android SDK Platform-Tools](https://developer.android.com/tools/releases/platform-tools)（`adb` / `fastboot` ≥ r35）。Windows 用户需安装 MediaTek / Google USB 驱动，确保 Bootloader `fastboot` 与用户态 `fastbootd` 均可识别设备。

## 免责声明

刷机存在风险，操作前请务必备份个人重要数据。使用本组织发布的镜像与脚本即表示您自行承担相关风险。
