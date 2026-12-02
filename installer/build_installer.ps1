# Builds the EazyManage Windows installer.
#
# 1. reads the version from pubspec.yaml
# 2. runs `flutter build windows --release`
# 3. copies the Visual C++ runtime DLLs next to eazy_manage.exe
# 4. compiles installer\eazy_manage.iss with Inno Setup (ISCC.exe)
#
# Run from anywhere (PowerShell):
#   powershell -ExecutionPolicy Bypass -File installer\build_installer.ps1
# Options:
#   -OutputDir "D:\BUSINESS\SchoolProject\Eazy Manage Setups"   where the setup goes (default build\installer)
#   -Iscc "C:\Program Files (x86)\Inno Setup 6\ISCC.exe"         if Inno Setup isn't found automatically
#   -SkipFlutterBuild                                            reuse the existing release build

param(
    [string]$OutputDir,
    [string]$Iscc,
    [switch]$SkipFlutterBuild
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
Set-Location $root

# ---- 1. Version from pubspec.yaml ------------------------------------------
$match = Select-String -Path (Join-Path $root 'pubspec.yaml') -Pattern '^version:\s*([0-9]+\.[0-9]+\.[0-9]+)' | Select-Object -First 1
if (-not $match) { throw 'No "version: x.y.z" line found in pubspec.yaml.' }
$version = $match.Matches[0].Groups[1].Value
Write-Host "EazyManage $version"

# ---- 2. Release build --------------------------------------------------------
if (-not $SkipFlutterBuild) {
    flutter build windows --release
    if ($LASTEXITCODE -ne 0) { throw 'flutter build windows --release failed.' }
}
$release = Join-Path $root 'build\windows\x64\runner\Release'
if (-not (Test-Path (Join-Path $release 'eazy_manage.exe'))) {
    throw "eazy_manage.exe not found in $release."
}

# ---- 3. Visual C++ runtime ---------------------------------------------------
# A 32-bit PowerShell sees SysWOW64 (32-bit DLLs) as System32; Sysnative
# reaches the real 64-bit folder.
$system = if ([Environment]::Is64BitProcess) { Join-Path $env:WINDIR 'System32' } else { Join-Path $env:WINDIR 'Sysnative' }
foreach ($dll in 'msvcp140.dll', 'vcruntime140.dll', 'vcruntime140_1.dll') {
    $source = Join-Path $system $dll
    if (-not (Test-Path $source)) {
        throw "$dll not found in $system. Install the Visual C++ Redistributable (x64) on this PC and run again."
    }
    Copy-Item $source $release -Force
}
Write-Host 'Copied the Visual C++ runtime into the release folder.'

# ---- 4. Inno Setup -----------------------------------------------------------
if (-not $Iscc) {
    $candidates = @(
        (Join-Path ${env:ProgramFiles(x86)} 'Inno Setup 7\ISCC.exe'),
        (Join-Path ${env:ProgramFiles(x86)} 'Inno Setup 6\ISCC.exe'),
        (Join-Path $env:ProgramFiles 'Inno Setup 7\ISCC.exe'),
        (Join-Path $env:ProgramFiles 'Inno Setup 6\ISCC.exe'),
        (Join-Path $env:LOCALAPPDATA 'Programs\Inno Setup 7\ISCC.exe'),
        (Join-Path $env:LOCALAPPDATA 'Programs\Inno Setup 6\ISCC.exe')
    )
    $Iscc = $candidates | Where-Object { Test-Path $_ } | Select-Object -First 1
    if (-not $Iscc) {
        $command = Get-Command iscc -ErrorAction SilentlyContinue
        if ($command) { $Iscc = $command.Source }
    }
    if (-not $Iscc) { throw 'ISCC.exe (Inno Setup) not found. Install Inno Setup or pass -Iscc <path>.' }
}

$arguments = @("/DMyAppVersion=$version")
if ($OutputDir) { $arguments += "/DOutputDir=$OutputDir" }
$arguments += (Join-Path $PSScriptRoot 'eazy_manage.iss')

& $Iscc @arguments
if ($LASTEXITCODE -ne 0) { throw 'Inno Setup failed to compile the installer.' }

$target = if ($OutputDir) { $OutputDir } else { Join-Path $root 'build\installer' }
Write-Host "Installer: $(Join-Path $target "EazyManageSetup-$version.exe")"
