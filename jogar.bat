@echo off
setlocal
cd /d "%~dp0"
set "CW_INSTALL_ROOT="
set "CW_RUNTIME_IMMUTABLE="
echo Colony World - Previa local do Porto de Bravamar
powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\launch.ps1"
set "RESULT=%ERRORLEVEL%"
if not "%RESULT%"=="0" (
  echo.
  echo Nao foi possivel iniciar a previa. Consulte a mensagem acima e os arquivos em build.
  pause
)
exit /b %RESULT%
