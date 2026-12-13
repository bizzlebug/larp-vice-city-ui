@echo off
if not exist "%~dp0..\bin\trainer-ui.ps1" (echo Install the theme with -Trainer first. & pause & exit /b 1)
start "" powershell.exe -NoProfile -ExecutionPolicy Bypass -STA -File "%~dp0..\bin\trainer-ui.ps1"
