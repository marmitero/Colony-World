@echo off
setlocal
cd /d "%~dp0"
echo Colony World - Previa I09 Ponta da Tempestade
where go.exe >nul 2>nul
if errorlevel 1 (
  echo Go 1.24+ nao encontrado. Instale o Go e reabra esta janela.
  pause
  exit /b 1
)
powershell.exe -NoLogo -NoProfile -Command "$tcp=New-Object Net.Sockets.TcpClient; try { $tcp.Connect('127.0.0.1',3000); exit 1 } catch [Net.Sockets.SocketException] { exit 0 } finally { $tcp.Dispose() }"
if errorlevel 1 (
  echo Feche as outras janelas do Colony World antes de abrir a previa.
  pause
  exit /b 1
)
set "CW_INSTALL_ROOT="
set "CW_RUNTIME_IMMUTABLE="
set "CW_DATA_DIR="
for /f "delims=" %%I in ('go.exe -C server run -buildvcs^=false ./cmd/voyage_fixture -tempestade') do set "CW_DATA_DIR=%%I"
if not defined CW_DATA_DIR (
  echo Nao foi possivel preparar as contas de teste.
  pause
  exit /b 1
)
echo Entre com piloto@local.test ou tripulante@local.test. Senha: Travessia-P32-local
powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\launch.ps1"
set "RESULT=%ERRORLEVEL%"
if not "%RESULT%"=="0" (
  echo Falha ao iniciar a previa. Consulte a mensagem acima e a pasta build.
  pause
)
exit /b %RESULT%
