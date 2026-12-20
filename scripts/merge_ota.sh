#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

ZIP_NAME="${1:-PixelOS_cpday11-17.2-20261220-0756.zip}"

PARTS=( "${ZIP_NAME}.part"* )
if [ ! -f "${PARTS[0]}" ]; then
  echo "ERROR: No split parts found matching ${ZIP_NAME}.part* in $SCRIPT_DIR" >&2
  exit 1
fi

if [ -f "SHA256SUMS.txt" ]; then
  echo "==> Verifying downloaded parts..."
  if command -v sha256sum >/dev/null 2>&1; then
    grep -F "${ZIP_NAME}.part" SHA256SUMS.txt | sha256sum -c -
  elif command -v shasum >/dev/null 2>&1; then
    grep -F "${ZIP_NAME}.part" SHA256SUMS.txt | shasum -a 256 -c -
  fi
fi

echo "==> Merging ${#PARTS[@]} parts into ${ZIP_NAME}..."
cat "${PARTS[@]}" > "${ZIP_NAME}.tmp"
mv -f "${ZIP_NAME}.tmp" "$ZIP_NAME"

if [ -f "SHA256SUMS_ZIP.txt" ]; then
  echo "==> Verifying merged OTA ZIP..."
  if command -v sha256sum >/dev/null 2>&1; then
    sha256sum -c SHA256SUMS_ZIP.txt
  elif command -v shasum >/dev/null 2>&1; then
    shasum -a 256 -c SHA256SUMS_ZIP.txt
  fi
fi

echo "==> Ready to sideload: $SCRIPT_DIR/$ZIP_NAME"
echo "    adb sideload $ZIP_NAME"
