@echo off
setlocal
set "ENGINE=%USERPROFILE%\Desktop\Godot_v4.7.2-stable_win64.exe"
if not exist "%ENGINE%" (
    echo Could not find Godot 4.7.2 on your desktop.
    echo Open prototype_3d/shop.tscn in the Godot editor and press F6.
    pause
    exit /b 1
)
start "Oracle Inc. - The Reading Room" "%ENGINE%" --path "%~dp0." --scene res://prototype_3d/shop.tscn
