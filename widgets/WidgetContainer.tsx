import React, { useState, useEffect, useRef, lazy, Suspense } from 'react';

interface WidgetDef {
  type: string;
  title: string;
  Component: React.LazyExoticComponent<() => JSX.Element>;
  defaultWidth: number;
  minWidth: number;
}

const widgetRegistry: WidgetDef[] = [
  {
    type: 'vram',
    title: 'VRAM Monitor',
    Component: lazy(() import('./VRAMMonitor')),
    defaultWidth: 320,
    minWidth: 280,
  },
  {
    type: 'proxy',
    title: 'Proxy Status',
    Component: lazy(() import('./ProxyStatus')),
    defaultWidth: 320,
    minWidth: 280,
  },
];

interface WidgetInstance {
  id: string;
  type: string;
  width: number;
  order: number;
}

const STORAGE_KEY = 'dashboard-widgets';

function getInitialWidgets(): WidgetInstance[] {
  if (typeof window === 'undefined') return [];
  try {
    const stored = localStorage.getItem(STORAGE_KEY);
    if (stored) return JSON.parse(stored);
  } catch {}
  return widgetRegistry.map((w, i) => ({
    id: `${w.type}-${Date.now()}-${i}`,
    type: w.type,
    width: w.defaultWidth,
    order: i,
  }));
}

export function WidgetContainer() {
  const [widgets, setWidgets] = useState<WidgetInstance[]>(getInitialWidgets);
  const containerRef = useRef<HTMLDivElement>(null);
  const [dragState, setDragState] = useState<{ id: string; startX: number; startWidth: number } | null>(null);

  useEffect(() => {
    localStorage.setItem(STORAGE_KEY, JSON.stringify(widgets));
  }, [widgets]);

  const handleDragStart = (e: React.MouseEvent, id: string) => {
    const widget = widgets.find(w => w.id === id);
    if (!widget) return;
    e.preventDefault();
    setDragState({ id, startX: e.clientX, startWidth: widget.width });
    document.addEventListener('mousemove', handleDragMove);
    document.addEventListener('mouseup', handleDragEnd);
  };

  const handleDragMove = (e: MouseEvent) => {
    if (!dragState) return;
    const widget = widgets.find(w => w.id === dragState.id);
    if (!widget) return;
    const def = widgetRegistry.find(r => r.type === widget.type);
    const newWidth = Math.max(def?.minWidth ?? 200, dragState.startWidth + (e.clientX - dragState.startX));
    setWidgets(ws => ws.map(w => w.id === dragState.id ? { ...w, width: newWidth } : w));
  };

  const handleDragEnd = () => {
    setDragState(null);
    document.removeEventListener('mousemove', handleDragMove);
    document.removeEventListener('mouseup', handleDragEnd);
  };

  const handleReorder = (e: React.DragEvent, targetId: string) => {
    e.preventDefault();
    const draggedId = e.dataTransfer.getData('widget-id');
    if (draggedId === targetId) return;
    setWidgets(ws => {
      const fromIdx = ws.findIndex(w => w.id === draggedId);
      const toIdx = ws.findIndex(w => w.id === targetId);
      if (fromIdx === -1 || toIdx === -1) return ws;
      const newWidgets = [...ws];
      const [dragged] = newWidgets.splice(fromIdx, 1);
      newWidgets.splice(toIdx, 0, dragged);
      return newWidgets.map((w, i) => ({ ...w, order: i }));
    });
  };

  const sortedWidgets = [...widgets].sort((a, b) => a.order - b.order);

  return (
    <div
      ref={containerRef}
      className="widget-container"
      style={{
        display: 'flex',
        gap: 12,
        padding: 12,
        overflowX: 'auto',
        height: '100%',
        alignItems: 'flex-start',
        scrollSnapType: 'x mandatory',
        '-webkit-overflow-scrolling': 'touch',
      }}
    >
      {sortedWidgets.map((widget, idx) => {
        const def = widgetRegistry.find(r => r.type === widget.type);
        if (!def) return null;
        return (
          <div
            key={widget.id}
            draggable
            onDragStart={e => e.dataTransfer.setData('widget-id', widget.id)}
            onDragOver={e => handleReorder(e, widget.id)}
            style={{
              flexShrink: 0,
              width: widget.width,
              scrollSnapAlign: 'start',
              position: 'relative',
            }}
          >
            <div
              className="widget-resize-handle"
              onMouseDown={e => handleDragStart(e, widget.id)}
              style={{
                position: 'absolute',
                right: 0,
                top: 0,
                bottom: 0,
                width: 8,
                cursor: 'col-resize',
                zIndex: 10,
                background: 'transparent',
              }}
            />
            <div className="widget-card" style={{ height: 'calc(100vh - 100px)', display: 'flex', flexDirection: 'column' }}>
              <div className="widget-header" style={{
                display: 'flex',
                justifyContent: 'space-between',
                alignItems: 'center',
                padding: '8px 12px',
                borderBottom: '1px solid var(--border)',
                background: 'var(--card)',
              }}>
                <span style={{ fontWeight: 600, fontSize: 14 }}>{def.title}</span>
                <button
                  onClick={() => setWidgets(ws => ws.filter(w => w.id !== widget.id))}
                  style={{
                    background: 'none',
                    border: 'none',
                    color: 'var(--muted-foreground)',
                    cursor: 'pointer',
                    padding: 4,
                    lineHeight: 1,
                  }}
                  aria-label="Remove widget"
                >
                  ✕
                </button>
              </div>
              <div style={{ flex: 1, minHeight: 0 }}>
                <Suspense fallback={<div style={{ padding: 24, textAlign: 'center', color: 'var(--muted-foreground)' }}>Loading…</div>}>
                  <def.Component />
                </Suspense>
              </div>
            </div>
          </div>
        );
      })}
      <div style={{ flexShrink: 0, width: 60, display: 'flex', alignItems: 'center', justifyContent: 'center' }}>
        <button
          onClick={() => {
            const nextType = widgetRegistry[widgets.length % widgetRegistry.length].type;
            setWidgets(ws => [...ws, {
              id: `${nextType}-${Date.now()}`,
              type: nextType,
              width: widgetRegistry.find(r => r.type === nextType)?.defaultWidth ?? 320,
              order: ws.length,
            }]);
          }}
          style={{
            width: 40,
            height: 40,
            borderRadius: '50%',
            border: '2px dashed var(--border)',
            background: 'var(--card)',
            color: 'var(--muted-foreground)',
            cursor: 'pointer',
            fontSize: 20,
            display: 'flex',
            alignItems: 'center',
            justifyContent: 'center',
          }}
          title="Add widget"
        >
          +
        </button>
      </div>
    </div>
  );
}

export function WidgetDashboard() {
  return (
    <div style={{ height: '100vh', background: 'var(--background)', fontFamily: 'var(--font-sans)' }}>
      <div style={{
        padding: '12px 16px',
        borderBottom: '1px solid var(--border)',
        background: 'var(--card)',
        display: 'flex',
        justifyContent: 'space-between',
        alignItems: 'center',
      }}>
        <h1 style={{ fontSize: 18, fontWeight: 600 }}>Dashboard</h1>
        <span style={{ fontSize: 12, color: 'var(--muted-foreground)' }}>
          Drag to reorder · Drag right edge to resize
        </span>
      </div>
      <WidgetContainer />
    </div>
  );
}