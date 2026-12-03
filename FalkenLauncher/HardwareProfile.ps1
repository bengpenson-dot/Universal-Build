# Falken Victory Launcher - per-PC detection and conservative first-run recommendations.
# Windows PowerShell 5.1. No administrator rights, no network requests, no driver changes.
function Get-FalkenHardware {
    $info = [ordered]@{
        Gpu = 'Unknown GPU'; Vendor = 'Unknown'; VramMb = 0
        RamGb = 0; Cpu = 'Unknown CPU'; Cores = 0; Threads = 0
        DisplayWidth = 0; DisplayHeight = 0; Hags = 'Unknown'
    }
    try {
        $adapters = @(Get-CimInstance -ClassName Win32_VideoController -ErrorAction Stop |
            Where-Object { $_.Name -and $_.Name -notmatch 'Basic Display|Remote Display|Virtual Display' })
        if ($adapters.Count -gt 0) {
            $chosen = $adapters | Sort-Object -Property @{ Expression = {
                $n = [string]$_.Name
                if ($n -match '(?i)NVIDIA.+(RTX|GTX)|Radeon\s+RX|Intel.+Arc') { return 0 }
                if ($n -match '(?i)GeForce|NVIDIA|Radeon.+(Pro|Vega)') { return 1 }
                if ($n -match '(?i)Intel.+(UHD|Iris)|AMD.+Radeon\(TM\) Graphics') { return 3 }
                return 2
            }} | Select-Object -First 1
            $info.Gpu = [string]$chosen.Name
            # WMI AdapterRAM is a 32-bit field and unreliable for many >4 GB cards.
            # Treat its upper limit or implausible results as unknown rather than lying.
            $raw = 0
            try { $raw = [double]$chosen.AdapterRAM } catch { }
            if ($raw -ge (256 * 1MB) -and $raw -lt (4095 * 1MB)) {
                $info.VramMb = [int][Math]::Round($raw / 1MB)
            }
        }
    } catch { }
    if ($info.Gpu -match '(?i)NVIDIA|GeForce') { $info.Vendor = 'NVIDIA' }
    elseif ($info.Gpu -match '(?i)AMD|Radeon') { $info.Vendor = 'AMD' }
    elseif ($info.Gpu -match '(?i)Intel|Arc') { $info.Vendor = 'Intel' }

    # NVIDIA's own utility is more accurate than 32-bit WMI for dedicated VRAM.
    if ($info.Vendor -eq 'NVIDIA') {
        try {
            $smi = Get-Command -Name nvidia-smi.exe -ErrorAction SilentlyContinue
            $smiPath = if ($smi) { [string]$smi.Source } else { '' }
            if (-not $smiPath) {
                foreach ($guess in @("$env:WINDIR\System32\nvidia-smi.exe", "$env:ProgramFiles\NVIDIA Corporation\NVSMI\nvidia-smi.exe")) {
                    if (Test-Path -LiteralPath $guess -PathType Leaf) { $smiPath = $guess; break }
                }
            }
            if ($smiPath) {
                $memLine = @(& $smiPath '--query-gpu=memory.total' '--format=csv,noheader,nounits' 2>$null | Select-Object -First 1)
                if ($memLine.Count -gt 0) {
                    $number = [regex]::Match([string]$memLine[0], '^\s*(\d+)')
                    if ($number.Success) {
                        $v = [int]$number.Groups[1].Value
                        if ($v -ge 256 -and $v -le 131072) { $info.VramMb = $v }
                    }
                }
            }
        } catch { }
    }
    try {
        $computer = Get-CimInstance -ClassName Win32_ComputerSystem -ErrorAction Stop
        $info.RamGb = [Math]::Round(([double]$computer.TotalPhysicalMemory / 1GB), 1)
    } catch { }
    try {
        $processors = @(Get-CimInstance -ClassName Win32_Processor -ErrorAction Stop)
        if ($processors.Count -gt 0) {
            $info.Cpu = [string]$processors[0].Name
            foreach ($cpu in $processors) {
                $info.Cores += [int]$cpu.NumberOfCores
                $info.Threads += [int]$cpu.NumberOfLogicalProcessors
            }
        }
    } catch { }
    try {
        $screen = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
        $info.DisplayWidth = [int]$screen.Width
        $info.DisplayHeight = [int]$screen.Height
    } catch { }
    try {
        $v = (Get-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers' -Name HwSchMode -ErrorAction Stop).HwSchMode
        $info.Hags = if ($v -eq 2) { 'Enabled' } elseif ($v -eq 1) { 'Disabled' } else { 'Windows default' }
    } catch { }
    return $info
}
function Get-FalkenRecommendation {
    param([System.Collections.IDictionary]$Hardware)
    $gpu = [string]$Hardware['Gpu']
    $ram = [double]$Hardware['RamGb']
    $vram = [int]$Hardware['VramMb']
    $cores = [int]$Hardware['Cores']
    $mode = 'Series S (720p internal)'
    $dlss = 'Off'
    $fg = 'Off'
    $fps = '30'
    $notes = New-Object 'System.Collections.Generic.List[string]'
    if ($gpu -match '(?i)NVIDIA.+RTX\s*(20|30|40|50)\d\d') {
        $dlss = if ($vram -gt 0 -and $vram -le 4096) { 'Performance' } else { 'Balanced' }
        if ($gpu -match '(?i)RTX\s*(40|50)\d\d' -and $ram -ge 16 -and ($vram -eq 0 -or $vram -ge 6144) -and $Hardware['Hags'] -ne 'Disabled') {
            # Frame generation only when the GPU is in a compatible family.
            # Unknown VRAM may still be too small: warn and make it opt-in.
            if ($vram -ge 6144) { $fg = '2X' }
            else { [void]$notes.Add('VRAM not verified; Frame Generation left off.') }
        }
        if ($ram -ge 16 -and ($vram -eq 0 -or $vram -ge 6144) -and $cores -ge 6) { $fps = '60' }
        if ($vram -ge 10240 -and $ram -ge 24 -and [int]$Hardware['DisplayHeight'] -ge 1440) {
            $mode = 'Series X (1080-to-1440)'
        }
    } else {
        [void]$notes.Add('DLSS and NVIDIA Frame Generation disabled for this GPU.')
    }
    if ($ram -gt 0 -and $ram -lt 16) {
        $fps = '30'; $fg = 'Off'; $mode = 'Series S (720p internal)'
        [void]$notes.Add('Lower-memory PC: conservative 30 FPS baseline.')
    }
    if ($vram -gt 0 -and $vram -le 4096) {
        $fg = 'Off'; $mode = 'Series S (720p internal)'; $fps = '30'
        [void]$notes.Add('4 GB or less VRAM: low graphics baseline.')
    }
    if ($cores -gt 0 -and $cores -lt 4) { $fps = '30' }
    if ($gpu -eq 'Unknown GPU') { [void]$notes.Add('GPU detection unavailable; safe defaults only.') }
    return [ordered]@{ mode=$mode; dlss=$dlss; fg=$fg; fps=$fps; reason=($notes -join ' ') }
}
function Format-FalkenHardware {
    param([System.Collections.IDictionary]$Hardware)
    $vram = if ([int]$Hardware['VramMb'] -gt 0) { ('{0:N1} GB VRAM' -f ([double]$Hardware['VramMb'] / 1024)) } else { 'VRAM not reported' }
    $ram = if ([double]$Hardware['RamGb'] -gt 0) { ('{0} GB RAM' -f $Hardware['RamGb']) } else { 'RAM unknown' }
    $display = if ([int]$Hardware['DisplayWidth'] -gt 0) { ('{0}x{1}' -f $Hardware['DisplayWidth'], $Hardware['DisplayHeight']) } else { 'Display unknown' }
    return ('{0} | {1} | {2} | {3} | {4} cores | HAGS: {5}' -f $Hardware['Gpu'],$vram,$ram,$display,$Hardware['Cores'],$Hardware['Hags'])
}
