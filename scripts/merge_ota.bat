@echo off
setlocal EnableExtensions EnableDelayedExpansion

set "SCRIPT_DIR=%~dp0"
set "ZIP_NAME=%~1"
if "%ZIP_NAME%"=="" set "ZIP_NAME=PixelOS_cpday11-17.2-20261220-0756.zip"

pushd "%SCRIPT_DIR%" >nul

if not exist "%ZIP_NAME%.part00" (
    echo ERROR: Missing %ZIP_NAME%.part00 in %SCRIPT_DIR%
    popd >nul
    exit /b 1
)
if not exist "%ZIP_NAME%.part01" (
    echo ERROR: Missing %ZIP_NAME%.part01 in %SCRIPT_DIR%
    popd >nul
    exit /b 1
)

echo ==^> Merging %ZIP_NAME%.part00 + %ZIP_NAME%.part01 into %ZIP_NAME%...
copy /b "%ZIP_NAME%.part00"+"%ZIP_NAME%.part01" "%ZIP_NAME%" >nul || (
    echo ERROR: Failed to merge parts.
    popd >nul
    exit /b 1
)

if exist "SHA256SUMS_ZIP.txt" (
    echo ==^> Verifying merged OTA ZIP SHA-256...
    powershell -NoProfile -Command "$line = (Get-Content 'SHA256SUMS_ZIP.txt' | Select-Object -First 1).Trim(); $exp, $fn = $line -split '\s+', 2; $act = (Get-FileHash $fn -Algorithm SHA256).Hash.ToLower(); if ($act -eq $exp) { Write-Host ('OK: ' + $fn); exit 0 } else { Write-Host ('FAILED: ' + $fn + ' expected=' + $exp + ' actual=' + $act); exit 1 }"
    if errorlevel 1 (
        echo ERROR: SHA-256 verification failed!
        popd >nul
        exit /b 1
    )
)

echo ==^> Ready to sideload: %SCRIPT_DIR%%ZIP_NAME%
echo     adb sideload %ZIP_NAME%
popd >nul
exit /b 0
