#!/usr/bin/env python3
"""
Lightweight HTTP server for GPU metrics (nvidia-smi) on Windows.
Serves JSON at http://localhost:3030/api/gpu-metrics
CORS enabled for local dashboard.
"""

import json
import subprocess
import time
import threading
from http.server import HTTPServer, BaseHTTPRequestHandler
from datetime import datetime, timezone

PORT = 3030
CACHE_MS = 1000
NVIDIA_SMI = "nvidia-smi"

last_metrics = None
last_fetch = 0
lock = threading.Lock()


def get_gpu_metrics():
    try:
        output = subprocess.check_output([
            NVIDIA_SMI,
            "--query-gpu=memory.used,memory.total,temperature.gpu,power.draw,utilization.gpu",
            "--format=csv,noheader,nounits"
        ], stderr=subprocess.STDOUT, text=True, timeout=5)

        parts = output.strip().split(',')
        if len(parts) < 5:
            return None

        power_str = parts[3].strip()
        power = float(power_str) if power_str.replace('.', '').isdigit() else 0.0

        return {
            "used": int(parts[0].strip()),
            "total": int(parts[1].strip()),
            "temp": int(parts[2].strip()),
            "power": power,
            "utilization": int(parts[4].strip().replace('%', '')),
            "timestamp": int(datetime.now(timezone.utc).timestamp() * 1000)
        }
    except Exception as e:
        print(f"GPU metrics error: {e}")
        return None


def get_cached_metrics():
    global last_metrics, last_fetch
    now = int(time.time() * 1000)
    with lock:
        if last_metrics and (now - last_fetch < CACHE_MS):
            return last_metrics
        metrics = get_gpu_metrics()
        if metrics:
            last_metrics = metrics
            last_fetch = now
        return last_metrics


class MetricsHandler(BaseHTTPRequestHandler):
    def do_OPTIONS(self):
        self.send_response(204)
        self.send_cors_headers()
        self.end_headers()

    def do_GET(self):
        if self.path == '/api/gpu-metrics':
            metrics = get_cached_metrics()
            if metrics:
                self.send_response(200)
                self.send_cors_headers()
                self.send_header('Content-Type', 'application/json')
                self.end_headers()
                self.wfile.write(json.dumps(metrics).encode())
            else:
                self.send_response(503)
                self.send_cors_headers()
                self.send_header('Content-Type', 'application/json')
                self.end_headers()
                self.wfile.write(b'{"error":"GPU metrics not available"}')
        else:
            self.send_response(404)
            self.send_cors_headers()
            self.end_headers()

    def send_cors_headers(self):
        self.send_header('Access-Control-Allow-Origin', '*')
        self.send_header('Access-Control-Allow-Methods', 'GET, OPTIONS')
        self.send_header('Access-Control-Allow-Headers', 'Content-Type')

    def log_message(self, format, *args):
        print(f"{self.address_string()} - {format % args}")


if __name__ == '__main__':
    # Initial fetch
    print("Fetching initial metrics...")
    get_cached_metrics()
    print("Initial fetch done")

    server = HTTPServer(('0.0.0.0', PORT), MetricsHandler)
    print(f"GPU Metrics Server listening on http://0.0.0.0:{PORT}/api/gpu-metrics")
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        print("\nServer stopped.")