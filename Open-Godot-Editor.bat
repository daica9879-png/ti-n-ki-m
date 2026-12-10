@echo off
cd /d "%~dp0"
if exist "D:\Downloads\Godot_v4.3-stable_win64.exe" (
    start "" "D:\Downloads\Godot_v4.3-stable_win64.exe" --rendering-driver opengl3 -e --path "%~dp0"
) else (
    echo Khong tim thay D:\Downloads\Godot_v4.3-stable_win64.exe
    pause
)
