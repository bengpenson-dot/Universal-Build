# Falken Victory Launcher - launcher-only UI for the user's working recovered Victory build.
# Compatible with Windows PowerShell 5.1 + WPF. Does not replace the game runtime.
[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'
$script:launcherDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$script:defaultRoot = Split-Path -Parent $script:launcherDir
$script:machineData = Join-Path $env:LOCALAPPDATA 'FalkenVictoryLauncher'
New-Item -ItemType Directory -Path $script:machineData -Force | Out-Null
$script:runtimeSelectionFile = Join-Path $script:machineData 'selected-runtime.txt'
$script:legacyRuntimeSelectionFile = Join-Path $script:launcherDir 'selected-runtime.txt'
$script:hardware = $null
$script:recommended = $null
$script:appRoot = $script:defaultRoot
$script:settingsFile = ''
$script:runtimePath = ''
$script:gamePathFile = ''
$script:frameGenScript = ''
$script:usingIntegratedStart = $true
$script:logFiles = @()
$script:UI = @{}
function Set-BuildRoot([string]$buildRoot) {
    if (-not (Test-Path -LiteralPath $buildRoot -PathType Container)) { throw "Victory build folder does not exist: $buildRoot" }
    $script:appRoot = [IO.Path]::GetFullPath($buildRoot)
    # The same launcher ZIP can be copied to other PCs: no shared game paths or GPU defaults.
    $digest = [System.Security.Cryptography.SHA256]::Create()
    try { $sum = $digest.ComputeHash([System.Text.Encoding]::UTF8.GetBytes($script:appRoot.ToLowerInvariant())) }
    finally { $digest.Dispose() }
    $key = ([BitConverter]::ToString($sum) -replace '-', '').Substring(0,16).ToLowerInvariant()
    $profileDir = Join-Path $script:machineData 'Profiles'
    New-Item -ItemType Directory -Force -Path $profileDir | Out-Null
    $script:settingsFile = Join-Path $profileDir ("$key.json")
    $script:runtimePath = Join-Path $script:appRoot 'target\release\victory.exe'
    $script:gamePathFile = Join-Path $script:appRoot 'game_dir.txt'
}
function Find-ExistingBuildRoot {
    $roots = New-Object 'System.Collections.Generic.List[string]'
    foreach ($selectionFile in @($script:runtimeSelectionFile, $script:legacyRuntimeSelectionFile)) {
      if (Test-Path -LiteralPath $selectionFile -PathType Leaf) {
        $saved = ([IO.File]::ReadAllText($selectionFile)).Trim().Trim('"')
        if ($saved -and (Test-Path -LiteralPath $saved -PathType Leaf)) {
            if ((Split-Path -Leaf $saved) -ieq 'victory.exe') {
                $release = Split-Path -Parent $saved
                if ((Split-Path -Leaf $release) -ieq 'release' -and (Split-Path -Leaf (Split-Path -Parent $release)) -ieq 'target') {
                    return (Split-Path -Parent (Split-Path -Parent $release))
                }
            }
        }
      }
    }
    [void]$roots.Add($script:defaultRoot)
    [void]$roots.Add((Split-Path -Parent $script:defaultRoot))
    $desktop = [Environment]::GetFolderPath('Desktop')
    if ($desktop) {
        foreach ($name in @('uh','fuck','Falken-Victory','Victory')) { [void]$roots.Add((Join-Path $desktop $name)) }
    }
    foreach ($candidate in $roots) {
        if ($candidate -and (Test-Path -LiteralPath (Join-Path $candidate 'target\release\victory.exe') -PathType Leaf)) { return $candidate }
    }
    return $script:defaultRoot
}
Set-BuildRoot (Find-ExistingBuildRoot)

# Launcher v1.2: embedded fallback backend. No external Compat files are required.
function Initialize-EmbeddedBackend {
    $destRoot = Join-Path $env:LOCALAPPDATA 'FalkenVictoryLauncher\Compat-v1.2'
    if (-not (Test-Path -LiteralPath $destRoot -PathType Container)) {
        New-Item -ItemType Directory -Path $destRoot -Force | Out-Null
    }
    $embedded = @{
        'Falken-FrameGen-Start.ps1' = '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'
        'play-foxhound.ps1' = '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'
        'get-nvidia-sdks.ps1' = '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'
    }
    foreach ($name in $embedded.Keys) {
        $dest = Join-Path $destRoot $name
        if (Test-Path -LiteralPath $dest -PathType Leaf) { continue }
        $bytes = [Convert]::FromBase64String($embedded[$name])
        $memory = [System.IO.MemoryStream]::new([byte[]]$bytes)
        $stream = [System.IO.Compression.GzipStream]::new($memory,[System.IO.Compression.CompressionMode]::Decompress)
        $output = [System.IO.MemoryStream]::new()
        try { $stream.CopyTo($output); [System.IO.File]::WriteAllBytes($dest,$output.ToArray()) }
        finally { $output.Dispose();$stream.Dispose();$memory.Dispose() }
    }
    $script:frameGenScript = Join-Path $destRoot 'Falken-FrameGen-Start.ps1'
    $script:usingIntegratedStart = $true
}

Initialize-EmbeddedBackend


Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase
Add-Type -AssemblyName System.Windows.Forms
[System.Windows.Forms.Application]::EnableVisualStyles()
$hardwareScript = Join-Path $script:launcherDir 'HardwareProfile.ps1'
if (-not (Test-Path -LiteralPath $hardwareScript -PathType Leaf)) { throw "Hardware detection component missing: $hardwareScript" }
. $hardwareScript
$script:hardware = Get-FalkenHardware
$script:recommended = Get-FalkenRecommendation -Hardware $script:hardware

try {
    $xamlPath = Join-Path $script:launcherDir 'Main.xaml'
    [xml]$xml = Get-Content -LiteralPath $xamlPath -Raw -Encoding UTF8
    $reader = New-Object System.Xml.XmlNodeReader -ArgumentList $xml
    try { $script:window = [Windows.Markup.XamlReader]::Load($reader) }
    finally { $reader.Close() }
} catch {
    [System.Windows.Forms.MessageBox]::Show(('Falken launcher UI could not load: ' + $_.Exception.Message), 'Falken launcher error') | Out-Null
    exit 1
}

$names = @(
    'NavPlay','NavFiles','NavTools','NavLogs','NavSettings',
    'PagePlay','PageFiles','PageTools','PageLogs','PageSettings',
    'PlayRuntimePath','PlayGamePath','PlaySummary','PlayWarning','PlayLaunch','PlaySettings','PlayCheck',
    'GamePath','BrowseGame','OpenGame','SaveGame','GameStatus','FileRuntimePath','BrowseRuntime','PlayBrowseRuntime','OpenBuildFolder','CheckFiles',
    'ToolsDetails','ToolCheck','ToolRefresh','ToolBuild','ToolNvidia',
    'LogsRefresh','LogsOpenDir','LogsOpenFile','LogList','LogPreview',
    'ConsoleMode','DlssMode','FgMode','FpsMode','SettingsSave','SettingsLaunch','SettingsOpenDir','FooterStatus',
    'PlayHardware','SettingsHardware','PlayAutoDetect','SettingsAutoDetect','HardwareNote','SidebarMachine'
)
foreach ($n in $names) {
    $node = $script:window.FindName($n)
    if ($null -eq $node) { throw "Missing named UI control: $n" }
    $script:UI[$n] = $node
}

function Get-SavedPreferences {
    $p = [ordered]@{ game=''; mode=[string]$script:recommended['mode']; dlss=[string]$script:recommended['dlss']; fg=[string]$script:recommended['fg']; fps=[string]$script:recommended['fps'] }
    $settingsSource = $script:settingsFile
    if (-not (Test-Path -LiteralPath $settingsSource -PathType Leaf)) {
        # Import a v1.2 preference only when this PC can actually find its saved game.
        $legacy = Join-Path $script:appRoot 'Falken-FrameGen-Preferences.json'
        if (Test-Path -LiteralPath $legacy -PathType Leaf) {
            try {
                $legacyRecord = Get-Content -LiteralPath $legacy -Raw | ConvertFrom-Json
                if ($legacyRecord.game -and (Test-Path -LiteralPath ([string]$legacyRecord.game) -PathType Leaf)) {
                    $settingsSource = $legacy
                }
            } catch { }
        }
    }
    if (Test-Path -LiteralPath $settingsSource -PathType Leaf) {
        try {
            $old = Get-Content -LiteralPath $settingsSource -Raw | ConvertFrom-Json
            foreach ($k in @('game','mode','dlss','fg','fps')) {
                if (($null -ne $old.$k) -and ([string]$old.$k).Length -gt 0) { $p[$k] = [string]$old.$k }
            }
            # Do not reuse another PC's game path copied inside a build archive.
            if ($p['game'] -and -not (Test-Path -LiteralPath $p['game'] -PathType Leaf)) { $p['game'] = '' }
        } catch { }
    }
    if (-not $p['game'] -and (Test-Path -LiteralPath $script:gamePathFile -PathType Leaf)) {
        try {
            $candidate = [string](Get-Content -LiteralPath $script:gamePathFile -TotalCount 1)
            $candidate = $candidate.Trim().Trim('"')
            if ($candidate) {
                $possible = Join-Path $candidate 'game_scarlett_master.exe'
                if (Test-Path -LiteralPath $possible -PathType Leaf) { $p['game'] = $possible }
            }
        } catch { }
    }
    return $p
}

function Set-Choice {
    param([string]$Name, [string]$Value)
    $combo = $script:UI[$Name]
    foreach ($entry in $combo.Items) {
        if ([string]$entry.Content -eq $Value) { $combo.SelectedItem = $entry; return }
    }
    $combo.SelectedIndex = 0
}
function Get-Choice {
    param([string]$Name)
    $combo = $script:UI[$Name]
    if ($null -eq $combo.SelectedItem) { return '' }
    return [string]$combo.SelectedItem.Content
}
function Read-CurrentValues {
    return [ordered]@{
        game = [string]$script:UI['GamePath'].Text.Trim()
        mode = Get-Choice 'ConsoleMode'
        dlss = Get-Choice 'DlssMode'
        fg = Get-Choice 'FgMode'
        fps = Get-Choice 'FpsMode'
    }
}
function Set-Status {
    param([string]$Value)
    $script:UI['FooterStatus'].Text = $Value
}
function Test-Game {
    param([string]$Path)
    if ([string]::IsNullOrWhiteSpace($Path)) { return 'Select game_scarlett_master.exe first.' }
    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) { return 'Game executable not found.' }
    if ((Split-Path -Leaf $Path) -ine 'game_scarlett_master.exe') { return 'Select game_scarlett_master.exe, not another executable.' }
    $dir = Split-Path -Parent $Path
    if (-not (Test-Path -LiteralPath (Join-Path $dir 'shaders.rpf') -PathType Leaf)) { return 'The selected game folder is missing shaders.rpf (required by the existing Falken startup script).' }
    return ''
}
function Refresh-Play {
    $data = Read-CurrentValues
    $script:UI['PlayRuntimePath'].Text = $script:runtimePath
    $script:UI['FileRuntimePath'].Text = $script:runtimePath
    $script:UI['PlayGamePath'].Text = $data['game']
    $script:UI['PlaySummary'].Text = ("{0}  |  DLSS {1}  |  Frame Generation {2}  |  {3} FPS cap" -f $data['mode'],$data['dlss'],$data['fg'],$data['fps'])
    $script:UI['PlayHardware'].Text = Format-FalkenHardware -Hardware $script:hardware
    $script:UI['SettingsHardware'].Text = Format-FalkenHardware -Hardware $script:hardware
    $script:UI['SidebarMachine'].Text = ('{0} | Per-PC profile' -f $script:hardware['Vendor'])
    $script:UI['HardwareNote'].Text = ('Recommended: {0}, DLSS {1}, Frame Generation {2}, {3} FPS. {4}' -f $script:recommended['mode'],$script:recommended['dlss'],$script:recommended['fg'],$script:recommended['fps'],$script:recommended['reason'])
    $warn = Test-Game -Path $data['game']
    if (-not (Test-Path -LiteralPath $script:runtimePath -PathType Leaf)) {
        $warn = 'Victory runtime not found. Click Browse Victory.exe and select target\release\victory.exe from the working build.'
    } elseif (-not (Test-Path -LiteralPath $script:frameGenScript -PathType Leaf)) {
        $warn = 'Launcher backend unavailable. Click Launch to attempt automatic repair.'
    }
    $script:UI['PlayWarning'].Text = $warn
    $script:UI['GameStatus'].Text = $(if ($warn) { $warn } else { 'Game and Victory runtime found.' })
}
function Select-VictoryRuntime {
    $dialog = New-Object System.Windows.Forms.OpenFileDialog
    $dialog.Title = 'Choose your existing target\release\victory.exe'
    $dialog.Filter = 'Victory runtime (victory.exe)|victory.exe|Executable (*.exe)|*.exe'
    $dialog.CheckFileExists = $true
    if (Test-Path -LiteralPath $script:runtimePath -PathType Leaf) { $dialog.FileName = $script:runtimePath }
    if ($dialog.ShowDialog() -ne [System.Windows.Forms.DialogResult]::OK) { return }
    $candidate = $dialog.FileName
    if ((Split-Path -Leaf $candidate) -ine 'victory.exe') { throw 'Choose the Victory executable named victory.exe.' }
    $releaseDir = Split-Path -Parent $candidate
    $targetDir = Split-Path -Parent $releaseDir
    if ((Split-Path -Leaf $releaseDir) -ine 'release' -or (Split-Path -Leaf $targetDir) -ine 'target') {
        throw 'Choose victory.exe inside the build target\release folder. It must be the existing compiled game runtime.'
    }
    $buildRoot = Split-Path -Parent $targetDir
    Set-BuildRoot $buildRoot
    [IO.File]::WriteAllText($script:runtimeSelectionFile, $script:runtimePath, [Text.UTF8Encoding]::new($false))
    $existingGame = [string]$script:UI['GamePath'].Text
    $prefs = Get-SavedPreferences
    if ($prefs['game']) { $script:UI['GamePath'].Text = [string]$prefs['game'] }
    elseif ($existingGame) { $script:UI['GamePath'].Text = $existingGame }
    Set-Choice 'ConsoleMode' ([string]$prefs['mode'])
    Set-Choice 'DlssMode' ([string]$prefs['dlss'])
    Set-Choice 'FgMode' ([string]$prefs['fg'])
    Set-Choice 'FpsMode' ([string]$prefs['fps'])
    Refresh-Play
    Set-Status ('Using existing build: ' + $script:appRoot)
}
function Save-Preferences {
    $v = Read-CurrentValues
    # Save only on deliberate action; don't overwrite the runtime's unrelated F1 values.
    # Saved only on this Windows account, for this particular build path.
    $v['hardware_gpu'] = [string]$script:hardware['Gpu']
    $v['hardware_ram_gb'] = [double]$script:hardware['RamGb']
    $json = $v | ConvertTo-Json -Depth 3
    $temp = $script:settingsFile + '.tmp'
    try {
        [System.IO.File]::WriteAllText($temp, $json, ([System.Text.UTF8Encoding]::new($false)))
        Move-Item -LiteralPath $temp -Destination $script:settingsFile -Force
    } finally {
        if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Force -ErrorAction SilentlyContinue }
    }
    Refresh-Play
    Set-Status 'Settings saved. Runtime graphics settings apply when you launch.'
    return $v
}
function Show-Error {
    param([string]$Message)
    [System.Windows.MessageBox]::Show($script:window, $Message, 'Falken Victory Launcher', [System.Windows.MessageBoxButton]::OK, [System.Windows.MessageBoxImage]::Error) | Out-Null
    Set-Status $Message
}
function Show-Page {
    param([string]$Selected)
    foreach ($page in @('Play','Files','Tools','Logs','Settings')) {
        $script:UI["Page$page"].Visibility = $(if ($page -eq $Selected) { 'Visible' } else { 'Collapsed' })
        $script:UI["Nav$page"].Background = $(if ($page -eq $Selected) { '#38204E' } else { 'Transparent' })
        $script:UI["Nav$page"].Foreground = $(if ($page -eq $Selected) { '#FF8FBC' } else { '#C5B1D9' })
    }
    if ($Selected -eq 'Play') { Refresh-Play }
    if ($Selected -eq 'Files') { Refresh-Play }
    if ($Selected -eq 'Tools') { Update-Tools }
    if ($Selected -eq 'Logs') { Update-Logs }
}
function Open-Directory {
    param([string]$Dir)
    if (-not (Test-Path -LiteralPath $Dir -PathType Container)) { throw "Folder not found: $Dir" }
    Start-Process -FilePath explorer.exe -ArgumentList ('"{0}"' -f $Dir)
}
function Start-OriginalFrameGen {
    param([bool]$CheckOnly)
    if (-not (Test-Path -LiteralPath $script:frameGenScript -PathType Leaf)) { Initialize-EmbeddedBackend }
    if (-not (Test-Path -LiteralPath $script:frameGenScript -PathType Leaf)) { throw 'The embedded launcher backend could not be created; check LOCALAPPDATA folder permissions.' }
    $values = Read-CurrentValues
    if (-not $CheckOnly) {
        # Explicit advanced choices are possible, but don't silently attempt DLSS on other GPU vendors.
        if ($values['dlss'] -ne 'Off' -and $script:hardware['Vendor'] -ne 'NVIDIA') {
            throw ('DLSS is NVIDIA-only; detected: ' + $script:hardware['Gpu'] + '. Choose DLSS Off or use Auto-detect.')
        }
        if ($values['fg'] -eq '2X' -and $script:hardware['Gpu'] -notmatch '(?i)RTX\s*(40|50)\d\d') {
            throw ('NVIDIA DLSS Frame Generation 2X is not supported on this detected GPU: ' + $script:hardware['Gpu'])
        }
        $problem = Test-Game -Path $values['game']
        if ($problem) { throw $problem }
        if (-not (Test-Path -LiteralPath $script:runtimePath -PathType Leaf)) { throw "Missing original runtime: $script:runtimePath" }
        if (($values['fg'] -eq '2X') -and ($values['dlss'] -eq 'Off')) { throw 'Frame Generation 2X requires DLSS. Choose Quality, Balanced, or Performance.' }
    }
    $values = Save-Preferences
    $mode = if ($values['mode'] -like '*Series X*') { 'series-x' } else { 'series-s' }
    $fg = if ($values['fg'] -eq '2X') { '2' } else { '0' }
    $dlss = $values['dlss'].ToLowerInvariant()
    $fps = $values['fps']
    $psexe = Join-Path $PSHOME 'powershell.exe'
    if (-not (Test-Path -LiteralPath $psexe)) { throw 'Windows PowerShell executable was not found.' }
    # Windows command lines preserve quoted paths (spaces in user's profile/game directory).
    # Double quotes cannot appear in valid Windows file names; validate before insertion.
    if ($values['game'].Contains('"')) { throw 'The game path contains an invalid double-quote character.' }
    $argumentLine = ('-NoExit -NoProfile -ExecutionPolicy Bypass -File "{0}" -GameExe "{1}" -ConsoleMode {2} -Dlss {3} -FrameGen {4} -Fps {5}' -f $script:frameGenScript, $values['game'], $mode, $dlss, $fg, $fps)
    if ($script:usingIntegratedStart) { $argumentLine += (' -AppRoot "{0}"' -f $script:appRoot) }
    if ($CheckOnly) { $argumentLine += ' -Check' }
    Start-Process -FilePath $psexe -ArgumentList $argumentLine -WorkingDirectory $script:appRoot -ErrorAction Stop | Out-Null
    Set-Status $(if ($CheckOnly) { 'Diagnostics opened in PowerShell.' } else { 'Victory launch started in a separate PowerShell window.' })
}
function Apply-Recommendation {
    $script:hardware = Get-FalkenHardware
    $script:recommended = Get-FalkenRecommendation -Hardware $script:hardware
    Set-Choice 'ConsoleMode' ([string]$script:recommended['mode'])
    Set-Choice 'DlssMode' ([string]$script:recommended['dlss'])
    Set-Choice 'FgMode' ([string]$script:recommended['fg'])
    Set-Choice 'FpsMode' ([string]$script:recommended['fps'])
    Refresh-Play
    Set-Status 'Detected this PC and applied conservative graphics recommendations. Save to keep these values.'
}
function Update-Tools {
    $missing = @()
    foreach ($f in @('sl.interposer.dll','sl.common.dll','sl.dlss.dll','sl.dlss_g.dll','sl.reflex.dll','sl.pcl.dll','nvngx_dlss.dll','nvngx_dlssg.dll')) {
        if (-not (Test-Path -LiteralPath (Join-Path $script:appRoot ('nvidia-sdk\Streamline\bin\x64\' + $f)) -PathType Leaf)) { $missing += $f }
    }
    $gpu = Format-FalkenHardware -Hardware $script:hardware
    $runtimeStatus = if (Test-Path -LiteralPath $script:runtimePath -PathType Leaf) { 'FOUND' } else { 'MISSING' }
    $sdkStatus = if ($missing.Count -eq 0) { 'NVIDIA Streamline DLLs present' } else { ("{0} NVIDIA DLLs missing (original Falken script can download these)" -f $missing.Count) }
    $script:UI['ToolsDetails'].Text = "Build: $runtimeStatus`nGPU: $gpu`n$sdkStatus`n`nRuntime: $script:runtimePath"
}
function Update-Logs {
    $script:logFiles = @()
    $script:UI['LogList'].Items.Clear()
    $dirs = @((Join-Path $env:LOCALAPPDATA 'victory\logs'), (Join-Path $script:appRoot 'falken-logs'))
    $found = @()
    foreach ($folder in $dirs) {
        if (Test-Path -LiteralPath $folder -PathType Container) {
            $found += @(Get-ChildItem -LiteralPath $folder -Filter '*.log' -File -ErrorAction SilentlyContinue)
        }
    }
    $found = @($found | Sort-Object LastWriteTime -Descending | Select-Object -First 60)
    foreach ($f in $found) {
        $script:logFiles += $f.FullName
        [void]$script:UI['LogList'].Items.Add(('{0:MM-dd HH:mm:ss}  {1}' -f $f.LastWriteTime, $f.Name))
    }
    if ($script:logFiles.Count -gt 0) {
        $script:UI['LogList'].SelectedIndex = 0
    } else {
        $script:UI['LogPreview'].Text = 'No runtime logs yet. Logs will appear after a launch.'
    }
}
function Preview-Log {
    $i = $script:UI['LogList'].SelectedIndex
    if ($i -lt 0 -or $i -ge $script:logFiles.Count) { return }
    try {
        $last = @(Get-Content -LiteralPath $script:logFiles[$i] -Tail 120 -ErrorAction Stop)
        $script:UI['LogPreview'].Text = ($last -join [Environment]::NewLine)
        $script:UI['LogPreview'].ScrollToEnd()
    } catch { $script:UI['LogPreview'].Text = "Could not read log: $($_.Exception.Message)" }
}
function Try-Action {
    param([scriptblock]$Action)
    try { & $Action }
    catch { Show-Error -Message $_.Exception.Message }
}

# Populate UI from the currently working Falken launcher preferences. Preserve defaults unless saved.
$prefs = Get-SavedPreferences
$script:UI['GamePath'].Text = [string]$prefs['game']
Set-Choice 'ConsoleMode' ([string]$prefs['mode'])
Set-Choice 'DlssMode' ([string]$prefs['dlss'])
Set-Choice 'FgMode' ([string]$prefs['fg'])
Set-Choice 'FpsMode' ([string]$prefs['fps'])
Refresh-Play

$script:UI['NavPlay'].Add_Click({ Show-Page 'Play' })
$script:UI['NavFiles'].Add_Click({ Show-Page 'Files' })
$script:UI['NavTools'].Add_Click({ Show-Page 'Tools' })
$script:UI['NavLogs'].Add_Click({ Show-Page 'Logs' })
$script:UI['NavSettings'].Add_Click({ Show-Page 'Settings' })
$script:UI['PlaySettings'].Add_Click({ Show-Page 'Settings' })
$script:UI['PlayCheck'].Add_Click({ Show-Page 'Tools' })
$script:UI['PlayAutoDetect'].Add_Click({ Try-Action { Apply-Recommendation } })
$script:UI['SettingsAutoDetect'].Add_Click({ Try-Action { Apply-Recommendation } })
$script:UI['PlayLaunch'].Add_Click({ Try-Action { Start-OriginalFrameGen -CheckOnly $false } })
$script:UI['SettingsLaunch'].Add_Click({ Try-Action { Start-OriginalFrameGen -CheckOnly $false } })
$script:UI['SettingsSave'].Add_Click({ Try-Action { $null = Save-Preferences } })
$script:UI['SaveGame'].Add_Click({ Try-Action { $null = Save-Preferences } })
$script:UI['SettingsOpenDir'].Add_Click({ Try-Action { Open-Directory (Split-Path -Parent $script:settingsFile) } })
$script:UI['BrowseRuntime'].Add_Click({ Try-Action { Select-VictoryRuntime } })
$script:UI['PlayBrowseRuntime'].Add_Click({ Try-Action { Select-VictoryRuntime } })
$script:UI['BrowseGame'].Add_Click({
    Try-Action {
        $dialog = New-Object System.Windows.Forms.OpenFileDialog
        $dialog.Title = 'Select game_scarlett_master.exe'
        $dialog.Filter = 'Game executable (game_scarlett_master.exe)|game_scarlett_master.exe|All executables (*.exe)|*.exe'
        $dialog.CheckFileExists = $true
        $existing = [string]$script:UI['GamePath'].Text
        if (Test-Path -LiteralPath $existing -PathType Leaf) { $dialog.FileName = $existing }
        if ($dialog.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) {
            $script:UI['GamePath'].Text = $dialog.FileName
            Refresh-Play
            Set-Status 'Game path selected. Press Save game location to keep it.'
        }
    }
})
$script:UI['OpenGame'].Add_Click({ Try-Action { $game = [string]$script:UI['GamePath'].Text; Open-Directory (Split-Path -Parent $game) } })
$script:UI['OpenBuildFolder'].Add_Click({ Try-Action { Open-Directory (Split-Path -Parent $script:runtimePath) } })
$script:UI['CheckFiles'].Add_Click({
    Try-Action {
        Refresh-Play
        $msg = if ($script:UI['PlayWarning'].Text) { $script:UI['PlayWarning'].Text } else { 'Victory executable and selected game files are present.' }
        [System.Windows.MessageBox]::Show($script:window, $msg, 'File verification') | Out-Null
    }
})
$script:UI['ToolCheck'].Add_Click({ Try-Action { Start-OriginalFrameGen -CheckOnly $true } })
$script:UI['ToolRefresh'].Add_Click({ Try-Action { Update-Tools } })
$script:UI['ToolBuild'].Add_Click({
    Try-Action {
        $cmd = Join-Path $script:appRoot 'BUILD-FALKEN.cmd'
        if (-not (Test-Path -LiteralPath $cmd -PathType Leaf)) { throw 'BUILD-FALKEN.cmd not present in this build.' }
        $result = [System.Windows.MessageBox]::Show($script:window, 'Run the original build script? This can recompile target\release\victory.exe. Your current working build will be kept only if you back it up first.', 'Confirm optional rebuild', [System.Windows.MessageBoxButton]::YesNo, [System.Windows.MessageBoxImage]::Warning)
        if ($result -eq [System.Windows.MessageBoxResult]::Yes) {
            Start-Process -FilePath 'cmd.exe' -ArgumentList ('/k ""{0}""' -f $cmd) -WorkingDirectory $script:appRoot
        }
    }
})
$script:UI['ToolNvidia'].Add_Click({
    Try-Action {
        $cmd = Join-Path $script:appRoot 'Get-NVIDIA-DLSS.cmd'
        if (-not (Test-Path -LiteralPath $cmd -PathType Leaf)) { throw 'Get-NVIDIA-DLSS.cmd not found in this build.' }
        Start-Process -FilePath 'cmd.exe' -ArgumentList ('/k ""{0}""' -f $cmd) -WorkingDirectory $script:appRoot
    }
})
$script:UI['LogsRefresh'].Add_Click({ Try-Action { Update-Logs } })
$script:UI['LogsOpenDir'].Add_Click({
    Try-Action {
        $d = Join-Path $env:LOCALAPPDATA 'victory\logs'
        if (-not (Test-Path -LiteralPath $d -PathType Container)) { New-Item -ItemType Directory -Force -Path $d | Out-Null }
        Open-Directory $d
    }
})
$script:UI['LogsOpenFile'].Add_Click({
    Try-Action {
        $idx = $script:UI['LogList'].SelectedIndex
        if ($idx -ge 0 -and $idx -lt $script:logFiles.Count) { Start-Process -FilePath notepad.exe -ArgumentList ('"{0}"' -f $script:logFiles[$idx]) }
    }
})
$script:UI['LogList'].Add_SelectionChanged({ Preview-Log })
$script:UI['ConsoleMode'].Add_SelectionChanged({ Refresh-Play })
$script:UI['DlssMode'].Add_SelectionChanged({ Refresh-Play })
$script:UI['FgMode'].Add_SelectionChanged({ Refresh-Play })
$script:UI['FpsMode'].Add_SelectionChanged({ Refresh-Play })
$script:UI['GamePath'].Add_TextChanged({ Refresh-Play })

Show-Page 'Play'
[void]$script:window.ShowDialog()
