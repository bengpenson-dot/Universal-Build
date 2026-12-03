@echo off
cd /d "%~dp0"
if not exist "Falken-Victory\START-FALKEN.cmd" (echo Please extract all files, then retry. & pause & exit /b 1)
call "Falken-Victory\START-FALKEN.cmd"
