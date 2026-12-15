@echo off
setlocal
set "PREFLIGHT_ROOT=%~1"
if not defined PREFLIGHT_ROOT set /p "PREFLIGHT_ROOT=Enter the Pocket SD drive or extracted package root (e.g. D:\): "
if not defined PREFLIGHT_ROOT exit /b 2
powershell -NoProfile -ExecutionPolicy RemoteSigned -File "%~dp0Verify Pocket ROMs.ps1" -Root "%PREFLIGHT_ROOT%"
set "RC=%ERRORLEVEL%"
pause
exit /b %RC%
