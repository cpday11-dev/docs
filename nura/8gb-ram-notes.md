# 8 GiB RAM 版 CPDAY11 刷入 Nura Duranium 补充说明（实测经验）

> 适用：Coolpad CPDAY11（MT6789）**8 GiB RAM SKU**（两 rank 4 GiB，0x200000000）。
> 12 GiB 版流程不变；以下是我们在一台 8 GiB 机器上实测踩到的坑与修法，供文档 / EDK2 参考。

## 摘要

8 GiB 版可以正常进入 Nura Duranium（Plasma Mobile 桌面）。刷入前需要两处额外处理：

1. **EDK2 的 UFS 枚举要接受 bLUEnable != 0 的 LUN**（8 GiB 机器主数据盘 LU2 的 bLUEnable 是 2，不是 1）；
2. **写 sparse 的 `super` 前必须先 `fastboot erase super`**（sparse 镜像的大块 DONT_CARE 区应为 0，不 erase 会残留旧数据导致 usr dm-verity 校验失败）。

另外 B 槽的 `vendor_boot_b / dtbo_b / init_boot_b` 必须和主 dtb 配对（用原厂 A 的三份），否则 LK 在 ufdt overlay 阶段直接断言 `kd_camera_hw1`（HALT action=0 reason=9）。

## 1. UFS 主数据盘 LUN2：`bLUEnable = 2`

现象：EDK2 能进 UEFI Shell，但只有 3 个块设备（LUN0 / LUN1 / RPMB well-known 0xC4），没有主数据盘（LUN2）→ 没有 GPT/ESP → 没有启动项。

用 `EFI_UFS_DEVICE_CONFIG_PROTOCOL.RwUfsDescriptor` 读 `UFS_UNIT_DESC`：

```
UD[0] lunen=1
UD[1] lunen=1
UD[2] lunen=2   ← 主数据盘，bLUEnable=2
UD[3..7] lunen=0
```

`Mu_Basecore/MdeModulePkg/Bus/Ufs/UfsPassThruDxe/UfsPassThru.c` 里只认 1：

```c
if (UnitDescriptor.LunEn == 0x1) {
  Private->Luns.BitMask |= (BIT0 << Index);
}
```

修复：

```diff
--- a/Mu_Basecore/MdeModulePkg/Bus/Ufs/UfsPassThruDxe/UfsPassThru.c
+++ b/Mu_Basecore/MdeModulePkg/Bus/Ufs/UfsPassThruDxe/UfsPassThru.c
@@ -1003,8 +1003,9 @@ UfsPassThruDriverBindingStart (
-    if (UnitDescriptor.LunEn == 0x1) {
-      DEBUG ((DEBUG_INFO, "UFS LUN %X is enabled\n", Index));
+    if (UnitDescriptor.LunEn != 0x0) {
+      DEBUG ((DEBUG_ERROR, "UFS LUN %X is enabled (LunEn=0x%x)\n", Index, UnitDescriptor.LunEn));
       Private->Luns.BitMask |= (BIT0 << Index);
     }
```

（在 `Mu_Basecore` 子模块里改后重新 `./build_cpday11.sh RELEASE` 出 `boot_edk2_release.img`。）

## 2. `fastboot erase super` 再 flash sparse super

`super_duranium.simg` 是 Android sparse：chunk35 是 **DONT_CARE**（覆盖 668692..2359288，约 6.6 GiB，应为全 0），fastboot sparse 写会跳过它；若不先 erase，这些块残留旧 Android super 数据 → 首启：

```
device-mapper: verity: 259:46: data block 1048560 is corrupted
device-mapper: verity: reached maximum errors
Timed out waiting for device /dev/mapper/usr
→ emergency mode
```

成功步骤：

```sh
fastboot erase super
fastboot flash super super_duranium.simg
fastboot flash misc misc_b_onetry_full.img   # 一次性 B 槽 32 字节（misc 偏移 0x800）
fastboot reboot
# 屏幕 dm-verity corruption 画面 5 秒内短按电源
```

## 3. B 槽 vendor_boot_b / dtbo_b / init_boot_b 用原厂 A

与 Nura 的 vbmeta_b / lk_b / super 组合六可。若 vendor_boot_b 与 dtbo_b 不配对，LK 报：

```
ERROR: ufdt_overlay_do_fixups():Couldn't find 'kd_camera_hw1' symbol in main dtb
ufdt_apply_overlay() failed!
ASSERT FAILED at (app/mt_boot/mt_boot.c:457): err == NO_ERROR
HALT: action = 0, reason = 9
```

## 4. 其它

- dm-verity corruption 画面只等 5 秒，超时自动关机（DRAM 丢失）。
- 8 GiB 并**不需要**改 EDK2 的 12 GiB 内存常量（内存来自 LK FDT 动态识别，实测 8 GiB 可正常走到 UEFI→UKI→Plasma Mobile）。
- 首次进桌面后 USB NCM 网卡出现，手机 `172.16.42.1`（SSH 22 可连）。
