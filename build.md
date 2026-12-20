# 从零编译指南（内核 + 完整 PixelOS 17.2 ROM）— Coolpad CPDAY11

本组织所有构建均采用 **100% 可复现双 Manifest 架构**：
1. **内核 Manifest**（[`cpday11-dev/kernel_manifest`](https://github.com/cpday11-dev/kernel_manifest)）：使用 AOSP Kleaf/Bazel 从源码编译带签名 GKI `6.12` 内核（`KMI_GENERATION=6`），并通过 362 个原厂 `.ko` 模块的 ABI 门禁校验。
2. **ROM Local Manifest**（[`cpday11-dev/local_manifests`](https://github.com/cpday11-dev/local_manifests)）：拉取设备树、内核产物仓、完整通用 Vendor 仓与上游 `OpenEUICC`，直接运行 **`m pixelos`** 原生输出含全部 14 个分区的完整可刷 A/B OTA 包。

> **为什么内核需要独立 Manifest？**
> Coolpad CPDAY11 原厂 362 个 `.ko` 模块启用了 `CONFIG_GENDWARFKSYMS=y`，必须锁定 `common-android16-6.12-2026-09`（`KMI_GENERATION=6`）和 `clang-r536225` 编译。Kleaf 根目录（`build/`、`external/`、`system/`、`prebuilts/`）与 Android ROM 源码树重名冲突，因此需要独立工作目录。

---

## 环境要求

- Linux x86_64（推荐 Arch / Ubuntu 22.04+）
- CPU ≥ 16 核，内存 ≥ 32 GB（推荐 64 GB 或充足 swap）
- 磁盘可用空间：
  - 仅编完整 ROM：约 **300 ～ 350 GB**
  - 同时从零编内核：额外约 **40 GB**
- 已安装 `repo`、`git`、`git-lfs`、`python3`、`ccache`、`binutils`（`readelf`）等标准 AOSP 编译依赖

---

## 第一步（可选）：从源码编译 GKI 6.12 内核

如果你只想直接复现完整 ROM，可跳过本步，直接进入第二步（`local_manifests` 会自动拉取由本步编出的 [`android_device_coolpad_cpday11-kernel`](https://github.com/cpday11-dev/android_device_coolpad_cpday11-kernel)）。

```bash
mkdir -p cpday11-kernel-src && cd cpday11-kernel-src
repo init -u https://github.com/cpday11-dev/kernel_manifest -b android16-6.12-kmi6
repo sync -c --no-clone-bundle --no-tags -j$(nproc)

# （推荐）指定原厂 vendor_dlkm.img 与 odm_dlkm.img 自动执行 362 模块 KMI-6 ABI 门禁
export VENDOR_DLKM_IMG=/path/to/vendor_dlkm.img
export ODM_DLKM_IMG=/path/to/odm_dlkm.img

# 编译带签名 GKI 6.12 Image + 111 个 system_dlkm .ko 并导出到内核产物仓
.repo/manifests/build_kernel.sh /path/to/pixelos/device/coolpad/cpday11-kernel
```

期望看到门禁输出：
```text
RESULT: modules=362 matched=17581 vendor_internal=2714 missing=0 crc_mismatch=0
PASS: 0 missing symbols, 0 CRC mismatches!
```

---

## 第二步：从零同步并编译完整 PixelOS 17.2 ROM 包

```bash
# 1. 同步 PixelOS 17 QPR2 主源码 + cpday11-dev local manifest
mkdir -p pixelos && cd pixelos
repo init -u https://github.com/PixelOS-AOSP/android_manifest.git -b seventeen-qpr2 --git-lfs
curl -fsSL --create-dirs -o .repo/local_manifests/pixelos-17-qpr2.xml \
  https://raw.githubusercontent.com/cpday11-dev/local_manifests/main/pixelos-17-qpr2.xml
repo sync -c --no-clone-bundle --no-tags -j$(nproc)

# 2. 应用所需源码补丁（frameworks_base、frameworks_opt_telephony、Settings、OpenEUICC）
./device/coolpad/cpday11/patches/apply-patches.sh .

# 3. 启用 CCACHE（强烈建议每次编译都导出相同环境变量，避免缓存失效）
export USE_CCACHE=1
export CCACHE_EXEC=/usr/bin/ccache
export CCACHE_DIR="$PWD/../.ccache"
ccache -M 50G

# 4. 配置目标并编译完整签名 A/B OTA 包
source build/envsetup.sh
lunch custom_cpday11-cp4a-userdebug
m pixelos
```

### 编译时自动完成的事项
- `vendor/coolpad/cpday11/Android.mk` 自动将 6 卷 `vendor.img.part_aa..af` 合并并校验 SHA-256。
- `device/coolpad/cpday11/sepolicy/Android.bp` 自动调用 `secilc` 合并 PixelOS 17 Recovery SELinux 与原厂 `202504` `vendor_sepolicy.cil`。
- `BOARD_RECOVERY_IMAGE_PREPARE` 在打包 `vendor_boot.img` 前写入合并后的 `/sepolicy`。
- `BOARD_AVB_ENABLE := true` 原生生成 `flags=3` 的 `vbmeta.img`、`vbmeta_system.img`、`vbmeta_vendor.img` 以及带 hash footer 的 `dtbo.img`。
- `m pixelos` 原生打包出完整 A/B OTA 包（含全部 14 个分区）：
  - `out/target/product/cpday11/PixelOS_cpday11-17.2-*.zip`
  - `out/target/product/cpday11/{boot,init_boot,vendor_boot,dtbo,vbmeta,vbmeta_system,vbmeta_vendor}.img`

---

## 第三步（发布用）：分卷与校验

若需上传至 GitHub Release（单文件限制 2 GiB）：
```bash
cd out/target/product/cpday11
ZIP=$(ls -1 PixelOS_cpday11-17.2-*.zip | head -n1)
split -b 1800M -d -a 2 "$ZIP" "${ZIP}.part"
sha256sum "${ZIP}.part"* boot.img init_boot.img vendor_boot.img vbmeta.img vbmeta_system.img vbmeta_vendor.img > SHA256SUMS.txt
sha256sum "$ZIP" > SHA256SUMS_ZIP.txt
```

## 注意事项
- **不要**在 `packages/apps/OpenEUICC` 内直接 commit 或 push，所有改动均以补丁形式保存在 `android_device_coolpad_cpday11/patches/packages_apps_OpenEUICC/`。
- 编译前务必保持 `USE_CCACHE=1`、`CCACHE_EXEC`、`CCACHE_DIR` 与上次一致，否则 `CC_WRAPPER` 变化会导致全量 C/C++ 重编。
