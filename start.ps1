# Start het Garmin-dashboard in dit venster.  Gebruik:  .\start.ps1   (of  -NoBuild / -NoBrowser / -SetupOnly)
# Liever met één klik? Draai eenmalig  .\scripts\snelkoppeling-maken.ps1  voor een knop op je bureaublad.
param([switch]$NoBuild, [switch]$NoBrowser, [switch]$SetupOnly)
$ErrorActionPreference = "Stop"
$root = $PSScriptRoot
Set-Location $root

$py = Join-Path $root ".venv\Scripts\python.exe"

function Test-Backend {
    if (-not (Test-Path $py)) { return $false }
    # Na het verplaatsen van de map wijst de omgeving nog naar de oude plek; dan faalt deze import.
    $ErrorActionPreference = "Continue"  # Python-foutuitvoer mag hier het script niet stoppen
    & $py -c "import garmin_grafana, garmin_insights, dashboard" 2>&1 | Out-Null
    return $LASTEXITCODE -eq 0
}

if (-not (Test-Backend)) {
    if (-not (Get-Command python -ErrorAction SilentlyContinue)) { throw "Python 3.12 of nieuwer is nodig: https://www.python.org/downloads/" }
    Write-Host "Python-omgeving installeren (eenmalig, duurt een paar minuten)..."
    if (Test-Path ".venv") { Remove-Item ".venv" -Recurse -Force }
    python -m venv .venv
    & $py -m pip install --quiet --upgrade pip
    & $py -m pip install --quiet -e backend/vendor/garmin_grafana -e backend/vendor/garmin_insights -e backend
    if (-not (Test-Backend)) {
        Remove-Item ".venv" -Recurse -Force -ErrorAction SilentlyContinue  # zodat de volgende start het opnieuw probeert
        throw "Installeren van de backend is mislukt."
    }
}

if (-not (Test-Path ".env")) {
    Copy-Item ".env.example" ".env"
    Write-Host "Bestand .env aangemaakt. Zet je ANTHROPIC_API_KEY erin voor de coach (optioneel)."
}

$dist = "frontend\dist\index.html"
$stale = (Test-Path $dist) -and (Get-ChildItem "frontend\src", "frontend\index.html" -Recurse -File |
    Where-Object { $_.LastWriteTime -gt (Get-Item $dist).LastWriteTime } | Select-Object -First 1)
if (-not $NoBuild -or -not (Test-Path $dist) -or $stale) {
    if (-not (Get-Command npm -ErrorAction SilentlyContinue)) { throw "Node.js 20 of nieuwer is nodig: https://nodejs.org/" }
    Write-Host "Frontend bouwen..."
    Push-Location frontend
    try {
        if (-not (Test-Path "node_modules")) { npm ci --no-audit --no-fund; if ($LASTEXITCODE -ne 0) { throw "npm ci mislukt" } }
        npm run build; if ($LASTEXITCODE -ne 0) { throw "Frontend bouwen mislukt" }
    } finally { Pop-Location }
}

if ($SetupOnly) { return }

$port = if ($env:PORT) { $env:PORT } else { "8765" }
if (-not $NoBrowser) { Start-Job -ScriptBlock { param($p) Start-Sleep 3; Start-Process "http://localhost:$p" } -ArgumentList $port | Out-Null }

Push-Location backend
try { & $py -m dashboard } finally { Pop-Location }
