@echo off
setlocal EnableExtensions DisableDelayedExpansion
cd /d "%~dp0" || exit /b 1
if defined GODOT_EXE if exist "%GODOT_EXE%" goto godot_ready
set "GODOT_EXE="
for %%G in (godot.exe GODOT_EXE.exe godot4.exe Godot_v*_win64.exe) do if not defined GODOT_EXE if exist "tools\godot\%%G" for %%F in ("tools\godot\%%G") do set "GODOT_EXE=%%~fF"
if not defined GODOT_EXE (
 echo Godot nao encontrado. Coloque godot.exe em tools\godot ou defina GODOT_EXE.
 goto fail
)
:godot_ready
echo Godot: "%GODOT_EXE%"
if "%~1"=="" goto existing
if defined BLENDER_EXE if exist "%BLENDER_EXE%" goto blender_ready
set "BLENDER_EXE="
for %%R in ("%ProgramW6432%" "%ProgramFiles%" "%LocalAppData%\Programs") do if not defined BLENDER_EXE call :find_blender "%%~R"
if not defined BLENDER_EXE if exist "%ProgramFiles(x86)%\Steam\steamapps\common\Blender\blender.exe" set "BLENDER_EXE=%ProgramFiles(x86)%\Steam\steamapps\common\Blender\blender.exe"
if not defined BLENDER_EXE for %%B in (blender.exe) do set "BLENDER_EXE=%%~$PATH:B"
if not defined BLENDER_EXE (
 echo Blender nao encontrado. Arraste blender.exe para esta janela e pressione Enter.
 set /p "BLENDER_EXE=Caminho: "
)
if not defined BLENDER_EXE goto fail
set "BLENDER_EXE=%BLENDER_EXE:"=%"
if not exist "%BLENDER_EXE%" (
 echo Caminho do Blender invalido.
 goto fail
)
:blender_ready
echo Blender: "%BLENDER_EXE%"
"%BLENDER_EXE%" -b -t 4 --python-exit-code 1 -P tools\character\build.py -- "%~f1"
if errorlevel 1 (
 echo Falha na conversao. Confira o erro do Blender acima e o pacote v1.0.4.
 goto fail
)
:existing
if not exist client\cw_sidekick_pilot.glb (
 echo Arraste o pacote .unitypackage original sobre validar_cs01.bat
 goto fail
)
"%GODOT_EXE%" --headless --path client --import || goto fail
set "CW_CS01=1"
"%GODOT_EXE%" --path client --rendering-method gl_compatibility -s character_studio.gd || goto fail
choice /C SN /M "Abrir tambem o jogo local com CS01"
if errorlevel 2 exit /b 0
powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%CD%\tools\launch.ps1"
if errorlevel 1 goto fail
exit /b 0

:find_blender
if "%~1"=="" exit /b 0
for /f "delims=" %%D in ('dir /b /ad /o-n "%~1\Blender Foundation\Blender *" 2^>nul') do if not defined BLENDER_EXE if exist "%~1\Blender Foundation\%%D\blender.exe" set "BLENDER_EXE=%~1\Blender Foundation\%%D\blender.exe"
exit /b 0

:fail
pause
exit /b 1
