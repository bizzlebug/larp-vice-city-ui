@echo off
powershell.exe -NoProfile -STA -ExecutionPolicy Bypass -File "%~dp0setup.ps1" -Interactive
if errorlevel 1 (pause & exit /b 1)
pause
