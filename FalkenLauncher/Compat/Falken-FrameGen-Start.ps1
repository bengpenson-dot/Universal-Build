# Falken original Victory launcher with explicit DLSS / Frame Generation setup.
# Uses the original compiled victory.exe. Does not replace the binary or game assets.
[CmdletBinding()]
param(
    [string]$GameExe = '',
    [ValidateSet('series-s', 'series-x')][string]$ConsoleMode = 'series-s',
    [ValidateSet('off', 'quality', 'balanced', 'performance')][string]$Dlss = 'balanced',
    [ValidateSet(0, 2)][int]$FrameGen = 2,
    [ValidateRange(30, 120)][int]$Fps = 60,
    [switch]$Check,
    [string]$AppRoot = ''
)
$ErrorActionPreference = 'Stop'
$repoRoot = if ($AppRoot) { [System.IO.Path]::GetFullPath($AppRoot) } else { Split-Path (Split-Path -Parent $MyInvocation.MyCommand.Path) -Parent }
$compatDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$runner = Join-Path $repoRoot 'scripts\play-foxhound.ps1'
# Prefer the known stderr-safe runner when the installed copy has the older PowerShell pipeline error.
$hasFixedRunner = $false
if (Test-Path -LiteralPath $runner -PathType Leaf) {
    try { $hasFixedRunner = [bool](Select-String -Path $runner -Pattern 'Invoke-VictoryWithoutPowerShellStderrError' -Quiet -ErrorAction Stop) } catch { }
}
if (-not $hasFixedRunner) { $runner = Join-Path $compatDir 'play-foxhound.ps1' }
if (-not (Test-Path -LiteralPath $runner -PathType Leaf)) { throw "No compatible Victory runner found: $runner" }
$engine = Join-Path $repoRoot 'target\release\victory.exe'
$sdkDir = Join-Path $repoRoot 'nvidia-sdk\Streamline\bin\x64'
$sdkNames = @('sl.interposer.dll','sl.common.dll','sl.dlss.dll','sl.dlss_g.dll','sl.reflex.dll','sl.pcl.dll','nvngx_dlss.dll','nvngx_dlssg.dll')
$menuPath = Join-Path $repoRoot 'victory-settings.txt'
$gamePathFile = Join-Path $repoRoot 'game_dir.txt'
$logDir = Join-Path $repoRoot 'falken-logs'
New-Item -ItemType Directory -Force -Path $logDir | Out-Null

function Find-MissingSdk {
    @($sdkNames | Where-Object { -not (Test-Path -LiteralPath (Join-Path $sdkDir $_) -PathType Leaf) })
}
function Resolve-GameExecutable([string]$value) {
    if (-not $value -and (Test-Path -LiteralPath $gamePathFile -PathType Leaf)) {
        $value = (Get-Content -LiteralPath $gamePathFile -TotalCount 1).Trim().Trim('"')
    }
    if (-not $value) { return $null }
    $value = $value.Trim().Trim('"')
    if (Test-Path -LiteralPath $value -PathType Container) { $value = Join-Path $value 'game_scarlett_master.exe' }
    if (-not (Test-Path -LiteralPath $value -PathType Leaf)) { return $null }
    if ((Split-Path -Leaf $value) -ine 'game_scarlett_master.exe') { return $null }
    $folder = Split-Path -Parent $value
    if (-not (Test-Path -LiteralPath (Join-Path $folder 'shaders.rpf') -PathType Leaf)) { return $null }
    return (Get-Item -LiteralPath $value).FullName
}
function Set-F1Values([string]$target, [string]$mode, [string]$dlssMode, [int]$fgCount, [int]$fpsValue) {
    $resValue = if ($mode -eq 'series-x') { '1080to1440' } else { '1440' }
    $fgEnabled = ($fgCount -eq 2)
    if ($fgEnabled -and $dlssMode -eq 'off') { throw 'DLSS Frame Generation requires DLSS. Choose Balanced, Quality or Performance.' }
    $set = [ordered]@{
        VICTORY_MENU_CONSOLE = $mode
        VICTORY_MENU_RES = $resValue
        VICTORY_MENU_DLSS = $dlssMode
        VICTORY_MENU_FRAMEGEN = $(if ($fgEnabled) { '2' } else { '0' })
        VICTORY_MENU_FG_TYPE = 'dlss'
        VICTORY_MENU_FPS = [string]$fpsValue
        VICTORY_DLSS = $(if ($dlssMode -eq 'off') { '0' } else { '1' })
        VICTORY_DLSS_MODE = $dlssMode
        VICTORY_FRAMEGEN = $(if ($fgEnabled) { '1' } else { '0' })
        VICTORY_FRAMEGEN_X = $(if ($fgEnabled) { '2' } else { '0' })
        VICTORY_FSR_FRAMEGEN = '0'
        VICTORY_FRAME_INTERVAL_US = [string][int][Math]::Round(1000000 / $fpsValue)
        VICTORY_THIN = '1'
    }
    $oldLines = if (Test-Path -LiteralPath $menuPath) { @(Get-Content -LiteralPath $menuPath) } else { @() }
    $result = New-Object 'System.Collections.Generic.List[string]'
    foreach ($line in $oldLines) {
        if ($line -match '^\s*(VICTORY_[A-Z0-9_]+)\s*=') {
            if ($set.Contains($Matches[1])) { continue }
        }
        $result.Add($line)
    }
    foreach ($key in $set.Keys) { $result.Add(('{0}={1}' -f $key, $set[$key])) }
    # A backup is made only the first time; keep unrelated saved F1 preferences unchanged.
    $backup = Join-Path $repoRoot 'victory-settings.before-framegen.bak'
    if ($oldLines.Count -gt 0 -and -not (Test-Path -LiteralPath $backup)) {
        Copy-Item -LiteralPath $menuPath -Destination $backup
    }
    $result.ToArray() | Set-Content -LiteralPath $menuPath -Encoding UTF8
}

