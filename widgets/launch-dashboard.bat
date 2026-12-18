@echo off
chcp 65001 >nul
title Dashboard Launcher
cd /d "%~dp0"

echo Starting GPU Metrics Server...
start "GPU Metrics Server" powershell -NoExit -ExecutionPolicy Bypass -File "gpu-metrics-server.ps1"

echo Waiting for server to start...
timeout /t 3 /nobreak >nul

echo Opening dashboard...
start "" "dashboard.html"

echo.
echo ========================================
echo Dashboard launched!
echo - GPU Server: http://localhost:3030/api/gpu-metrics
echo - Dashboard:  %~dp0dashboard.html
echo ========================================
echo.
echo Close the "GPU Metrics Server" window to stop the server.
echo Press any key to exit this launcher...
pause >nul