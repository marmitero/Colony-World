@echo off
setlocal
cd /d "%~dp0"
if not defined GODOT_EXE set "GODOT_EXE=%CD%\tools\godot\GODOT_EXE.exe"
if not defined BLENDER_EXE set "BLENDER_EXE=blender.exe"
if exist "%ProgramFiles%\Blender Foundation\Blender 4.3\blender.exe" if "%BLENDER_EXE%"=="blender.exe" set "BLENDER_EXE=%ProgramFiles%\Blender Foundation\Blender 4.3\blender.exe"
if "%~1"=="" goto existing
"%BLENDER_EXE%" -b -t 4 --python-exit-code 1 -P tools\character\build.py -- "%~f1" || goto fail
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
powershell.exe -NoProfile -File "%CD%\tools\launch.ps1"
if errorlevel 1 goto fail
exit /b 0
:fail
echo Confira BLENDER_EXE, GODOT_EXE e o pacote v1.0.4.
pause
exit /b 1
