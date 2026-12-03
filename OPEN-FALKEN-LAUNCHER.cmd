@echo off
setlocal
cd /d "%~dp0"
if not exist "%~dp0FalkenLauncher\FalkenLauncher.ps1" (
  echo ERROR: Missing FalkenLauncher\FalkenLauncher.ps1
  echo Extract the ZIP into the same folder as your original target and scripts folders.
  pause
  exit /b 1
)
powershell.exe -NoProfile -STA -ExecutionPolicy Bypass -File "%~dp0FalkenLauncher\FalkenLauncher.ps1"
if errorlevel 1 pause
