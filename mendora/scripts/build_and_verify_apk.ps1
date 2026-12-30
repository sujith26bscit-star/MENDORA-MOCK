# Builds a release Android APK for Mendora and verifies installation on a
# connected Android device or running emulator via adb.
$ErrorActionPreference = "Stop"

$ProjectRoot = Split-Path -Parent $PSScriptRoot
Push-Location $ProjectRoot
try {
    foreach ($tool in @("flutter", "java", "adb")) {
        if (-not (Get-Command $tool -ErrorAction SilentlyContinue)) {
            throw "Required tool '$tool' was not found on PATH. Install Flutter SDK, JDK 17+, and Android SDK Platform-Tools first."
        }
    }

    Write-Host "==> Checking Flutter environment..." -ForegroundColor Cyan
    flutter --version

    Write-Host "==> Fetching dependencies..." -ForegroundColor Cyan
    flutter pub get

    Write-Host "==> Running static analyzer..." -ForegroundColor Cyan
    flutter analyze

    Write-Host "==> Running unit & widget tests..." -ForegroundColor Cyan
    flutter test

    Write-Host "==> Building Android release APK..." -ForegroundColor Cyan
    flutter build apk --release

    $BuiltApk = Join-Path $ProjectRoot "build\app\outputs\flutter-apk\app-release.apk"
    if (-not (Test-Path $BuiltApk)) {
        throw "Release APK not found at $BuiltApk"
    }

    $OutDir = Join-Path $ProjectRoot "apk"
    New-Item -ItemType Directory -Force -Path $OutDir | Out-Null
    $TargetApk = Join-Path $OutDir "mendora-1.0.0.apk"
    Copy-Item -Force $BuiltApk $TargetApk

    $SizeMb = [Math]::Round((Get-Item $TargetApk).Length / 1MB, 2)
    $Hash = (Get-FileHash $TargetApk -Algorithm SHA256).Hash
    Write-Host "==> APK ready: $TargetApk ($SizeMb MB)" -ForegroundColor Green
    Write-Host "    SHA-256: $Hash"

    Write-Host "==> Checking connected Android devices..." -ForegroundColor Cyan
    $Devices = adb devices | Select-String -Pattern "\tdevice$"
    if (-not $Devices) {
        Write-Warning "No Android device or emulator detected via 'adb devices'."
        Write-Host "Connect a phone (with USB debugging enabled) or start an emulator, then run:"
        Write-Host "  adb install -r `"$TargetApk`""
        Write-Host "  adb shell pm list packages com.mendora.app"
        Write-Host "  adb shell am start -n com.mendora.app/.MainActivity"
        exit 0
    }

    Write-Host "==> Installing APK on device..." -ForegroundColor Cyan
    adb install -r $TargetApk

    Write-Host "==> Verifying package registration..." -ForegroundColor Cyan
    $Installed = adb shell pm list packages com.mendora.app
    if ($Installed -notmatch "com\.mendora\.app") {
        throw "Package com.mendora.app was not found after install."
    }
    Write-Host "    Verified: $Installed" -ForegroundColor Green

    Write-Host "==> Launching Mendora..." -ForegroundColor Cyan
    adb shell am start -n com.mendora.app/.MainActivity
    Write-Host "==> Build and installation verification complete!" -ForegroundColor Green
}
finally {
    Pop-Location
}
