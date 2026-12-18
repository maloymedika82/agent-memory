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
  [int]$IntervalMs = 1000
)

$listener = [System.Net.HttpListener]::new()
$listener.Prefixes.Add("http://localhost:$Port/")
try {
  $listener.Start()
} catch {
  Write-Error "Failed to start listener on localhost:$Port. Try: netsh http add urlacl url=http://+:$Port/ user=Everyone"
  exit 1
}
Write-Host "GPU Metrics Server listening on http://localhost:$Port/api/gpu-metrics" -ForegroundColor Green

$script:lastMetrics = $null
$script:lastUpdate = 0

function Get-GPUMetrics {
  try {
    $output = nvidia-smi `
      --query-gpu=memory.used,memory.total,temperature.gpu,power.draw,utilization.gpu,timestamp `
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
      timestamp   = [long](Get-Date -Date $parts[5].Trim() -Format 'yyyy-MM-dd HH:mm:ss').ToUniversalTime().Subtract([DateTime]::UnixEpoch).TotalMilliseconds
    }
  } catch {
    Write-Warning "GPU metrics error: $_"
    return $null
  }
}

# Background job for metrics polling
$metricsJob = Start-Job -ScriptBlock {
  param($intervalMs)
  while ($true) {
    $metrics = Get-GPUMetrics
    if ($metrics) {
      $global:lastMetrics = $metrics | ConvertTo-Json -Compress
      $global:lastUpdate = [DateTimeOffset]::Now.ToUnixTimeMilliseconds()
    }
    Start-Sleep -Milliseconds $intervalMs
  }
} -ArgumentList $IntervalMs

try {
  while ($listener.IsListening) {
    $context = $listener.GetContext()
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
      if ($script:lastMetrics) {
        $buffer = [System.Text.Encoding]::UTF8.GetBytes($script:lastMetrics)
        $response.ContentType = 'application/json'
        $response.ContentLength64 = $buffer.Length
        $response.OutputStream.Write($buffer, 0, $buffer.Length)
      } else {
        $response.StatusCode = 503
        $buffer = [System.Text.Encoding]::UTF8.GetBytes('{"error":"GPU metrics not available yet"}')
        $response.OutputStream.Write($buffer, 0, $buffer.Length)
      }
    } else {
      $response.StatusCode = 404
    }
    $response.Close()
  }
} finally {
  $listener.Stop()
  $metricsJob | Stop-Job | Remove-Job
  Write-Host "Server stopped." -ForegroundColor Yellow
}