@echo off
setlocal
cd /d "%~dp0"
echo Colony World - Previa E06: habitats de caca
powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\e06-preview.ps1"
set "RESULT=%ERRORLEVEL%"
if not "%RESULT%"=="0" pause
exit /b %RESULT%
