@echo off
setlocal
cd /d "%~dp0"
if not exist "%~dp0Falken-FrameGen-Launcher.ps1" (
  echo Original Falken launcher file not found.
  pause
  exit /b 1
)
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0Falken-FrameGen-Launcher.ps1"
if errorlevel 1 pause
