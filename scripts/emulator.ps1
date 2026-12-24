# CalcForm's own test emulator, headless and silent, on its own port (other sessions run emulators too: never touch
# those).   scripts\emulator.ps1 [-Stop] [-Window] [-Avd CalcForm_API30 [-Es2]] [-Gpu host|swiftshader_indirect]
# CalcForm_API30 = Android 11, the oldest supported: its image only offers OpenGL ES 3 with the GLESDynamicVersion feature.
# -Es2 leaves that out, to see the plain calculator (ui/Plain.kt).
param([switch]$Stop, [switch]$Window, [string]$Avd, [string]$Gpu, [switch]$Es2)
. "$PSScriptRoot\env.ps1"
$s = $CF_EMU_SERIAL
function Test-Up { [bool](@(& $CF_ADB devices) -match "^$s\s+(device|offline)") }
if ($Stop) { if (Test-Up) { & $CF_ADB -s $s emu kill | Out-Null; "stopped $s" }; return }
if (-not (Test-Up)) {
    $name = if ($Avd) { $Avd } else { $CF_AVD }
    if (-not $Gpu) { $Gpu = 'host' }
    $emuArgs = @('-avd', $name, '-port', ($s -replace '\D', ''), '-no-audio', '-no-boot-anim', '-no-snapshot', '-gpu', $Gpu)
    if ($name -match 'API30' -and -not $Es2) { $emuArgs += @('-feature', 'GLESDynamicVersion') }
    if (-not $Window) { $emuArgs += '-no-window' }
    Start-Process -FilePath $CF_EMU -ArgumentList $emuArgs -WindowStyle Hidden | Out-Null
    # A shell of a background session is idle priority, and so would be its emulator (CPU and disk): it would take
    # many minutes to boot. Below normal still leaves the PC to its user.
    foreach ($try in 1..10) {
        Start-Sleep 1
        $mine = @(Get-CimInstance Win32_Process -Filter "Name like 'qemu-system%' or Name='emulator.exe'" | Where-Object { $_.CommandLine -match "-port $($s -replace '\D', '')" })
        foreach ($m in $mine) { try { (Get-Process -Id $m.ProcessId).PriorityClass = 'BelowNormal' } catch { } }
        if ($mine.Count -ge 2) { break }
    }
}
$ErrorActionPreference = 'Continue'   # adb complains until the device shows up
$deadline = (Get-Date).AddMinutes(4)
do {
    Start-Sleep 2
    $up = "$(& $CF_ADB -s $s shell 'getprop sys.boot_completed; service check package' 2>$null)"
} until ($up -match '^1.*: found' -or (Get-Date) -gt $deadline)
if ($up -notmatch '^1') { throw 'emulator did not boot' }
"ready $s"
