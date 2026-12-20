#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

MODE=""
SKIP_VERIFY=0
ASSUME_YES=0

usage() {
  cat <<'EOF'
Usage: ./flash_pixelos.sh (--clean | --dirty) [--skip-verify] [--yes]

Flash PixelOS 17.2 (Android 17 QPR2) onto Coolpad CPDAY11 (MT6789)
while preserving stock vendor / vendor_dlkm / odm_dlkm partitions.

Modes (required):
  --clean        First-time install from stock Android 16 (runs `fastboot -w`)
  --dirty        Update from existing PixelOS 17.2 (keeps userdata)

Options:
  --skip-verify  Skip SHA-256 verification against SHA256SUMS.txt
  -y, --yes      Skip interactive confirmation before wiping userdata (--clean)
  -h, --help     Show this help message

Prerequisites:
  - Device booted into Bootloader fastboot mode (`adb reboot bootloader`)
  - Unlocked bootloader on stock Android 16 (BP2A.250605.031.A3) base
  - Android SDK Platform-Tools (`fastboot` >= r35) in PATH
EOF
}

while [ $# -gt 0 ]; do
  case "$1" in
    --clean)
      if [ -n "$MODE" ] && [ "$MODE" != "clean" ]; then
        echo "ERROR: Cannot specify both --clean and --dirty." >&2
        exit 1
      fi
      MODE="clean"
      ;;
    --dirty)
      if [ -n "$MODE" ] && [ "$MODE" != "dirty" ]; then
        echo "ERROR: Cannot specify both --clean and --dirty." >&2
        exit 1
      fi
      MODE="dirty"
      ;;
    --skip-verify)
      SKIP_VERIFY=1
      ;;
    -y|--yes)
      ASSUME_YES=1
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "ERROR: Unknown argument: $1" >&2
      usage >&2
      exit 1
      ;;
  esac
  shift
done

if [ -z "$MODE" ]; then
  echo "ERROR: You must explicitly specify --clean or --dirty." >&2
  usage >&2
  exit 1
fi

if ! command -v fastboot >/dev/null 2>&1; then
  echo "ERROR: 'fastboot' not found in PATH. Please install Android SDK Platform-Tools." >&2
  exit 1
fi

REQUIRED_IMAGES=(
  vbmeta_disabled.img
  boot.img
  init_boot.img
  vendor_boot.img
  system.img
  system_ext.img
  product.img
  system_dlkm.img
)

cd "$SCRIPT_DIR"

for img in "${REQUIRED_IMAGES[@]}"; do
  if [ ! -f "$img" ]; then
    echo "ERROR: Missing required image: $SCRIPT_DIR/$img" >&2
    exit 1
  fi
done

if [ "$SKIP_VERIFY" -eq 0 ] && [ -f "SHA256SUMS.txt" ]; then
  echo "==> Verifying SHA-256 checksums..."
  if command -v sha256sum >/dev/null 2>&1; then
    sha256sum -c SHA256SUMS.txt
  elif command -v shasum >/dev/null 2>&1; then
    shasum -a 256 -c SHA256SUMS.txt
  else
    echo "WARNING: Neither sha256sum nor shasum found; skipping checksum verification." >&2
  fi
elif [ "$SKIP_VERIFY" -eq 0 ]; then
  echo "WARNING: SHA256SUMS.txt not found; skipping checksum verification." >&2
fi

if [ "$MODE" = "clean" ] && [ "$ASSUME_YES" -eq 0 ]; then
  echo ""
  echo "WARNING: --clean mode will wipe ALL user data (fastboot -w)!"
  read -r -p "Type YES to continue: " confirm
  if [ "$confirm" != "YES" ]; then
    echo "Aborted."
    exit 1
  fi
fi

echo "==> Checking fastboot device..."
if ! fastboot devices | grep -q 'fastboot'; then
  echo "ERROR: No fastboot device detected. Boot into bootloader fastboot mode first." >&2
  exit 1
fi

# Detect active slot in bootloader fastboot
SLOT_RAW="$(fastboot getvar current-slot 2>&1 || true)"
SLOT="$(printf '%s\n' "$SLOT_RAW" | awk -F': ' '/current-slot:/ {print $2}' | tr -d '\r ' | tail -n1)"

if [ "$SLOT" != "a" ] && [ "$SLOT" != "b" ]; then
  echo "ERROR: Could not determine active slot (got: '${SLOT:-empty}')." >&2
  echo "Raw output:" >&2
  printf '%s\n' "$SLOT_RAW" >&2
  exit 1
fi
echo "==> Active slot: $SLOT (stock vendor_${SLOT}/vendor_dlkm_${SLOT}/odm_dlkm_${SLOT} will be preserved)"

# Stage A: Bootloader fastboot
echo "==> [1/3] Flashing AVB, boot, init_boot, and vendor_boot to slot _${SLOT}..."
fastboot --disable-verity --disable-verification flash "vbmeta_${SLOT}" vbmeta_disabled.img
fastboot --disable-verity --disable-verification flash "vbmeta_system_${SLOT}" vbmeta_disabled.img
fastboot --disable-verity --disable-verification flash "vbmeta_vendor_${SLOT}" vbmeta_disabled.img
fastboot flash "boot_${SLOT}" boot.img
fastboot flash "init_boot_${SLOT}" init_boot.img
fastboot flash "vendor_boot_${SLOT}" vendor_boot.img

echo "==> Rebooting into PixelOS 17 fastbootd..."
fastboot reboot fastboot

# Stage B: Userspace fastbootd
echo "==> Verifying userspace fastbootd..."
IS_US_RAW="$(fastboot getvar is-userspace 2>&1 || true)"
IS_US="$(printf '%s\n' "$IS_US_RAW" | awk -F': ' '/is-userspace:/ {print $2}' | tr -d '\r ' | tail -n1)"
if [ "$IS_US" != "yes" ]; then
  echo "ERROR: Device is not in userspace fastbootd (is-userspace='${IS_US:-empty}')." >&2
  echo "Troubleshooting:" >&2
  echo "  - Check USB cable / port and ensure fastbootd driver is recognized." >&2
  echo "  - Run 'fastboot devices' to verify connection." >&2
  exit 1
fi

echo "==> [2/3] Flashing logical partitions in shrink-first order to slot _${SLOT}..."
fastboot flash "system_${SLOT}" system.img
fastboot flash "system_ext_${SLOT}" system_ext.img
fastboot flash "product_${SLOT}" product.img
fastboot flash "system_dlkm_${SLOT}" system_dlkm.img

# Stage C: Wipe (clean only) & reboot
if [ "$MODE" = "clean" ]; then
  echo "==> [3/3] Wiping userdata and metadata (clean install)..."
  fastboot -w
else
  echo "==> [3/3] Dirty update mode: keeping userdata and metadata."
fi

echo "==> Rebooting into PixelOS 17.2..."
fastboot reboot
echo "==> Done!"
