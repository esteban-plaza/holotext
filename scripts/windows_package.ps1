# Packages a Windows build of holotext into holotext-<Version>-windows-x64-setup.exe.
#
#   pwsh scripts/windows_package.ps1 -BuildDir build -Version v0.2.0 [-OutDir dist]
#
# Steps: cmake --install into a stage folder, windeployqt for the Qt runtime, a
# headless smoke run that must save a screenshot, then Inno Setup (ISCC) for the installer.
# Relative paths are resolved against the repository root.

[CmdletBinding()]
param(
    [Parameter(Mandatory)] [string] $BuildDir,
    [Parameter(Mandatory)] [string] $Version,
    [string] $OutDir = 'dist'
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

$repo = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
$BuildDir = [System.IO.Path]::GetFullPath([System.IO.Path]::Combine($repo, $BuildDir))
$OutDir = [System.IO.Path]::GetFullPath([System.IO.Path]::Combine($repo, $OutDir))

function Assert-Native {
    param([string] $Name)
    if ($LASTEXITCODE -ne 0) {
        throw "$Name failed with exit code $LASTEXITCODE"
    }
}

function Find-Iscc {
    foreach ($base in @(${env:ProgramFiles(x86)}, $env:ProgramFiles)) {
        if (-not $base) { continue }
        $candidate = Join-Path $base 'Inno Setup 6\ISCC.exe'
        if (Test-Path -LiteralPath $candidate) { return $candidate }
    }
    return $null
}

# a. Install the build into a clean stage folder.
$stage = Join-Path $BuildDir 'stage'
if (Test-Path -LiteralPath $stage) {
    Remove-Item -LiteralPath $stage -Recurse -Force
}
cmake --install $BuildDir --prefix $stage --config Release
Assert-Native 'cmake --install'

$exe = Join-Path $stage 'holotext.exe'
if (-not (Test-Path -LiteralPath $exe)) {
    throw "holotext.exe was not installed to $stage"
}

# b. Copy the Qt runtime (DLLs, plugins, QML modules, QtWebEngineProcess.exe) next to the exe.
windeployqt --release --qmldir (Join-Path $repo 'qml') --compiler-runtime $exe
Assert-Native 'windeployqt'

# c. Smoke test: render the showcase document headlessly and check the screenshot is written.
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null
$shot = Join-Path $OutDir 'windows-smoke.png'
Remove-Item -LiteralPath $shot -ErrorAction SilentlyContinue
$sample = Join-Path $repo 'data\samples\showcase.md'

$savedShot = $env:HOLOTEXT_SCREENSHOT
$savedDelay = $env:HOLOTEXT_SCREENSHOT_DELAY
try {
    $env:HOLOTEXT_SCREENSHOT = $shot
    $env:HOLOTEXT_SCREENSHOT_DESKTOP = Join-Path $OutDir 'windows-desktop.png'
    $env:HOLOTEXT_SCREENSHOT_DELAY = '8000'
    $proc = Start-Process -FilePath $exe -ArgumentList @($sample) -PassThru
    Wait-Process -Id $proc.Id -Timeout 120 -ErrorAction SilentlyContinue
    $proc.Refresh()
    if (-not $proc.HasExited) {
        $proc.Kill()
        throw 'Smoke test: holotext.exe did not exit within 120 seconds'
    }
    if ($proc.ExitCode -ne 0) {
        throw "Smoke test: holotext.exe exited with code $($proc.ExitCode)"
    }
} finally {
    $env:HOLOTEXT_SCREENSHOT = $savedShot
    $env:HOLOTEXT_SCREENSHOT_DELAY = $savedDelay
}
# Also capture the solid chrome used when Mica can't show (best effort, for review only).
try {
    $env:HOLOTEXT_MICA = '0'
    $env:HOLOTEXT_SCREENSHOT = Join-Path $OutDir 'windows-solid-scene.png'
    $env:HOLOTEXT_SCREENSHOT_DESKTOP = Join-Path $OutDir 'windows-solid.png'
    $env:HOLOTEXT_SCREENSHOT_DELAY = '8000'
    $solid = Start-Process -FilePath $exe -ArgumentList @('--theme', 'light', $sample) -PassThru
    Wait-Process -Id $solid.Id -Timeout 120 -ErrorAction SilentlyContinue
    if (-not $solid.HasExited) { $solid.Kill() }
} finally {
    Remove-Item Env:HOLOTEXT_MICA, Env:HOLOTEXT_SCREENSHOT_DESKTOP -ErrorAction SilentlyContinue
    $env:HOLOTEXT_SCREENSHOT = $savedShot
    $env:HOLOTEXT_SCREENSHOT_DELAY = $savedDelay
}

if (-not (Test-Path -LiteralPath $shot)) {
    throw "Smoke test: screenshot $shot was not written"
}

# d. Locate Inno Setup 6, installing it with Chocolatey if needed.
$iscc = Find-Iscc
if (-not $iscc) {
    choco install innosetup -y --no-progress
    Assert-Native 'choco install innosetup'
    $iscc = Find-Iscc
}
if (-not $iscc) {
    throw 'Inno Setup 6 (ISCC.exe) was not found'
}

# e. Build the installer. Non-version refs (e.g. "main") get a 0.0.0-<ref> app version.
if ($Version -match '^v?(\d+\.\d+\.\d+)$') {
    $appVersion = $Matches[1]
} else {
    $appVersion = "0.0.0-$Version"
}
$outName = "holotext-$Version-windows-x64-setup"

& $iscc `
    "/DAppVersion=$appVersion" `
    "/DSourceDir=$stage" `
    "/DOutputDir=$OutDir" `
    "/DOutputBaseFilename=$outName" `
    (Join-Path $repo 'packaging\windows\holotext.iss')
Assert-Native 'ISCC'

# f. Report where the installer landed.
$setup = Join-Path $OutDir "$outName.exe"
if (-not (Test-Path -LiteralPath $setup)) {
    throw "Installer was not produced at $setup"
}
Write-Output $setup
