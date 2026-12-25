# Nura Duranium (主线 Linux 7.4) 从零编译指南 — Coolpad CPDAY11

本文档说明如何使用独立构建脚本仓库 [cpday11-dev/nura-duranium-build](https://github.com/cpday11-dev/nura-duranium-build) 从干净源码完全复现 Coolpad CPDAY11 的 **Nura Duranium 不可变系统镜像、签名 OTA 分片包与安卓首刷线刷包**。

---

## 1. 宿主机环境要求

推荐在 **x86_64 Linux**（Arch Linux / Ubuntu 24.04+ / Debian 13+）上编译，至少预留 40 GB 可用磁盘空间，并安装以下工具：

- `git`、`python3`、`python3-venv`、`curl`、`zip`、`zstd`、`lz4`、`dtc`、`cpio`、`gzip`
- `clang`、`lld`、`llvm`、`nasm`、`mono`（`mono-devel`）、`nuget`、`aarch64-linux-gnu-gcc`（交叉编译 EDK2 UEFI / U-Boot）
- `qemu-user-static`（`/usr/bin/qemu-aarch64-static`，用于 `apk.static` / `pmbootstrap`）
- `systemd-repart`、`ukify`（`systemd-ukify`）、`mkfs.erofs`（`erofs-utils`）、`dosfstools`、`gdisk`（`sgdisk`）、`cryptsetup`（`veritysetup`）、`gnupg`
- `mkbootimg` / `mkdtboimg`（`android-tools`）
- `podman` 或 `docker`（用于 `build_panvk_glibc.sh` 在缓存的 Ubuntu 24.04 容器中可重复交叉编译容器用 glibc 版 PanVK v9 驱动）

---

## 2. 一键初始化与全量构建

```bash
# 1. 克隆独立构建脚本仓库
git clone https://github.com/cpday11-dev/nura-duranium-build.git
cd nura-duranium-build

# 2. 初始化干净工作区（自动克隆 cpday11-dev/pmbootstrap、pmaports、edk2-mt6789、u-boot-mtk-g99）
./scripts/setup_workspace.sh

# 3. 编译全部 aarch64 软件包（核心仓直接拉取 cpday11-dev GitHub 归档并校验 sha512sums）
#    - linux-postmarketos-mediatek-g99 (cpday11-dev/linux，已内置全栈树内 CONNSYS Wi-Fi/BT/GPS、mt6789-vdec/mt6789-venc 硬件编解码、Type-C OTG/5V VBUS 与 UPM6922 修复、CCCI 6-DLCI CMUX、VM_BIND v1.8 与 GPU 时间戳，零本地补丁、零树外模块)
#    - mesa-vulkan-panfrost (cpday11-dev/mali-panvk，宿主机 musl 版 PanVK Valhall v9 JM / Mali-G57 Vulkan 1.4 驱动)
#    - panvk_glibc_out (build_panvk_glibc.sh 交叉编译的 Ubuntu 24.04 glibc 版 libvulkan_panfrost.so，供 nura-tricks Steam/DXVK 容器使用)
#    - cable-uhid-bridge (caBLE v2 FIDO2/WebAuthn 通行密钥桥接)
#    - discover (6.8.4-r1，含 SystemdSysupdateBackend 进度/刷新修复与 SystemdSysupdateNotifier 后台更新检测插件)
#    - modemmanager (cpday11-dev/ModemManager，内置 mtk-ccci 插件与双卡 VoLTE/eUICC 修复)
#    - nura-oobe (cpday11-dev/nura-oobe)
#    - nura-tricks (cpday11-dev/nura-tricks)
#    - opengps-mtk (0_git20261110-r2，开源 MediaTek CONNSYS GPS 定位引擎，含 MT6789 RF/PLL/协议修复、Wi-Fi/蓝牙共存、离线 BRDC 缓存与 Geoclue NMEA socket 补丁)
#    - plasma-nm (cpday11-dev/plasma-nm)
#    - plasma-mobile (cpday11-dev/plasma-mobile)
#    - postmarketos-ui-plasma-mobile (6-r13，含 Wayland-only X11 代理守卫与 vvmd 去重)
#    - device-coolpad-cpday11 (1-r36，含 PowerDevil POWERDEVIL_NO_DDCUTIL=1、双卡 VoLTE/IMS、eUICC AT 代理、自动 APN 等)
./scripts/build_packages.sh

# 4. 编译默认 EDK2 / Project Mu UEFI（cpday11-dev/edk2-mt6789，自动拉取未修改的上游 submodule 并导出至 workspace/edk2_out/）
#    如需编译备用 U-Boot，可运行 ./scripts/build_uboot.sh
./scripts/build_edk2.sh

# 5. 生成 9.00 GiB 嵌套 GPT super_duranium.img、MTK 安全稀疏 super_duranium.simg、
#    UKI 及 GPG 签名 systemd-sysupdate 分片 OTA（内置 zstd 回路 dm-verity 校验）
VER="$(date +%Y%m%d.%H%M)"
sudo OTA_GPG_HOME=/path/to/your-ota-gpg ./scripts/build_duranium.sh "$VER"
```

> 若暂不需要对 OTA 进行本地签名，可省略 `OTA_GPG_HOME=...`，脚本仍会生成完整的镜像与未签名 `SHA256SUMS`。如需生成自己的 OTA 签名密钥，请将公钥导出覆盖 `keys/cpday11-duranium-ota.pub.asc` 及 `pmaports` 中 `device-coolpad-cpday11/cpday11-duranium-ota.pub.asc`。

---

## 3. 生成魔改 KVM `lk.img` 与安卓首刷线刷包

为避免分发原厂闭源二进制，`nura-duranium-build` 提供了确定性补丁脚本 `patch_lk_kvm.py`，可在本地直接对原厂 `lk_a.img` 施加 4 字节 EL2 `hyp_unmap -> ret` 补丁：

```bash
# 对备份的原厂 lk_a.img 打入 KVM EL2 补丁
./scripts/patch_lk_kvm.py /path/to/stock_lk_a.img ./workspace/lk_kvm.img

# 打包包含魔改 lk.img、EDK2 UEFI（自动读取 ./workspace/edk2_out/ 下的 boot_edk2_release.img 与 vendor_boot_edk2.img）、
# vbmeta*、dtbo、init_boot、super_duranium.simg 与 userdata_init.img 的首刷 ZIP
LK_KVM_IMG=./workspace/lk_kvm.img \
VBMETA_DIR=/path/to/avb_disabled_vbmeta_dir \
  ./scripts/package_first_flash.sh "$VER"
```

产出位于：
- 首刷线刷包：`workspace/nura-duranium-cpday11-<VER>-first-flash.zip`（及 `.sha256`）
- OTA 分片目录：`workspace/duranium_out/out/ota/`（含 `.usr-arm64-verity.<uuid>.raw.zst`、`.usr-arm64.<uuid>.raw.zst`、`.efi`、`SHA256SUMS`、`SHA256SUMS.gpg`、`latest.json`、`eco.nura.duranium.cpday11.metainfo.xml`）

---

## 4. 发布至 Cloudflare R2

`scripts/publish_ota_r2.sh` 支持通过 S3 兼容接口（`rclone` / `aws s3`）或 `wrangler` 将 OTA 分片与首刷包同步至自定义 R2 域名（默认 `https://cpday11-ota.hcgstudio.com`）：

```bash
./scripts/publish_ota_r2.sh "$VER"
```
