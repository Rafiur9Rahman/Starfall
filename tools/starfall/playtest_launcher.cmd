@echo off
setlocal EnableExtensions DisableDelayedExpansion
cd /d "%~dp0" || exit /b 1
if not exist "game\project.godot" goto missing
set "engine=%~1"
if not defined engine if defined GODOT_BIN set "engine=%GODOT_BIN%"
if not defined engine if exist "Godot_v4.7.2-stable_win64.exe" set "engine=%CD%\Godot_v4.7.2-stable_win64.exe"
if not defined engine if exist "godot.exe" set "engine=%CD%\godot.exe"
if not defined engine goto missing
if not exist "%engine%" goto missing
set "APPDATA=%CD%\Playtest data\Roaming"
set "LOCALAPPDATA=%CD%\Playtest data\Local"
if not exist "%APPDATA%\" mkdir "%APPDATA%" || goto failed
if not exist "%LOCALAPPDATA%\" mkdir "%LOCALAPPDATA%" || goto failed
"%engine%" --headless --version > "%LOCALAPPDATA%\engine.txt" 2>&1
findstr /B /L /C:"4.7.2." "%LOCALAPPDATA%\engine.txt" >nul || goto missing
echo Loading Starfall with a separate test profile...
"%engine%" --headless --path "%CD%\game" --import
if errorlevel 1 goto failed
"%engine%" --path "%CD%\game"
if errorlevel 1 goto failed
exit /b 0
:missing
echo Extract the entire ZIP first. Drag the Godot 4.7.2 standard Windows
echo executable onto this launcher, or keep it beside this CMD file.
pause
exit /b 1
:failed
echo Could not run Starfall. Extract to a writable folder and try again.
pause
exit /b 1
