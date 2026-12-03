@echo off
setlocal
cd /d "%~dp0"
if not exist "%~dp0FalkenLauncher\FalkenLauncher.ps1" (
 echo ERROR: This launcher was extracted without the FalkenLauncher folder.
 echo Right-click ZIP ^> Extract All. Keep this CMD file beside FalkenLauncher.
 pause
 exit /b 1
)
powershell.exe -NoProfile -STA -ExecutionPolicy Bypass -File "%~dp0FalkenLauncher\FalkenLauncher.ps1"
if errorlevel 1 pause
