@echo off
rem Windows entry point for start.ps1: starts the server in server\ with Aikar's flags.
rem   start.bat -AcceptEula   first start: accepts the Minecraft EULA (https://aka.ms/MinecraftEULA)
rem   start.bat               later starts
rem   start.bat -Memory 6G -Restart
setlocal
set "PS=powershell"
where pwsh >nul 2>&1 && set "PS=pwsh"
%PS% -NoProfile -ExecutionPolicy Bypass -File "%~dp0start.ps1" %*
set "CODE=%ERRORLEVEL%"
rem Keep the window open when started by double-click, so errors and the last log lines can be read.
echo %CMDCMDLINE% | find /i "%~0" >nul && pause
exit /b %CODE%
