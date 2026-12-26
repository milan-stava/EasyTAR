@echo off
cd /d "%~dp0"
sjasmplus.exe --nologo reloc_gateway.asm || exit /b 1
sjasmplus.exe --nologo resident.asm || exit /b 1
sjasmplus.exe --nologo gui_test.asm || exit /b 1
echo Built browser_gui.tap
