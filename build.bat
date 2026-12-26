@echo off
cd /d "%~dp0"
pushd browser
"%~dp0sjasmplus.exe" --nologo reloc_gateway.asm || (popd & exit /b 1)
"%~dp0sjasmplus.exe" --nologo resident.asm || (popd & exit /b 1)
copy /y browser_resident.bin .. >nul
copy /y reloc_gateway.bin .. >nul
popd
sjasmplus.exe --nologo EasyTAR_core.asm || exit /b 1
echo Built EasyTAR10A2.tap
