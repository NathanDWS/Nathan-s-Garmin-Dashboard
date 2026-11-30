# Maakt de knop "Garmin Dashboard" op je bureaublad en in het Startmenu (plus "Garmin Dashboard stoppen").
# Eenmalig draaien; opnieuw draaien als je de map verplaatst.   -MetWindows: start de server ook als je inlogt,
# zodat het ophalen om 07:00 altijd gebeurt.
param([switch]$MetWindows, [switch]$ZonderWindows)
$ErrorActionPreference = "Stop"
$root = Split-Path $PSScriptRoot -Parent
$icon = Join-Path $root "scripts\dashboard.ico"
$shell = New-Object -ComObject WScript.Shell

function New-Snelkoppeling($pad, $script, $extra = "") {
    $lnk = $shell.CreateShortcut($pad)
    $lnk.TargetPath = "$env:WINDIR\System32\WindowsPowerShell\v1.0\powershell.exe"
    $lnk.Arguments = "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$(Join-Path $root "scripts\$script")`" $extra".Trim()
    $lnk.WorkingDirectory = $root
    $lnk.IconLocation = "$icon,0"
    $lnk.WindowStyle = 7  # geminimaliseerd: geen flits van een zwart venster
    $lnk.Save()
}

$desktop = [Environment]::GetFolderPath("Desktop")
$menu = Join-Path ([Environment]::GetFolderPath("Programs")) "Garmin Dashboard"
New-Item $menu -ItemType Directory -Force | Out-Null

New-Snelkoppeling (Join-Path $desktop "Garmin Dashboard.lnk") "openen.ps1"
New-Snelkoppeling (Join-Path $menu "Garmin Dashboard.lnk") "openen.ps1"
New-Snelkoppeling (Join-Path $menu "Garmin Dashboard stoppen.lnk") "stoppen.ps1"
Write-Host "Knop 'Garmin Dashboard' staat op je bureaublad en in het Startmenu."

$opstart = Join-Path ([Environment]::GetFolderPath("Startup")) "Garmin Dashboard (achtergrond).lnk"
if ($MetWindows) {
    New-Snelkoppeling $opstart "openen.ps1" "-Achtergrond"
    Write-Host "Het dashboard start voortaan op de achtergrond als je inlogt."
} elseif ($ZonderWindows -and (Test-Path $opstart)) {
    Remove-Item $opstart
    Write-Host "Het dashboard start niet meer automatisch met Windows."
}
