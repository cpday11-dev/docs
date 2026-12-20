#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

if ! command -v fastboot >/dev/null 2>&1; then
  echo "ERROR: 'fastboot' not found in PATH. Install Android SDK Platform-Tools." >&2
  exit 1
fi

REQUIRED_IMAGES=(
  vbmeta.img
  vbmeta_system.img
  vbmeta_vendor.img
  boot.img
  init_boot.img
  vendor_boot.img
)

for img in "${REQUIRED_IMAGES[@]}"; do
  if [ ! -f "$img" ]; then
    echo "ERROR: Missing required image: $SCRIPT_DIR/$img" >&2
    exit 1
  fi
done

if [ "${1:-}" != "--skip-verify" ] && [ -f "SHA256SUMS.txt" ]; then
  echo "==> Verifying boot/recovery/vbmeta checksums..."
  for img in "${REQUIRED_IMAGES[@]}"; do
    if command -v sha256sum >/dev/null 2>&1; then
      grep -E "  ${img}\$" SHA256SUMS.txt | sha256sum -c -
    elif command -v shasum >/dev/null 2>&1; then
      grep -E "  ${img}\$" SHA256SUMS.txt | shasum -a 256 -c -
    fi
  done
fi

echo "==> Checking fastboot device..."
if ! fastboot devices | grep -q 'fastboot'; then
  echo "ERROR: No fastboot device detected. Boot into bootloader fastboot mode first." >&2
  exit 1
fi

SLOT_RAW="$(fastboot getvar current-slot 2>&1 || true)"
SLOT="$(printf '%s\n' "$SLOT_RAW" | awk -F': ' '/current-slot:/ {print $2}' | tr -d '\r ' | tail -n1)"
if [ "$SLOT" != "a" ] && [ "$SLOT" != "b" ]; then
  echo "ERROR: Could not determine active slot (got: '${SLOT:-empty}')." >&2
  exit 1
fi
echo "==> Active slot: $SLOT"

echo "==> Flashing AVB (flags=3), boot, init_boot, and PixelOS 17 vendor_boot to slot _${SLOT}..."
fastboot --disable-verity --disable-verification flash "vbmeta_${SLOT}" vbmeta.img
fastboot --disable-verity --disable-verification flash "vbmeta_system_${SLOT}" vbmeta_system.img
fastboot --disable-verity --disable-verification flash "vbmeta_vendor_${SLOT}" vbmeta_vendor.img
fastboot flash "boot_${SLOT}" boot.img
fastboot flash "init_boot_${SLOT}" init_boot.img
fastboot flash "vendor_boot_${SLOT}" vendor_boot.img

echo "==> Rebooting into PixelOS 17 Recovery..."
fastboot reboot recovery
echo "==> Done! In Recovery:"
echo "    1. First time from stock ONLY (syncs 11 zero-filled slot _b firmware partitions):"
echo "       - Apply update -> Apply from ADB"
echo "       - Run: adb sideload copy-partitions-cpday11.zip"
echo "       - Advanced -> Reboot to recovery (required before A/B OTA sideload)"
echo "    2. First-time clean install only: Factory reset -> Format data/factory reset"
echo "    3. Apply update -> Apply from ADB"
echo "    4. Run: adb sideload PixelOS_cpday11-17.2-20261220-0938.zip"
echo "    5. Choose No on add-ons prompt, then Reboot system now"
