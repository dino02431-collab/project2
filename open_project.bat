@echo off
setlocal

set "PROJECT_DIR=%~dp0"
set "GODOT_EXE="
set "DEFAULT_GODOT=%LOCALAPPDATA%\Programs\Godot\4.6.3-stable\Godot_v4.6.3-stable_win64.exe"

if exist "%DEFAULT_GODOT%" (
    set "GODOT_EXE=%DEFAULT_GODOT%"
    goto open_project
)

for /f "delims=" %%G in ('where godot.exe 2^>nul') do (
    set "GODOT_EXE=%%G"
    goto open_project
)

for /f "delims=" %%G in ('where godot4.exe 2^>nul') do (
    set "GODOT_EXE=%%G"
    goto open_project
)

echo Godot 4 executable was not found.
echo Install Godot or update GODOT_EXE in this file:
echo %~f0
pause
exit /b 1

:open_project
if not exist "%PROJECT_DIR%project.godot" (
    echo project.godot was not found in:
    echo %PROJECT_DIR%
    pause
    exit /b 1
)

echo Opening Godot:
echo %GODOT_EXE%
echo.
echo Project:
echo %PROJECT_DIR%
echo.
powershell -NoProfile -ExecutionPolicy Bypass -Command "Start-Process -FilePath $env:GODOT_EXE -ArgumentList @('--editor','--path',$env:PROJECT_DIR)"
exit /b 0
