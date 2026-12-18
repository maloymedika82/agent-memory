@echo off
chcp 65001 >nul
title Overlay Widget
cd /d "%~dp0"

echo Starting GPU Metrics Server...
start "GPU Metrics Server" powershell -NoExit -ExecutionPolicy Bypass -File "gpu-metrics-server.ps1"

echo Waiting for server...
timeout /t 3 /nobreak >nul

echo Launching Overlay Widget...
powershell -ExecutionPolicy Bypass -File "OverlayWidget.ps1"

echo.
echo Overlay closed. GPU server still running in separate window.
pause