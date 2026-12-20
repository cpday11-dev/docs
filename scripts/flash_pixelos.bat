@echo off
setlocal EnableExtensions EnableDelayedExpansion

set "SCRIPT_DIR=%~dp0"
set "MODE=%~1"

if /I "%MODE%"=="clean" goto :mode_ok
if /I "%MODE%"=="dirty" goto :mode_ok

echo Usage: flash_pixelos.bat ^<clean^|dirty^>
echo.
echo   clean  - First-time install from stock Android 16 (wipes userdata via fastboot -w)
echo   dirty  - Update from existing PixelOS 17.2 (keeps userdata)
echo.
echo Prerequisites:
echo   - Device booted into Bootloader fastboot mode (adb reboot bootloader)
echo   - Unlocked bootloader on stock Android 16 (BP2A.250605.031.A3) base
echo   - Android SDK Platform-Tools (fastboot ^>= r35) in PATH
echo   - MediaTek / Google USB Driver installed for both fastboot and fastbootd
exit /b 1

:mode_ok
where fastboot >nul 2>&1
if errorlevel 1 (
    echo ERROR: 'fastboot' not found in PATH. Install Android SDK Platform-Tools first.
    exit /b 1
)

pushd "%SCRIPT_DIR%" >nul

for %%F in (vbmeta_disabled.img boot.img init_boot.img vendor_boot.img system.img system_ext.img product.img system_dlkm.img) do (
    if not exist "%%F" (
        echo ERROR: Missing required image: %SCRIPT_DIR%%%F
        popd >nul
        exit /b 1
    )
)

if /I "%MODE%"=="clean" (
    echo.
    echo WARNING: clean mode will wipe ALL user data ^(fastboot -w^)!
    set /p "CONFIRM=Type YES to continue: "
    if not "!CONFIRM!"=="YES" (
        echo Aborted.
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
echo ==^> Active slot: %SLOT% ^(stock vendor_%SLOT%, vendor_dlkm_%SLOT%, odm_dlkm_%SLOT% will be preserved^)

echo ==^> [1/3] Flashing AVB, boot, init_boot, and vendor_boot to slot _%SLOT%...
fastboot --disable-verity --disable-verification flash vbmeta_%SLOT% vbmeta_disabled.img || goto :fail
fastboot --disable-verity --disable-verification flash vbmeta_system_%SLOT% vbmeta_disabled.img || goto :fail
fastboot --disable-verity --disable-verification flash vbmeta_vendor_%SLOT% vbmeta_disabled.img || goto :fail
fastboot flash boot_%SLOT% boot.img || goto :fail
fastboot flash init_boot_%SLOT% init_boot.img || goto :fail
fastboot flash vendor_boot_%SLOT% vendor_boot.img || goto :fail

echo ==^> Rebooting into PixelOS 17 fastbootd...
fastboot reboot fastboot || goto :fail

echo ==^> Verifying userspace fastbootd...
set "IS_US="
for /f "tokens=2 delims=: " %%U in ('fastboot getvar is-userspace 2^>^&1 ^| findstr /I "is-userspace:"') do (
    set "IS_US=%%U"
)
if /I not "%IS_US%"=="yes" (
    echo ERROR: Device is not in userspace fastbootd ^(is-userspace="%IS_US%"^).
    echo Check Windows Device Manager and install the Google USB / Android Bootloader driver.
    popd >nul
    exit /b 1
)

echo ==^> [2/3] Flashing logical partitions in shrink-first order to slot _%SLOT%...
fastboot flash system_%SLOT% system.img || goto :fail
fastboot flash system_ext_%SLOT% system_ext.img || goto :fail
fastboot flash product_%SLOT% product.img || goto :fail
fastboot flash system_dlkm_%SLOT% system_dlkm.img || goto :fail

if /I "%MODE%"=="clean" (
    echo ==^> [3/3] Wiping userdata and metadata ^(clean install^)...
    fastboot -w || goto :fail
) else (
    echo ==^> [3/3] Dirty update mode: keeping userdata and metadata.
)

echo ==^> Rebooting into PixelOS 17.2...
fastboot reboot || goto :fail

popd >nul
echo ==^> Done!
exit /b 0

:fail
echo ERROR: Flashing failed. Check the output above.
popd >nul
exit /b 1
