#!/usr/bin/env pwsh
<#
.SYNOPSIS
  Launches the dashboard: starts GPU metrics server + opens dashboard.html
#>

param(
  [switch]$NoBrowser
)

$widgetsDir = "$PSScriptRoot"
$serverScript = Join-Path $widgetsDir 'gpu-metrics-server.py'
$dashboardHtml = Join-Path $widgetsDir 'dashboard.html'

# Check files exist
if (-not (Test-Path $serverScript)) {
  Write-Error "Server script not found: $serverScript"
  exit 1
}
if (-not (Test-Path $dashboardHtml)) {
  Write-Error "Dashboard not found: $dashboardHtml"
  exit 1
}

Write-Host "Starting GPU Metrics Server..." -ForegroundColor Cyan
$serverProc = Start-Process python -ArgumentList "-u", $serverScript -PassThru -WindowStyle Hidden

# Wait for server to start
Start-Sleep -Seconds 2

# Verify server responds
$ready = $false
for ($i = 0; $i -lt 10; $i++) {
  try {
    $resp = Invoke-WebRequest -Uri 'http://127.0.0.1:3030/api/gpu-metrics' -TimeoutSec 2 -ErrorAction Stop
    if ($resp.StatusCode -eq 200) { $ready = $true; break }
  } catch {}
  Start-Sleep -Milliseconds 500
}

if (-not $ready) {
  Write-Warning "GPU metrics server may not be ready. Dashboard will show error until it starts."
}

if (-not $NoBrowser) {
  Write-Host "Opening dashboard..." -ForegroundColor Cyan
  Start-Process $dashboardHtml
}

Write-Host @"
========================================
Dashboard running!
- GPU Server: http://127.0.0.1:3030/api/gpu-metrics
- Dashboard:  file://$dashboardHtml
========================================
Press Ctrl+C to stop server and exit.
"@ -ForegroundColor Green

try {
  # Keep script alive
  while ($true) { Start-Sleep -Seconds 10 }
} finally {
  Write-Host "Stopping GPU server..." -ForegroundColor Yellow
  if ($serverProc -and -not $serverProc.HasExited) {
    Stop-Process -Id $serverProc.Id -Force
  }
}