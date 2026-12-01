@echo off
if exist "%~dp0CodexStatus.exe" (
    start "" "%~dp0CodexStatus.exe"
    exit /b
)
start "" powershell.exe -NoProfile -STA -ExecutionPolicy Bypass -WindowStyle Hidden -File "%~dp0Codex-Status.ps1"
