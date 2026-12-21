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
if "%CW_FULL_COMBAT%"=="1" if not exist "client\cw_combat.bin" goto find_tools
if "%~1"=="" goto existing
:find_tools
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
if "%CW_FULL_COMBAT%"=="1" if not exist "client\cw_combat.bin" (
 echo Preparando os dois pacotes gratuitos de Kevin Iglesias. Aguarde...
 "%BLENDER_EXE%" -b -t 4 --python-exit-code 1 -P tools\character\full_combat.py -- client\cw_combat.bin
 if errorlevel 1 (
  echo Confira a conexao ou coloque os dois ZIPs em build\combat conforme docs\character\COMBATE.md
  goto fail
 )
)
if "%~1"=="" goto existing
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
rem Keep the preview independent of the full world's audio, maps and shaders.
set "STUDIO=build\cs01-studio"
if not exist "%STUDIO%\world\assets" mkdir "%STUDIO%\world\assets"
if not exist "%STUDIO%\world\assets" goto copy_failed
findstr /v /b /c:"run/main_scene=" "client\project.godot" >"%STUDIO%\project.godot" || goto copy_failed
for %%F in (avatar_visual.gd character_motion.gd full_combat.gd combat_motion.gd combat_curves.gd work_motion.gd craft_curves.gd character_studio.gd cw_sidekick_pilot.glb) do (
 copy /y "client\%%F" "%STUDIO%\%%F" >nul || goto copy_failed
)
for %%D in (combat_assets gather_assets) do if not exist "%STUDIO%\world\%%D" mkdir "%STUDIO%\world\%%D"
for %%F in (combat_assets\wood_sword combat_assets\iron_sword gather_assets\axe gather_assets\pickaxe gather_assets\cw_hoe gather_assets\cw_hammer) do (
 copy /y "client\world\%%F.glb" "%STUDIO%\world\%%F.glb" >nul || goto copy_failed
)
copy /y "client\world\assets\avatar_custom.glb" "%STUDIO%\world\assets\avatar_custom.glb" >nul || goto copy_failed
if exist "client\cw_sidekick_pilot.glb.import" (
 copy /y "client\cw_sidekick_pilot.glb.import" "%STUDIO%\cw_sidekick_pilot.glb.import" >nul || goto copy_failed
)
if exist "%STUDIO%\cw_combat.bin" del /q "%STUDIO%\cw_combat.bin"
if exist "client\cw_combat.bin" copy /y "client\cw_combat.bin" "%STUDIO%\cw_combat.bin" >nul || goto copy_failed
set "CW_CS01=1"
echo Preparando apenas a previa CS02...
"%GODOT_EXE%" --headless --editor --import --verbose --path "%STUDIO%" >"build\cs01-import.log" 2>&1
set "RESULT=%ERRORLEVEL%"
if "%RESULT%"=="0" goto studio_ready
echo Importacao da previa interrompida com codigo %RESULT%. Tentando novamente...
"%GODOT_EXE%" --headless --editor --import --verbose --path "%STUDIO%" >"build\cs01-retry.log" 2>&1
set "RESULT=%ERRORLEVEL%"
if "%RESULT%"=="0" goto studio_ready
echo Falha ao importar a previa, codigo %RESULT%. Veja build\cs01-import.log e build\cs01-retry.log
goto fail
:copy_failed
echo Falha ao preparar a pasta da previa. Confira os arquivos e a permissao de escrita em build.
goto fail
:studio_ready
echo Abrindo o estudio CS02...
"%GODOT_EXE%" --path "%STUDIO%" --rendering-method gl_compatibility --log-file "%CD%\build\cs01-studio.log" -s character_studio.gd
set "RESULT=%ERRORLEVEL%"
if "%RESULT%"=="0" goto ask_game
echo Falha no estudio, codigo %RESULT%. Veja build\cs01-studio.log
goto fail
:ask_game
choice /C SN /M "Abrir tambem o jogo local com CS02"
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