$videoNames = @()
try { $videoNames = @(Get-CimInstance Win32_VideoController -ErrorAction Stop | ForEach-Object { $_.Name }) } catch { }
$gpuName = ($videoNames -join ', ')
$gpuSupported = $gpuName -match '(?i)RTX\s*(40\d\d|50\d\d)'
$hags = $null
try { $hags = (Get-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers' -Name HwSchMode -ErrorAction Stop).HwSchMode } catch { }
$missing = @(Find-MissingSdk)

Write-Host '===== FALKEN ORIGINAL VICTORY / FRAME GENERATION =====' -ForegroundColor Magenta
Write-Host ("Executable: {0} ({1})" -f $engine, $(if (Test-Path -LiteralPath $engine) { 'FOUND' } else { 'MISSING' }))
Write-Host "GPU: $gpuName"
Write-Host "HAGS setting (2=enabled, 1=disabled, missing=Windows default): $hags"
Write-Host "NVIDIA DLL folder: $sdkDir"
Write-Host "Missing NVIDIA DLLs: $(if ($missing.Count) { $missing -join ', ' } else { 'NONE' })"
Write-Host "Selected: $ConsoleMode, DLSS $Dlss, FG ${FrameGen}X (0=off), FPS cap $Fps"
$game = Resolve-GameExecutable $GameExe
Write-Host "Game files: $(if ($game) { $game } else { 'NOT SELECTED / INCOMPLETE' })"
if ($Check) {
    Write-Host 'Use the Falken launcher to adjust settings and start the runtime.'
    if ($gpuName -and -not $gpuSupported) { Write-Warning 'DLSS Frame Generation 2X requires an RTX 40-series or newer; confirm this is the main RTX 4060 PC.' }
    return
}
if (-not (Test-Path -LiteralPath $engine -PathType Leaf)) { throw "Missing $engine. Extract the entire ZIP." }
if (-not $game) { throw 'Select a game folder containing game_scarlett_master.exe AND shaders.rpf in the launcher.' }
if ($FrameGen -eq 2 -and $gpuName -and -not $gpuSupported) {
    throw 'This profile uses NVIDIA DLSS Frame Generation, requiring an RTX 40-series or newer. Select FG Off for an unsupported GPU.'
}
if ($FrameGen -eq 2 -and $hags -eq 1) {
    Write-Warning 'Windows HAGS is disabled. Enable Hardware-accelerated GPU scheduling in Windows Graphics settings and restart Windows.'
}
if ($Dlss -ne 'off') {
    if ($missing.Count) {
        Write-Host 'The original archive did not include NVIDIA Streamline DLLs. Downloading them from the original source...'
        $sdkHelper = Join-Path $repoRoot 'scripts\get-nvidia-sdks.ps1'
        if (-not (Test-Path -LiteralPath $sdkHelper -PathType Leaf)) { $sdkHelper = Join-Path $compatDir 'get-nvidia-sdks.ps1' }
        if (-not (Test-Path -LiteralPath $sdkHelper -PathType Leaf)) { throw 'NVIDIA SDK helper missing.' }
        & $sdkHelper -To (Join-Path $repoRoot 'nvidia-sdk')
        $missing = @(Find-MissingSdk)
        if ($missing.Count) { throw "Frame generation prerequisites are still missing: $($missing -join ', '). Check connectivity to the official NVIDIA Streamline release." }
    }
}
$gameFolder = Split-Path -Parent $game
$gameFolder | Set-Content -LiteralPath $gamePathFile -Encoding UTF8
Set-F1Values -target $game -mode $ConsoleMode -dlssMode $Dlss -fgCount $FrameGen -fpsValue $Fps

# Preserve the original runtime, source and game. We only configure the launcher and per-build F1 options.
$env:VICTORY_GAME_DIR = $gameFolder
if ($Dlss -ne 'off') { $env:VICTORY_STREAMLINE_DIR = $sdkDir }
$env:VICTORY_STREAMLINE_LOG = $logDir
$runArgs = @{
    Exe = $game
    Build = 'release'
    Dlss = $Dlss
    FgType = 'dlss'
    Fps = $Fps
}
if ($ConsoleMode -eq 'series-s') { $runArgs.SeriesS = $true }
else { $runArgs.Res = '1080to1440' }
if ($FrameGen -eq 2) { $runArgs.FrameGen = $true; $runArgs.FrameGenX = 2 }

Write-Host ''
Write-Host "Starting the original victory.exe using verified FrameGen=$FrameGen, DLSS=$Dlss..." -ForegroundColor Green
Write-Host 'Runtime logs: %LOCALAPPDATA%\victory\logs'
Write-Host 'To verify real generated frames, search the runtime log for: DLSS Frame Generation: ... frames shown'
if ($runner -like '*\FalkenLauncher\Compat\*') { $runArgs.RepoRoot = $repoRoot }
& $runner @runArgs
if ($LASTEXITCODE -and $LASTEXITCODE -ne 0) { Write-Warning "Victory exited with code $LASTEXITCODE. Check the last log under %LOCALAPPDATA%\victory\logs" }
