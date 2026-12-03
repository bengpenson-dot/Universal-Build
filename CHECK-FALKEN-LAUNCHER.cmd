@echo off
setlocal
cd /d "%~dp0"
echo ===== FALKEN VICTORY LAUNCHER v1.2 =====
if exist "FalkenLauncher\FalkenLauncher.ps1" (echo [OK] Integrated launcher) else (echo [MISSING] Main launcher file)
if exist "FalkenLauncher\Main.xaml" (echo [OK] UI) else (echo [MISSING] UI)
if exist "target\release\victory.exe" (echo [OK] Victory in current folder) else (echo [INFO] Victory is elsewhere. Open the launcher and click Browse Victory.exe.)
echo [INFO] A compatible startup backend is embedded inside the launcher.
echo [INFO] No Whiplash install, game compilation, or file copy is required.
pause
