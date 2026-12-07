@echo off
setlocal
cd /d "%~dp0"
echo Colony World - Previa: Namaqualand N4 - Madeira seca e detritos
powershell.exe -NoLogo -NoProfile -Command "$tcp=New-Object Net.Sockets.TcpClient; try { $tcp.Connect('127.0.0.1',3000); exit 1 } catch [Net.Sockets.SocketException] { exit 0 } finally { $tcp.Dispose() }"
if errorlevel 1 (
  echo Feche o jogo e o servidor de outra versao antes de iniciar a previa.
  pause
  exit /b 1
)
set "CW_INSTALL_ROOT="
set "CW_RUNTIME_IMMUTABLE="
set "CW_E04_TOOLS=1"
powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\launch.ps1"
set "RESULT=%ERRORLEVEL%"
if not "%RESULT%"=="0" pause
exit /b %RESULT%
