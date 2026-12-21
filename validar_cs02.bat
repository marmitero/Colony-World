@echo off
setlocal
set "CW_FULL_COMBAT=1"
call "%~dp0validar_cs01.bat" %*
exit /b %errorlevel%
