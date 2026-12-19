# Dashboard Widgets

Two widgets for your scrollable dashboard:
- **VRAM Monitor** — RTX 4060 8GB: memory, temp, power, utilization + sparkline
- **Proxy Status** — Checks proxy (127.0.0.1:7890), OpenRouter, NVIDIA NIM, GitHub, Google AI

## Quick Start

### 1. Start GPU metrics server (PowerShell, Admin not required)
```powershell
# One-time: allow script execution
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass

# Run server (keeps running in this terminal)
.\gpu-metrics-server.ps1
```
Server runs on `http://127.0.0.1:3030/api/gpu-metrics` with CORS enabled.

### 2. Use widgets in your React app

```tsx
import { WidgetDashboard } from './widgets';

// In your App.tsx or page
<WidgetDashboard />
```

### 3. CSS Variables (add to your global CSS)
```css
:root {
  --background: #0a0a0a;
  --foreground: #ededed;
  --card: #151515;
  --card-foreground: #ededed;
  --border: #2a2a2a;
  --muted: #1a1a1a;
  --muted-foreground: #a1a1aa;
  --primary: #3b82f6;
  --primary-foreground: #ffffff;
  --primary-surface: #1e3a5f;
  --success: #22c55e;
  --warning: #f59e0b;
  --destructive: #ef4444;
  --destructive-surface: #450a0a;
  --radius: 8px;
  --font-sans: 'Inter', system-ui, sans-serif;
  --font-mono: 'JetBrains Mono', 'Fira Code', monospace;
}
```

## Files

| File | Purpose |
|------|---------|
| `WidgetContainer.tsx` | Scrollable container with drag-reorder, resize, add/remove |
| `VRAMMonitor.tsx` | GPU metrics widget (needs `/api/gpu-metrics`) |
| `ProxyStatus.tsx` | Proxy + API endpoints health check |
| `gpu-metrics-server.ps1` | PowerShell HTTP server for nvidia-smi |
| `index.ts` | Barrel export |

## Adding More Widgets

1. Create `MyWidget.tsx` with default export
2. Add to `widgetRegistry` in `WidgetContainer.tsx`:
```ts
{
  type: 'mywidget',
  title: 'My Widget',
  Component: lazy(() => import('./MyWidget')),
  defaultWidth: 320,
  minWidth: 280,
}
```

## Troubleshooting

**VRAM shows "Run: nvidia-smi..."**
- Start `gpu-metrics-server.ps1` in a terminal
- Check `http://127.0.0.1:3030/api/gpu-metrics` returns JSON

**Proxy checks fail with CORS**
- The widget uses `fetch` with `mode: 'cors'` — some APIs block browser requests
- For local dev, run dashboard from same origin or use a proxy

**nvidia-smi not found**
- Install NVIDIA drivers + `nvidia-smi` in PATH
- Or add GPU metrics via your own backend