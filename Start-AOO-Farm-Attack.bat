@echo off
chcp 65001 >nul
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0aoo-farm-attack.ps1" %*
echo.
pause
