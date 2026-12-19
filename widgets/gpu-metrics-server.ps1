#!/usr/bin/env pwsh
<#
.SYNOPSIS
  Lightweight HTTP server for GPU metrics (nvidia-smi) on Windows.
  Serves JSON at http://localhost:3030/api/gpu-metrics
  CORS enabled for local dashboard.
  Run WITHOUT admin: uses http://localhost: (not http://+:)
#>

param(
  [int]$Port = 3030,
  [int]$CacheMs = 1000
)

$nvidiaSmi = (Get-Command nvidia-smi -ErrorAction SilentlyContinue).Source
if (-not $nvidiaSmi) {
  Write-Error "nvidia-smi not found in PATH"
  exit 1
}

$listener = [System.Net.HttpListener]::new()
$listener.Prefixes.Add("http://127.0.0.1:$Port/")
try {
  $listener.Start()
  Write-Host "Listener started on http://127.0.0.1:$Port/" -ForegroundColor Green
} catch {
  Write-Error "Failed to start listener on 127.0.0.1:$Port. Try: netsh http add urlacl url=http://+:$Port/ user=Everyone"
  exit 1
}
Write-Host "GPU Metrics Server listening on http://127.0.0.1:$Port/api/gpu-metrics" -ForegroundColor Green

$script:lastMetrics = $null
$script:lastFetch = 0

function Get-GPUMetrics {
  try {
    $output = & $nvidiaSmi `
      --query-gpu=memory.used,memory.total,temperature.gpu,power.draw,utilization.gpu `
      --format=csv,noheader,nounits 2>&1

    if ($LASTEXITCODE -ne 0) { throw "nvidia-smi failed: $output" }

    $parts = $output.Trim().Split(',')
    if ($parts.Count -lt 5) { throw "Unexpected output: $output" }

    $powerStr = $parts[3].Trim()
    $power = if ($powerStr -match '^\d') { [double]$powerStr } else { 0.0 }

    [pscustomobject]@{
      used        = [int]$parts[0].Trim()
      total       = [int]$parts[1].Trim()
      temp        = [int]$parts[2].Trim()
      power       = $power
      utilization = [int]$parts[4].Trim().Replace('%','')
      timestamp   = [long]([DateTimeOffset]::Now.ToUnixTimeMilliseconds())
    }
  } catch {
    Write-Warning "GPU metrics error: $($_.Exception.Message)"
    return $null
  }
}

function Get-CachedMetrics {
  $now = [DateTimeOffset]::Now.ToUnixTimeMilliseconds()
  if ($script:lastMetrics -and ($now - $script:lastFetch -lt $CacheMs)) {
    return $script:lastMetrics
  }
  $metrics = Get-GPUMetrics
  if ($metrics) {
    $script:lastMetrics = $metrics | ConvertTo-Json -Compress
    $script:lastFetch = $now
  }
  return $script:lastMetrics
}

# Initial fetch
Write-Host "Fetching initial metrics..." -ForegroundColor Yellow
Get-CachedMetrics | Out-Null
Write-Host "Initial fetch done" -ForegroundColor Yellow

try {
  Write-Host "Entering request loop..." -ForegroundColor Yellow
  while ($listener.IsListening) {
    Write-Host "Waiting for request..." -ForegroundColor Cyan
    $context = $listener.GetContext()
    Write-Host "Request received: $($context.Request.Url)" -ForegroundColor Cyan
    $request = $context.Request
    $response = $context.Response

    $response.Headers.Add('Access-Control-Allow-Origin', '*')
    $response.Headers.Add('Access-Control-Allow-Methods', 'GET, OPTIONS')
    $response.Headers.Add('Access-Control-Allow-Headers', 'Content-Type')

    if ($request.HttpMethod -eq 'OPTIONS') {
      $response.StatusCode = 204
      $response.Close()
      continue
    }

    if ($request.Url.AbsolutePath -eq '/api/gpu-metrics') {
      $json = Get-CachedMetrics
      if ($json) {
        $buffer = [System.Text.Encoding]::UTF8.GetBytes($json)
        $response.ContentType = 'application/json'
        $response.ContentLength64 = $buffer.Length
        $response.OutputStream.Write($buffer, 0, $buffer.Length)
      } else {
        $response.StatusCode = 503
        $buffer = [System.Text.Encoding]::UTF8.GetBytes('{"error":"GPU metrics not available"}')
        $response.OutputStream.Write($buffer, 0, $buffer.Length)
      }
    } else {
      $response.StatusCode = 404
    }
    $response.Close()
  }
} finally {
  $listener.Stop()
  Write-Host "Server stopped." -ForegroundColor Yellow
}