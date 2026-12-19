#!/usr/bin/env pwsh
<#
.SYNOPSIS
  Always-on-top desktop overlay widget for VRAM / Proxy status.
  Click-drag to move. Right-click for menu. Scroll to resize.
  Double-click to toggle compact/full mode.
#>

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type -AssemblyName System.Drawing.Common

# ============ CONFIG ============
$GPU_API = 'http://localhost:3030/api/gpu-metrics'
$PROXY_TARGETS = @(
  @{ name='Proxy'; url='http://127.0.0.1:7890'; proxied=$true }
  @{ name='OpenRouter'; url='https://openrouter.ai/api/v1/models' }
  @{ name='NVIDIA NIM'; url='https://integrate.api.nvidia.com/v1/models' }
  @{ name='GitHub'; url='https://api.github.com/rate_limit' }
  @{ name='Google AI'; url='https://generativelanguage.googleapis.com/v1beta/models' }
)
$REFRESH_MS = 2000
$PROXY_REFRESH_MS = 30000
$OPACITY = 0.92
$COMPACT_HEIGHT = 36
$FULL_HEIGHT = 160
$WIDTH = 260

# ============ STATE ============
$script:gpuMetrics = $null
$script:gpuError = $null
$script:proxyChecks = $PROXY_TARGETS | ForEach-Object { @{ name=$_.name; url=$_.url; proxied=$_.proxied; status='pending'; latency=$null; error=$null; lastCheck=0 } }
$script:proxyEnabled = $true
$script:compactMode = $true
$script:dragOffset = $null

# ============ FORM ============
$form = New-Object System.Windows.Forms.Form
$form.Text = 'OverlayWidget'
$form.FormBorderStyle = 'None'
$form.TopMost = $true
$form.ShowInTaskbar = $false
$form.BackColor = '#0a0a0a'
$form.Opacity = $OPACITY
$form.Size = New-Object System.Drawing.Size($WIDTH, $COMPACT_HEIGHT)
$form.StartPosition = 'Manual'
$form.Location = New-Object System.Drawing.Point(
  [System.Windows.Forms.Screen]::PrimaryScreen.WorkingArea.Width - $WIDTH - 16,
  [System.Windows.Forms.Screen]::PrimaryScreen.WorkingArea.Height - $COMPACT_HEIGHT - 48
)
$form.MinimumSize = New-Object System.Drawing.Size(200, $COMPACT_HEIGHT)
$form.MaximumSize = New-Object System.Drawing.Size(400, 600)

