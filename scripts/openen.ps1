# Opent het dashboard als app-venster. Start de server eerst onzichtbaar op de achtergrond als die nog niet draait.
# Wordt gebruikt door de snelkoppeling "Garmin Dashboard".  -Achtergrond: alleen de server starten (voor opstarten met Windows).
param([switch]$Achtergrond)
$ErrorActionPreference = "Stop"
$root = Split-Path $PSScriptRoot -Parent
$port = if ($env:PORT) { $env:PORT } else { "8765" }
$url = "http://localhost:$port"
$py = Join-Path $root ".venv\Scripts\python.exe"
$data = Join-Path $root "data"

New-Item $data -ItemType Directory -Force | Out-Null
$logboek = Join-Path $data "openen.log"
function Write-Log($tekst) { Add-Content $logboek "$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')  $tekst" -Encoding UTF8 }
Write-Log "knop aangeklikt"

Add-Type -AssemblyName System.Windows.Forms
function Show-Fout($tekst) {
    Write-Log "fout: $tekst"
    $top = New-Object System.Windows.Forms.Form -Property @{ TopMost = $true }  # melding bovenop, niet achter andere vensters
    [System.Windows.Forms.MessageBox]::Show($top, $tekst, "Garmin Dashboard", "OK", "Error") | Out-Null
}

function Test-Draait {
    # Geen Invoke-WebRequest: die kan in Windows PowerShell blijven hangen op proxy-detectie.
    try {
        # 127.0.0.1, niet localhost: localhost probeert eerst IPv6 en de server luistert op IPv4 (2 s vertraging).
        $req = [System.Net.WebRequest]::Create("http://127.0.0.1:$port/api/profiles")
        $req.Proxy = $null
        $req.Timeout = 5000
        $res = $req.GetResponse()
        $ok = [int]$res.StatusCode -eq 200
        $res.Close()
        return $ok
    } catch { return $false }
}

function Open-Venster {
    if ($Achtergrond) { return }
    $edge = @("${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe", "$env:ProgramFiles\Microsoft\Edge\Application\msedge.exe") |
        Where-Object { Test-Path $_ } | Select-Object -First 1
    if ($edge) { Start-Process $edge "--app=$url --window-size=1280,860" } else { Start-Process $url }
    Write-Log "venster geopend"
}

if (Test-Draait) { Open-Venster; return }

# Installeren of bijwerken. Is de Python-omgeving er nog niet (of kapot na verplaatsen), dan in een zichtbaar
# venster zodat je de voortgang ziet; anders onzichtbaar (hooguit de frontend opnieuw bouwen na een update).
$start = Join-Path $root "start.ps1"
function Test-Backend {
    if (-not (Test-Path $py)) { return $false }
    $ErrorActionPreference = "Continue"  # Python-foutuitvoer mag hier het script niet stoppen
    & $py -c "import garmin_grafana, garmin_insights, dashboard" 2>&1 | Out-Null
    return $LASTEXITCODE -eq 0
}
$ok = Test-Backend
Write-Log "server draait niet; omgeving in orde: $ok"
$stijl = if ($ok) { "Hidden" } else { "Normal" }
$setup = Start-Process powershell -ArgumentList "-NoProfile", "-ExecutionPolicy", "Bypass", "-Command",
    "try { & '$start' -NoBuild -SetupOnly } catch { Write-Host `$_ -ForegroundColor Red; Read-Host 'Er ging iets mis. Druk op Enter om te sluiten'; exit 1 }" `
    -WindowStyle $stijl -Wait -PassThru
if ($setup.ExitCode -ne 0) { Show-Fout "Installeren is mislukt. Start .\start.ps1 in PowerShell om de foutmelding te zien."; exit 1 }

$env:PYTHONUTF8 = "1"
Write-Log "server starten"
Start-Process $py -ArgumentList "-m", "dashboard" -WorkingDirectory (Join-Path $root "backend") -WindowStyle Hidden `
    -RedirectStandardOutput (Join-Path $data "server.log") -RedirectStandardError (Join-Path $data "server-fouten.log")

# De eerste start na een installatie is trager (Python compileert alles eenmalig).
for ($i = 0; $i -lt 180; $i++) {
    if (Test-Draait) { Open-Venster; return }
    Start-Sleep -Milliseconds 500
}
Show-Fout "Het dashboard startte niet binnen 90 seconden. Kijk in data\server-fouten.log."
exit 1
