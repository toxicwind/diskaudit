@echo off
REM firstboot.cmd — runs once on first logon after a headless install.
REM Self-elevates (UAC is disabled by autounattend, but belt-and-suspenders),
REM then runs the full post-install: drivers, tools, restore, omp configs.
REM Logs everything to C:\setup\firstboot.log

setlocal
set LOG=C:\setup\firstboot.log
echo [%date% %time%] firstboot started > "%LOG%"

REM --- Self-elevate if not admin ---
net session >nul 2>&1
if %errorlevel% neq 0 (
    echo [%date% %time%] Not admin, elevating... >> "%LOG%"
    powershell -NoProfile -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
    exit /b
)
echo [%date% %time%] Running as admin >> "%LOG%"

REM --- Run the post-install script (drivers, tools, restore, omp) ---
echo [%date% %time%] Running post-install.ps1 >> "%LOG%"
powershell -NoProfile -ExecutionPolicy Bypass -File "C:\setup\post-install.ps1" >> "%LOG%" 2>&1

echo [%date% %time%] firstboot complete >> "%LOG%"
endlocal