# Rounded corners (DWM)
$form.Region = [System.Drawing.Region]::FromHrgn(
  [System.Runtime.InteropServices.Marshal]::GetDelegateForFunctionPointer(
    ([System.Runtime.InteropServices.Marshal]::GetDelegateForFunctionPointer(
      (Add-Type -MemberDefinition '
        [DllImport("Gdi32.dll")] public static extern IntPtr CreateRoundRectRgn(int nLeftRect, int nTopRect, int nRightRect, int nBottomRect, int nWidthEllipse, int nHeightEllipse);
      ' -Name 'Win32' -Namespace 'Native' -PassThru)::CreateRoundRectRgn
    ), [IntPtr], 0, 0, $form.Width, $form.Height, 12, 12).GetType()
  ).Invoke(0, 0, $form.Width, $form.Height, 12, 12)
)

# ============ UI ELEMENTS ============
# Top bar (always visible)
$topBar = New-Object System.Windows.Forms.Panel
$topBar.Dock = 'Top'
$topBar.Height = 32
$topBar.BackColor = '#151515'
$topBar.MouseDown = { $script:dragOffset = $form.PointToClient([System.Windows.Forms.Control]::MousePosition) }
$topBar.MouseMove = {
  if ($script:dragOffset) {
    $form.Location = $form.PointToScreen($form.PointToClient([System.Windows.Forms.Control]::MousePosition) - $script:dragOffset)
  }
}
$topBar.MouseUp = { $script:dragOffset = $null }

$titleLabel = New-Object System.Windows.Forms.Label
$titleLabel.Text = '📊  GPU / Proxy'
$titleLabel.Font = New-Object System.Drawing.Font('Segoe UI', 9, [System.Drawing.FontStyle]::Bold)
$titleLabel.ForeColor = '#ededed'
$titleLabel.AutoSize = $true
$titleLabel.Location = New-Object System.Drawing.Point(10, 6)
$topBar.Controls.Add($titleLabel)

# Status dot
$statusDot = New-Object System.Windows.Forms.Label
$statusDot.Text = '●'
$statusDot.Font = New-Object System.Drawing.Font('Segoe UI', 12)
$statusDot.ForeColor = '#f59e0b'
$statusDot.AutoSize = $true
$statusDot.Location = New-Object System.Drawing.Point($WIDTH - 40, 4)
$topBar.Controls.Add($statusDot)

# Mode toggle (double-click top bar)
$topBar.DoubleClick = { ToggleMode }

# Content panel (hidden in compact mode)
$contentPanel = New-Object System.Windows.Forms.Panel
$contentPanel.Dock = 'Fill'
$contentPanel.BackColor = '#0a0a0a'
$contentPanel.Visible = $false
$contentPanel.AutoScroll = $true

# GPU Section
$gpuGroup = New-Object System.Windows.Forms.GroupBox
$gpuGroup.Text = 'RTX 4060 8GB'
$gpuGroup.Font = New-Object System.Drawing.Font('Segoe UI', 8, [System.Drawing.FontStyle]::Bold)
$gpuGroup.ForeColor = '#a1a1aa'
$gpuGroup.Dock = 'Top'
$gpuGroup.Height = 90
$gpuGroup.FlatStyle = 'Flat'
$gpuGroup.Padding = New-Object System.Windows.Forms.Padding(8, 16, 8, 8)

$gpuGrid = New-Object System.Windows.Forms.TableLayoutPanel
$gpuGrid.Dock = 'Fill'
$gpuGrid.ColumnCount = 2
$gpuGrid.RowCount = 4
$gpuGrid.ColumnStyles.Add((New-Object System.Windows.Forms.ColumnStyle('Percent', 50)))
$gpuGrid.ColumnStyles.Add((New-Object System.Windows.Forms.ColumnStyle('Percent', 50)))
for ($i=0;$i -lt 4;$i++) { $gpuGrid.RowStyles.Add((New-Object System.Windows.Forms.RowStyle('Percent', 25))) }

function AddGpuRow($label, $name) {
  global $gpuGrid, $rowIdx
  $l = New-Object System.Windows.Forms.Label
  $l.Text = $label
  $l.Font = New-Object System.Drawing.Font('Segoe UI', 8)
  $l.ForeColor = '#a1a1aa'
  $l.Dock = 'Fill'
  $l.TextAlign = 'MiddleLeft'
  $gpuGrid.Controls.Add($l, 0, $rowIdx)

  $v = New-Object System.Windows.Forms.Label
  $v.Name = $name
  $v.Font = New-Object System.Drawing.Font('Consolas', 9, [System.Drawing.FontStyle]::Bold)
  $v.ForeColor = '#ededed'
  $v.Dock = 'Fill'
  $v.TextAlign = 'MiddleRight'
  $gpuGrid.Controls.Add($v, 1, $rowIdx)
  $rowIdx++
}

$rowIdx = 0
AddGpuRow('VRAM', 'lblVram')
AddGpuRow('Temp', 'lblTemp')
AddGpuRow('Power', 'lblPower')
AddGpuRow('Util', 'lblUtil')
$gpuGroup.Controls.Add($gpuGrid)
$contentPanel.Controls.Add($gpuGroup)

# Proxy Section
$proxyGroup = New-Object System.Windows.Forms.GroupBox
$proxyGroup.Text = 'Proxy Checks'
$proxyGroup.Font = New-Object System.Drawing.Font('Segoe UI', 8, [System.Drawing.FontStyle]::Bold)
$proxyGroup.ForeColor = '#a1a1aa'
$proxyGroup.Dock = 'Top'
$proxyGroup.Height = 120
$proxyGroup.FlatStyle = 'Flat'
$proxyGroup.Padding = New-Object System.Windows.Forms.Padding(8, 16, 8, 8)
$proxyGroup.AutoSize = $true

$proxyPanel = New-Object System.Windows.Forms.FlowLayoutPanel
$proxyPanel.Dock = 'Fill'
$proxyPanel.FlowDirection = 'TopDown'
$proxyPanel.WrapContents = $false
$proxyPanel.AutoSize = $true
$proxyGroup.Controls.Add($proxyPanel)
$contentPanel.Controls.Add($proxyGroup)

# Footer
$footer = New-Object System.Windows.Forms.Panel
$footer.Dock = 'Bottom'
$footer.Height = 28
$footer.BackColor = '#151515'

$refreshBtn = New-Object System.Windows.Forms.Button
$refreshBtn.Text = '↻'
$refreshBtn.Font = New-Object System.Drawing.Font('Segoe UI', 10)
$refreshBtn.ForeColor = '#ededed'
$refreshBtn.BackColor = '#1e1e1e'
$refreshBtn.FlatStyle = 'Flat'
$refreshBtn.FlatAppearance.BorderColor = '#2a2a2a'
$refreshBtn.Size = New-Object System.Drawing.Size(28, 24)
$refreshBtn.Location = New-Object System.Drawing.Point($WIDTH - 36, 2)
$refreshBtn.Click = { RefreshAll }
$footer.Controls.Add($refreshBtn)

$proxyToggle = New-Object System.Windows.Forms.CheckBox
$proxyToggle.Text = 'Proxy'
$proxyToggle.Font = New-Object System.Drawing.Font('Segoe UI', 8)
$proxyToggle.ForeColor = '#a1a1aa'
$proxyToggle.Checked = $true
$proxyToggle.AutoSize = $true
$proxyToggle.Location = New-Object System.Drawing.Point(8, 4)
$proxyToggle.CheckedChanged = { $script:proxyEnabled = $proxyToggle.Checked; RefreshProxy }
$footer.Controls.Add($proxyToggle)

$versionLabel = New-Object System.Windows.Forms.Label
$versionLabel.Text = 'v1.0'
$versionLabel.Font = New-Object System.Drawing.Font('Segoe UI', 7)
$versionLabel.ForeColor = '#555'
$versionLabel.AutoSize = $true
$versionLabel.Location = New-Object System.Drawing.Point(60, 6)
$footer.Controls.Add($versionLabel)

$form.Controls.Add($footer)
$form.Controls.Add($contentPanel)
$form.Controls.Add($topBar)

# ============ CONTEXT MENU ============
$ctxMenu = New-Object System.Windows.Forms.ContextMenuStrip
$ctxMenu.BackColor = '#151515'
$ctxMenu.ForeColor = '#ededed'

$miCompact = New-Object System.Windows.Forms.ToolStripMenuItem('Compact Mode')
$miCompact.CheckOnClick = $true
$miCompact.Checked = $true
$miCompact.Click = { ToggleMode }
$ctxMenu.Items.Add($miCompact)

$miOpacity = New-Object System.Windows.Forms.ToolStripMenuItem('Opacity')
for ($i=5;$i -le 10;$i++) {
  $sub = New-Object System.Windows.Forms.ToolStripMenuItem("$($i*10)%")
  $sub.Tag = $i/10
  $sub.Click = { $form.Opacity = $_.Tag }
  $miOpacity.DropDownItems.Add($sub)
}
$ctxMenu.Items.Add($miOpacity)

$miExit = New-Object System.Windows.Forms.ToolStripMenuItem('Exit')
$miExit.Click = { $form.Close() }
$ctxMenu.Items.Add($miExit)

$form.ContextMenuStrip = $ctxMenu
$topBar.ContextMenuStrip = $ctxMenu

# ============ FUNCTIONS ============
function ToggleMode {
  $script:compactMode = -not $script:compactMode
  if ($script:compactMode) {
    $form.Size = New-Object System.Drawing.Size($WIDTH, $COMPACT_HEIGHT)
    $contentPanel.Visible = $false
    $miCompact.Checked = $true
  } else {
    $form.Size = New-Object System.Drawing.Size($WIDTH, $FULL_HEIGHT)
    $contentPanel.Visible = $true
    $miCompact.Checked = $false
  }
  UpdateRegion
}

function UpdateRegion {
  $rgn = [Native.Win32]::CreateRoundRectRgn(0, 0, $form.Width, $form.Height, 12, 12)
  $form.Region = [System.Drawing.Region]::FromHrgn($rgn)
}

function UpdateGpuUI {
  if ($script:gpuMetrics) {
    $m = $script:gpuMetrics
    $pct = [math]::Round($m.used / $m.total * 100, 1)
    $form.Controls['lblVram'].Text = "$($m.used) / $($m.total) MB ($pct%)"
    $form.Controls['lblTemp'].Text = "$($m.temp)°C"
    $form.Controls['lblPower'].Text = "$([math]::Round($m.power,1))W"
    $form.Controls['lblUtil'].Text = "$($m.utilization)%"

    # Color coding
    if ($pct -gt 85) { $form.Controls['lblVram'].ForeColor = '#ef4444' }
    elseif ($pct -gt 60) { $form.Controls['lblVram'].ForeColor = '#f59e0b' }
    else { $form.Controls['lblVram'].ForeColor = '#22c55e' }
  } else {
    $form.Controls['lblVram'].Text = if ($script:gpuError) { $script:gpuError } else { 'No data' }
    $form.Controls['lblVram'].ForeColor = '#ef4444'
  }
}

function UpdateProxyUI {
  $proxyPanel.Controls.Clear()
  $allOk = $true
  $anyFail = $false

  foreach ($c in $script:proxyChecks) {
    $row = New-Object System.Windows.Forms.Panel
    $row.Height = 22
    $row.Dock = 'Top'
    $row.Margin = New-Object System.Windows.Forms.Padding(0, 2, 0, 2)

    $dot = New-Object System.Windows.Forms.Label
    $dot.Text = '●'
    $dot.Font = New-Object System.Drawing.Font('Segoe UI', 10)
    $dot.AutoSize = $true
    $dot.Location = New-Object System.Drawing.Point(4, 2)
    switch ($c.status) {
      'ok' { $dot.ForeColor = '#22c55e' }
      'fail' { $dot.ForeColor = '#ef4444'; $anyFail = $true; $allOk = $false }
      default { $dot.ForeColor = '#f59e0b'; $allOk = $false }
    }
    $row.Controls.Add($dot)

    $name = New-Object System.Windows.Forms.Label
    $name.Text = $c.name
    $name.Font = New-Object System.Drawing.Font('Segoe UI', 8)
    $name.ForeColor = '#ededed'
    $name.AutoSize = $true
    $name.Location = New-Object System.Drawing.Point(20, 3)
    if ($c.proxied -and $script:proxyEnabled) {
      $badge = New-Object System.Windows.Forms.Label
      $badge.Text = ' PROXIED'
      $badge.Font = New-Object System.Drawing.Font('Segoe UI', 7)
      $badge.ForeColor = '#3b82f6'
      $badge.AutoSize = $true
      $badge.Location = New-Object System.Drawing.Point($name.Right + 4, 4)
      $row.Controls.Add($badge)
    }
    $row.Controls.Add($name)

    if ($c.status -eq 'ok' -and $c.latency) {
      $lat = New-Object System.Windows.Forms.Label
      $lat.Text = "$($c.latency)ms"
      $lat.Font = New-Object System.Drawing.Font('Consolas', 8)
      $lat.ForeColor = if ($c.latency -lt 200) { '#22c55e' } elseif ($c.latency -lt 500) { '#f59e0b' } else { '#ef4444' }
      $lat.AutoSize = $true
      $lat.Location = New-Object System.Drawing.Point($row.Width - 50, 3)
      $lat.Anchor = 'Top,Right'
      $row.Controls.Add($lat)
    }

    $proxyPanel.Controls.Add($row)
  }

  # Status dot in top bar
  if ($allOk) { $statusDot.ForeColor = '#22c55e' }
  elseif ($anyFail) { $statusDot.ForeColor = '#ef4444' }
  else { $statusDot.ForeColor = '#f59e0b' }
}

async function FetchGpu {
  try {
    $resp = await (Invoke-WebRequest -Uri $GPU_API -UseBasicParsing -TimeoutSec 3)
    if ($resp.StatusCode -eq 200) {
      $script:gpuMetrics = $resp.Content | ConvertFrom-Json
      $script:gpuError = $null
    } else {
      throw "HTTP $($resp.StatusCode)"
    }
  } catch {
    $script:gpuMetrics = $null
    $script:gpuError = "GPU server not running"
  }
  UpdateGpuUI
}

async function CheckTarget($target) {
  $start = [System.Diagnostics.Stopwatch]::StartNew()
  try {
    $resp = await (Invoke-WebRequest -Uri $target.url -Method Head -UseBasicParsing -TimeoutSec 5)
    $target.latency = $start.ElapsedMilliseconds
    $target.status = if ($resp.StatusCode -eq 200) { 'ok' } else { 'fail' }
    $target.error = if ($resp.StatusCode -eq 200) { $null } else { "HTTP $($resp.StatusCode)" }
  } catch {
    $target.latency = $null
    $target.status = 'fail'
    $target.error = $_.Exception.Message
  }
  $target.lastCheck = [DateTime]::Now
}

async function RefreshProxy {
  $script:proxyChecks | ForEach-Object { $_.status = 'pending' }
  UpdateProxyUI
  $tasks = $script:proxyChecks | ForEach-Object { CheckTarget $_ }
  await $tasks
  UpdateProxyUI
}

async function RefreshAll {
  await FetchGpu
  await RefreshProxy
}

# ============ TIMERS ============
$gpuTimer = New-Object System.Windows.Forms.Timer
$gpuTimer.Interval = $REFRESH_MS
$gpuTimer.Add_Tick({ FetchGpu | Out-Null })
$gpuTimer.Start()

$proxyTimer = New-Object System.Windows.Forms.Timer
$proxyTimer.Interval = $PROXY_REFRESH_MS
$proxyTimer.Add_Tick({ RefreshProxy | Out-Null })
$proxyTimer.Start()

# Initial fetch
FetchGpu | Out-Null
RefreshProxy | Out-Null

# ============ RUN ============
$form.Add_Shown({ $form.Activate() })
[System.Windows.Forms.Application]::Run($form)

# Cleanup
$gpuTimer.Stop()
$proxyTimer.Stop()
$gpuTimer.Dispose()
$proxyTimer.Dispose()
$form.Dispose()