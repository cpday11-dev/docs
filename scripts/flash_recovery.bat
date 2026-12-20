@echo off
setlocal EnableExtensions EnableDelayedExpansion

set "SCRIPT_DIR=%~dp0"
pushd "%SCRIPT_DIR%" >nul

where fastboot >nul 2>&1
if errorlevel 1 (
    echo ERROR: 'fastboot' not found in PATH. Install Android SDK Platform-Tools first.
    popd >nul
    exit /b 1
)

for %%F in (vbmeta.img vbmeta_system.img vbmeta_vendor.img boot.img init_boot.img vendor_boot.img) do (
    if not exist "%%F" (
        echo ERROR: Missing required image: %SCRIPT_DIR%%%F
        popd >nul
        exit /b 1
    )
)

echo ==^> Checking fastboot device...
fastboot devices | findstr /I "fastboot" >nul
if errorlevel 1 (
    echo ERROR: No fastboot device detected. Boot into bootloader fastboot mode first.
    popd >nul
    exit /b 1
)

set "SLOT="
for /f "tokens=2 delims=: " %%S in ('fastboot getvar current-slot 2^>^&1 ^| findstr /I "current-slot:"') do (
    set "SLOT=%%S"
)
if /I not "%SLOT%"=="a" if /I not "%SLOT%"=="b" (
    echo ERROR: Could not determine active slot ^(got: "%SLOT%"^).
    popd >nul
    exit /b 1
)
echo ==^> Active slot: %SLOT%

echo ==^> Flashing AVB ^(flags=3^), boot, init_boot, and PixelOS 17 vendor_boot to slot _%SLOT%...
fastboot --disable-verity --disable-verification flash vbmeta_%SLOT% vbmeta.img || goto :fail
fastboot --disable-verity --disable-verification flash vbmeta_system_%SLOT% vbmeta_system.img || goto :fail
fastboot --disable-verity --disable-verification flash vbmeta_vendor_%SLOT% vbmeta_vendor.img || goto :fail
fastboot flash boot_%SLOT% boot.img || goto :fail
fastboot flash init_boot_%SLOT% init_boot.img || goto :fail
fastboot flash vendor_boot_%SLOT% vendor_boot.img || goto :fail

echo ==^> Rebooting into PixelOS 17 Recovery...
fastboot reboot recovery || goto :fail

echo ==^> Done! In Recovery:
echo     1. First time from stock ONLY ^(syncs 11 zero-filled slot _b firmware partitions^):
echo        - Apply update -^> Apply from ADB
echo        - Run: adb sideload copy-partitions-cpday11.zip
echo        - Advanced -^> Reboot to recovery ^(required before A/B OTA sideload^)
echo     2. First-time clean install only: Factory reset -^> Format data/factory reset
echo     3. Apply update -^> Apply from ADB
echo     4. Run: adb sideload PixelOS_cpday11-17.2-20261220-0938.zip
echo     5. Choose No on add-ons prompt, then Reboot system now
popd >nul
exit /b 0

:fail
echo ERROR: Flashing failed. Check output above.
popd >nul
exit /b 1
