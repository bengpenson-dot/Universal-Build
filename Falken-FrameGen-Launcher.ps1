# Falken original Victory / Frame Generation UI. Windows PowerShell 5.1 compatible.
[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'
$appRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$prefPath = Join-Path $appRoot 'Falken-FrameGen-Preferences.json'
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
[System.Windows.Forms.Application]::EnableVisualStyles()

$magenta = [Drawing.Color]::FromArgb(255, 67, 144)
$dark = [Drawing.Color]::FromArgb(16, 17, 22)
$inputBack = [Drawing.Color]::FromArgb(32, 33, 40)
$white = [Drawing.Color]::FromArgb(241, 241, 246)

$prefs = [ordered]@{ game = ''; mode = 'Series S (720p internal)'; dlss = 'Balanced'; fg = '2X'; fps = '60' }
if (Test-Path -LiteralPath $prefPath) {
    try {
        $saved = (Get-Content -LiteralPath $prefPath -Raw | ConvertFrom-Json)
        foreach ($key in @('game','mode','dlss','fg','fps')) {
            if ($saved.$key) { $prefs[$key] = [string]$saved.$key }
        }
    } catch { }
}
if (-not $prefs.game -and (Test-Path -LiteralPath (Join-Path $appRoot 'game_dir.txt'))) {
    $folder = (Get-Content -LiteralPath (Join-Path $appRoot 'game_dir.txt') -TotalCount 1).Trim().Trim('"')
    if ($folder) { $prefs.game = Join-Path $folder 'game_scarlett_master.exe' }
}

$form = New-Object System.Windows.Forms.Form
$form.Text = 'FALKEN VICTORY | ORIGINAL BUILD / FRAME GENERATION'
$form.Size = New-Object System.Drawing.Size(690, 430)
$form.StartPosition = 'CenterScreen'
$form.FormBorderStyle = 'FixedSingle'
$form.MaximizeBox = $false
$form.BackColor = $dark
$form.ForeColor = $white
$form.Font = New-Object Drawing.Font('Segoe UI', 10)

function Add-Label([string]$text, [int]$x, [int]$y, [int]$width = 210) {
    $label = New-Object System.Windows.Forms.Label
    $label.Text = $text
    $label.Location = New-Object Drawing.Point($x, $y)
    $label.Size = New-Object Drawing.Size($width, 25)
    $label.ForeColor = $white
    $form.Controls.Add($label)
    return $label
}
function Add-Combo([string[]]$items, [string]$value, [int]$x, [int]$y, [int]$width = 280) {
    $c = New-Object System.Windows.Forms.ComboBox
    $c.DropDownStyle = 'DropDownList'
    $c.BackColor = $inputBack
    $c.ForeColor = $white
    $c.FlatStyle = 'Flat'
    $c.Location = New-Object Drawing.Point($x,$y)
    $c.Size = New-Object Drawing.Size($width, 29)
    [void]$c.Items.AddRange($items)
    if ($items -contains $value) { $c.SelectedItem = $value } else { $c.SelectedIndex = 0 }
    $form.Controls.Add($c)
    return $c
}
function Add-Button([string]$text, [int]$x, [int]$y, [int]$width = 195) {
    $b = New-Object System.Windows.Forms.Button
    $b.Text = $text
    $b.Location = New-Object Drawing.Point($x,$y)
    $b.Size = New-Object Drawing.Size($width, 42)
    $b.FlatStyle = 'Flat'
    $b.BackColor = $magenta
    $b.ForeColor = [Drawing.Color]::Black
    $form.Controls.Add($b)
    return $b
}

[void](Add-Label 'FALKEN CUSTOM VICTORY | RTX 4060' 22 15 560)
[void](Add-Label 'Select game_scarlett_master.exe (existing game files)' 22 51 575)
$gameBox = New-Object System.Windows.Forms.TextBox
$gameBox.Location = New-Object Drawing.Point(22,78)
$gameBox.Size = New-Object Drawing.Size(538,29)
$gameBox.BackColor = $inputBack
$gameBox.ForeColor = $white
$gameBox.Text = $prefs.game
$form.Controls.Add($gameBox)
$browse = Add-Button 'Browse...' 571 74 88
$browse.Height = 33
$browse.Add_Click({
    $dlg = New-Object System.Windows.Forms.OpenFileDialog
    $dlg.Title = 'Select game_scarlett_master.exe'
    $dlg.Filter = 'GTA game executable|game_scarlett_master.exe|Executable files (*.exe)|*.exe'
    if ($dlg.ShowDialog() -eq 'OK') { $gameBox.Text = $dlg.FileName }
})
[void](Add-Label 'Graphics profile' 22 126)
$modeBox = Add-Combo @('Series S (720p internal)','Series X (1080-to-1440)') $prefs.mode 22 151 305
[void](Add-Label 'DLSS' 357 126)
$dlssBox = Add-Combo @('Balanced','Quality','Performance','Off') $prefs.dlss 357 151 302
[void](Add-Label 'Frame Generation' 22 204)
$fgBox = Add-Combo @('2X','Off') $prefs.fg 22 229 305
[void](Add-Label 'FPS cap' 357 204)
$fpsBox = Add-Combo @('60','30','120') $prefs.fps 357 229 302

$launch = Add-Button 'SAVE & LAUNCH' 22 295 309
$doctor = Add-Button 'CHECK FRAME GEN' 357 295 302

$note = Add-Label 'Only the launcher and F1 graphics controls are updated. Game files are untouched.' 22 362 640
$note.ForeColor = [Drawing.Color]::Gray

function Save-Preferences {
    $values = [ordered]@{
        game = $gameBox.Text.Trim()
        mode = [string]$modeBox.SelectedItem
        dlss = [string]$dlssBox.SelectedItem
        fg = [string]$fgBox.SelectedItem
        fps = [string]$fpsBox.SelectedItem
    }
    $values | ConvertTo-Json | Set-Content -LiteralPath $prefPath -Encoding UTF8
    return $values
}
function Get-LaunchArgs($values,[bool]$check) {
    $ps1 = Join-Path $appRoot 'Falken-FrameGen-Start.ps1'
    $consoleVal = if ($values.mode -like '*Series X*') { 'series-x' } else { 'series-s' }
    $dlssVal = $values.dlss.ToLowerInvariant()
    $fgVal = if ($values.fg -eq '2X') { 2 } else { 0 }
    # Only paths returned by the file chooser or typed by the local user are allowed.
    $gameVal = $values.game.Replace('"','')
    $argv = ('-NoProfile -ExecutionPolicy Bypass -File "{0}" -GameExe "{1}" -ConsoleMode {2} -Dlss {3} -FrameGen {4} -Fps {5}' -f $ps1,$gameVal,$consoleVal,$dlssVal,$fgVal,$values.fps)
    if ($check) { $argv += ' -Check' }
    return $argv
}
function Start-ConsoleRun([bool]$check) {
    $values = Save-Preferences
    $psExe = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
    if (-not (Test-Path -LiteralPath $psExe)) { throw 'Windows PowerShell is unavailable.' }
    $arguments = Get-LaunchArgs $values $check
    # -NoExit keeps diagnostic output open, without fragile nested cmd.exe quoting.
    $arguments = '-NoExit ' + $arguments
    Start-Process -FilePath $psExe -ArgumentList $arguments -WorkingDirectory $appRoot
}
$launch.Add_Click({
    try {
        $values = Save-Preferences
        if ($values.fg -eq '2X' -and $values.dlss -eq 'Off') {
            [void][Windows.Forms.MessageBox]::Show('DLSS Frame Generation requires DLSS. Select Balanced, Quality or Performance.','Falken Frame Gen')
            return
        }
        if (-not (Test-Path -LiteralPath $values.game -PathType Leaf)) {
            [void][Windows.Forms.MessageBox]::Show('Select your existing game_scarlett_master.exe first.','Falken Frame Gen')
            return
        }
        Start-ConsoleRun $false
    } catch { [void][Windows.Forms.MessageBox]::Show($_.Exception.Message,'Falken launch error') }
})
$doctor.Add_Click({
    try { Start-ConsoleRun $true }
    catch { [void][Windows.Forms.MessageBox]::Show($_.Exception.Message,'Falken diagnostic error') }
})
[void]$form.ShowDialog()
