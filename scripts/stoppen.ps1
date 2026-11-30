# Stopt het dashboard dat op de achtergrond draait (gestart via de snelkoppeling).
$port = if ($env:PORT) { [int]$env:PORT } else { 8765 }
$pids = Get-NetTCPConnection -LocalPort $port -State Listen -ErrorAction SilentlyContinue | Select-Object -ExpandProperty OwningProcess -Unique
Add-Type -AssemblyName System.Windows.Forms
if (-not $pids) {
    [System.Windows.Forms.MessageBox]::Show("Het dashboard draaide niet.", "Garmin Dashboard") | Out-Null
    return
}
$pids | ForEach-Object { Stop-Process -Id $_ -Force -ErrorAction SilentlyContinue }
[System.Windows.Forms.MessageBox]::Show("Het dashboard is gestopt.", "Garmin Dashboard") | Out-Null
