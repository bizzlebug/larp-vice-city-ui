@echo off
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0theme.ps1" -Trainer
if errorlevel 1 (pause & exit /b 1)
pause
