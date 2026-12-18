import React, { useState, useEffect, useRef } from 'react';

interface GPUMetrics {
  used: number;
  total: number;
  free: number;
  temp: number;
  power: number;
  utilization: number;
  timestamp: number;
}

export function VRAMMonitor() {
  const [metrics, setMetrics] = useState<GPUMetrics | null>(null);
  const [history, setHistory] = useState<number[]>([]);
  const [error, setError] = useState<string | null>(null);
  const intervalRef = useRef<number>();

  const fetchMetrics = async () => {
    try {
      const res = await fetch('/api/gpu-metrics');
      if (!res.ok) throw new Error('GPU metrics endpoint not found');
      const data = await res.json();
      setMetrics(data);
      setHistory(h => [...h.slice(-60), data.used / data.total * 100]);
      setError(null);
    } catch (e) {
      setError('Run: `nvidia-smi --query-gpu=memory.used,memory.total,temperature.gpu,power.draw,utilization.gpu --format=csv,noheader,nounits -l 1` or add API endpoint');
    }
  };

  useEffect(() => {
    fetchMetrics();
    intervalRef.current = window.setInterval(fetchMetrics, 2000);
    return () => clearInterval(intervalRef.current);
  }, []);

  const pct = metrics ? (metrics.used / metrics.total * 100).toFixed(1) : '—';
  const temp = metrics ? `${metrics.temp}°C` : '—';
  const power = metrics ? `${metrics.power.toFixed(1)}W` : '—';
  const util = metrics ? `${metrics.utilization}%` : '—';

  const sparklinePoints = history
    .map((v, i) => `${(i / Math.max(history.length - 1, 1)) * 100}%,${100 - v}%`)
    .join(' ');

  return (
    <div style={{ padding: 16, display: 'flex', flexDirection: 'column', gap: 16, height: '100%' }}>
      <div style={{ display: 'grid', gridTemplateColumns: 'repeat(2, 1fr)', gap: 12 }}>
        <MetricCard label="VRAM Used" value={`${metrics?.used ?? '—'} / ${metrics?.total ?? '—'} MB`} sub={`${pct}%`} />
        <MetricCard label="Temperature" value={temp} />
        <MetricCard label="Power Draw" value={power} />
        <MetricCard label="GPU Util" value={util} />
      </div>

      <div style={{ flex: 1, display: 'flex', flexDirection: 'column', gap: 8 }}>
        <div style={{ fontSize: 12, fontWeight: 600, color: 'var(--muted-foreground)' }}>VRAM Usage History (2 min)</div>
        <div style={{ flex: 1, position: 'relative', height: '100%', minHeight: 120 }}>
          <svg viewBox="0 0 100 100" preserveAspectRatio="none" style={{ width: '100%', height: '100%' }}>
            <defs>
              <linearGradient id="vramGrad" x1="0" y1="0" x2="0" y2="1">
                <stop offset="0%" stopColor="var(--primary)" stopOpacity="0.3" />
                <stop offset="100%" stopColor="var(--primary)" stopOpacity="0" />
              </linearGradient>
            </defs>
            <polyline
              fill="none"
              stroke="var(--primary)"
              strokeWidth="1.5"
              points={sparklinePoints || '0,100 100,100'}
              style={{ filter: 'drop-shadow(0 0 4px var(--primary))' }}
            />
            <polygon
              fill="url(#vramGrad)"
              points={`${sparklinePoints} 100,100 0,100`}
            />
          </svg>
          {error && (
            <div style={{
              position: 'absolute',
              bottom: 8,
              left: 8,
              right: 8,
              fontSize: 11,
              color: 'var(--destructive)',
              background: 'var(--destructive-surface)',
              padding: '6 8',
              borderRadius: 4,
              whiteSpace: 'pre-wrap',
            }}>
              {error}
            </div>
          )}
        </div>
      </div>

      <div style={{
        fontSize: 11,
        color: 'var(--muted-foreground)',
        display: 'flex',
        justifyContent: 'space-between',
        paddingTop: 8,
        borderTop: '1px solid var(--border)',
      }}>
        <span>RTX 4060 8GB</span>
        <span>Updated: {metrics ? new Date(metrics.timestamp).toLocaleTimeString() : '—'}</span>
      </div>
    </div>
  );
}

function MetricCard({ label, value, sub }: { label: string; value: string; sub?: string }) {
  return (
    <div style={{
      background: 'var(--card)',
      border: '1px solid var(--border)',
      borderRadius: 'var(--radius)',
      padding: '12px 16px',
      display: 'flex',
      flexDirection: 'column',
      gap: 4,
    }}>
      <div style={{ fontSize: 11, color: 'var(--muted-foreground)', textTransform: 'uppercase', letterSpacing: '0.5px' }}>
        {label}
      </div>
      <div style={{ fontSize: 22, fontWeight: 600, fontFamily: 'var(--font-mono)', lineHeight: 1 }}>
        {value}
      </div>
      {sub && <div style={{ fontSize: 12, color: 'var(--muted-foreground)' }}>{sub}</div>}
    </div>
  );
}