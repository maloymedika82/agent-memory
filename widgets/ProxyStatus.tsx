import React, { useState, useEffect, useRef } from 'react';

interface ProxyCheck {
  name: string;
  url: string;
  status: 'ok' | 'fail' | 'pending';
  latency?: number;
  error?: string;
  lastCheck: number;
}

const TARGETS = [
  { name: 'Proxy (local)', url: 'http://127.0.0.1:7890' },
  { name: 'OpenRouter', url: 'https://openrouter.ai/api/v1/models' },
  { name: 'NVIDIA NIM', url: 'https://integrate.api.nvidia.com/v1/models' },
  { name: 'GitHub API', url: 'https://api.github.com/rate_limit' },
  { name: 'Google AI', url: 'https://generativelanguage.googleapis.com/v1beta/models' },
];

export function ProxyStatus() {
  const [checks, setChecks] = useState<ProxyCheck[]>(TARGETS.map(t => ({
    ...t,
    status: 'pending' as const,
    lastCheck: 0,
  })));
  const [proxyEnabled, setProxyEnabled] = useState(true);
  const intervalRef = useRef<number>();

  const checkTarget = async (target: ProxyCheck) => {
    const start = performance.now();
    try {
      const controller = new AbortController();
      const timeout = setTimeout(() => controller.abort(), 5000);
      const res = await fetch(target.url, {
        method: 'HEAD',
        signal: controller.signal,
        cache: 'no-cache',
        mode: 'cors',
      });
      clearTimeout(timeout);
      const latency = Math.round(performance.now() - start);
      return { status: res.ok ? 'ok' : 'fail' as const, latency, error: res.ok ? undefined : `HTTP ${res.status}` };
    } catch (e) {
      return { status: 'fail' as const, error: e instanceof Error ? e.message : 'Failed' };
    }
  };

  const runAllChecks = async () => {
    setChecks(prev => prev.map(c => ({ ...c, status: 'pending' as const })));
    const results = await Promise.all(
      checks.map(async (c) => {
        const result = await checkTarget(c);
        return { ...c, ...result, lastCheck: Date.now() };
      })
    );
    setChecks(results);
  };

  useEffect(() => {
    runAllChecks();
    intervalRef.current = window.setInterval(runAllChecks, 30000);
    return () => clearInterval(intervalRef.current);
  }, []);

  const toggleProxy = async () => {
    setProxyEnabled(prev => !prev);
  };

  const allOk = checks.every(c => c.status === 'ok');
  const anyFail = checks.some(c => c.status === 'fail');

  return (
    <div style={{ padding: 16, display: 'flex', flexDirection: 'column', gap: 12, height: '100%' }}>
      <div style={{
        display: 'flex',
        alignItems: 'center',
        justifyContent: 'space-between',
        padding: '8px 12px',
        background: 'var(--card)',
        border: '1px solid var(--border)',
        borderRadius: 'var(--radius)',
      }}>
        <div style={{ display: 'flex', alignItems: 'center', gap: 8 }}>
          <span style={{
            width: 10,
            height: 10,
            borderRadius: '50%',
            background: allOk ? 'var(--success)' : anyFail ? 'var(--destructive)' : 'var(--warning)',
            boxShadow: `0 0 8px ${allOk ? 'var(--success)' : anyFail ? 'var(--destructive)' : 'var(--warning)'}`,
          }} />
          <span style={{ fontWeight: 600 }}>
            {allOk ? 'All Connected' : anyFail ? 'Issues Detected' : 'Checking…'}
          </span>
        </div>
        <label style={{
          display: 'flex',
          alignItems: 'center',
          gap: 8,
          cursor: 'pointer',
          fontSize: 13,
        }}>
          <input
            type="checkbox"
            checked={proxyEnabled}
            onChange={toggleProxy}
            style={{ width: 16, height: 16, accentColor: 'var(--primary)' }}
          />
          Use Proxy (127.0.0.1:7890)
        </label>
      </div>

      <div style={{ display: 'grid', gap: 8 }}>
        {checks.map((check) => (
          <ProxyRow key={check.name} check={check} proxyEnabled={proxyEnabled} />
        ))}
      </div>

      <div style={{
        marginTop: 'auto',
        paddingTop: 12,
        borderTop: '1px solid var(--border)',
        fontSize: 11,
        color: 'var(--muted-foreground)',
        display: 'flex',
        justifyContent: 'space-between',
      }}>
        <span>Auto-refresh: 30s</span>
        <button
          onClick={runAllChecks}
          disabled={checks.some(c => c.status === 'pending')}
          style={{
            padding: '4px 10px',
            border: '1px solid var(--border)',
            background: 'var(--card)',
            borderRadius: 4,
            cursor: checks.some(c => c.status === 'pending') ? 'not-allowed' : 'pointer',
            opacity: checks.some(c => c.status === 'pending') ? 0.5 : 1,
          }}
        >
          Refresh Now
        </button>
      </div>
    </div>
  );
}

function ProxyRow({ check, proxyEnabled }: { check: ProxyCheck; proxyEnabled: boolean }) {
  const isLocal = check.name === 'Proxy (local)';
  const showLatency = check.status === 'ok' && check.latency !== undefined;

  return (
    <div style={{
      display: 'flex',
      alignItems: 'center',
      gap: 12,
      padding: '10px 12px',
      background: 'var(--card)',
      border: '1px solid var(--border)',
      borderRadius: 'var(--radius)',
      transition: 'border-color 0.2s',
    }}>
      <div style={{
        width: 10,
        height: 10,
        borderRadius: '50%',
        background:
          check.status === 'ok' ? 'var(--success)' :
          check.status === 'fail' ? 'var(--destructive)' :
          'var(--warning)',
        flexShrink: 0,
      }} />
      <div style={{ flex: 1, minWidth: 0 }}>
        <div style={{
          display: 'flex',
          alignItems: 'center',
          gap: 8,
          fontWeight: 500,
          fontSize: 13,
        }}>
          <span style={{ whiteSpace: 'nowrap' }}>{check.name}</span>
          {isLocal && proxyEnabled && (
            <span style={{
              fontSize: 10,
              padding: '1px 6px',
              background: 'var(--primary-surface)',
              color: 'var(--primary-foreground)',
              borderRadius: 4,
              textTransform: 'uppercase',
            }}>PROXIED</span>
          )}
        </div>
        {check.error && (
          <div style={{ fontSize: 11, color: 'var(--destructive)', marginTop: 2, fontFamily: 'var(--font-mono)' }}>
            {check.error}
          </div>
        )}
      </div>
      {showLatency && (
        <span style={{
          fontSize: 12,
          fontFamily: 'var(--font-mono)',
          color: check.latency! < 200 ? 'var(--success)' : check.latency! < 500 ? 'var(--warning)' : 'var(--destructive)',
          fontWeight: 500,
        }}>
          {check.latency}ms
        </span>
      )}
      {check.status === 'pending' && (
        <span style={{
          fontSize: 11,
          color: 'var(--muted-foreground)',
          fontFamily: 'var(--font-mono)',
        }}>
          …
        </span>
      )}
      <div style={{
        fontSize: 10,
        color: 'var(--muted-foreground)',
        fontFamily: 'var(--font-mono)',
        whiteSpace: 'nowrap',
      }}>
        {new Date(check.lastCheck).toLocaleTimeString()}
      </div>
    </div>
  );
}