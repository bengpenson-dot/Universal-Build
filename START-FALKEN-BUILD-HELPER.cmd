@echo off
setlocal
cd /d "%~dp0"
python "%~dp0Falken.py" --build-only %*
if errorlevel 1 pause
