@echo off
setlocal
cd /d "%~dp0"
where py >nul 2>nul
if %errorlevel%==0 (
  py -3 rom_builder_gui.py
) else (
  python rom_builder_gui.py
)
if errorlevel 1 pause
