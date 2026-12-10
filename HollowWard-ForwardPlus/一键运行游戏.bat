@echo off
chcp 65001 >nul
cd /d "%~dp0"

set "GODOT_EXE=D:\ruanjian\Godot_v4.7.2-stable_mono_win64\Godot_v4.7.2-stable_mono_win64.exe"
set "GODOT_CONSOLE=D:\ruanjian\Godot_v4.7.2-stable_mono_win64\Godot_v4.7.2-stable_mono_win64_console.exe"

if not exist "%GODOT_EXE%" (
    for /f "delims=" %%I in ('where godot 2^>nul') do (
        set "GODOT_EXE=%%I"
        set "GODOT_CONSOLE=%%I"
        goto :found
    )
    echo [错误] 未找到 Godot 可执行文件，请检查路径：
    echo        %GODOT_EXE%
    pause
    exit /b 1
)

:found
if not exist ".godot\imported" (
    echo 首次运行，正在导入工程资源，请稍候...
    "%GODOT_CONSOLE%" --path . --headless --import
)

echo 正在启动 Hollow Ward...
start "" "%GODOT_EXE%" --path .
