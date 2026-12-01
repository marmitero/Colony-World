@echo off
setlocal
cd /d "%~dp0"
where go.exe >nul 2>nul
if errorlevel 1 (
  echo Go 1.24+ nao encontrado. Instale em https://go.dev/dl/
  pause
  exit /b 1
)
if not exist "%~dp0build" mkdir "%~dp0build"
if exist "%~dp0build\colony-launcher.exe" if exist "%~dp0build\launcher-version.txt" (
  fc /b "%~dp0tools\launcher\launcher-version.txt" "%~dp0build\launcher-version.txt" >nul 2>nul
  if not errorlevel 1 goto run
)
echo Preparando launcher Colony World...
go.exe -C "%~dp0tools\launcher" build -buildvcs=false -trimpath -o "%~dp0build\colony-launcher.exe" .
if errorlevel 1 (
  echo Falha ao preparar o atualizador. Nenhum arquivo do jogo foi alterado.
  pause
  exit /b 1
)
copy /y "%~dp0tools\launcher\launcher-version.txt" "%~dp0build\launcher-version.txt" >nul
:run
"%~dp0build\colony-launcher.exe" -root "%~dp0." %*
set "RESULT=%ERRORLEVEL%"
if not "%RESULT%"=="0" (
  echo.
  echo Nao foi possivel iniciar o Colony World. Confira as instrucoes acima.
  pause
)
exit /b %RESULT%
