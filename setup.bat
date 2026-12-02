@echo off
rem Windows entry point for scripts\setup.ps1: downloads Paper and plugins, builds our plugins, copies configs.
rem   setup.bat               everything
rem   setup.bat -SkipBuild    downloads and configs only
rem   setup.bat -ForceConfig  also overwrite existing configs with the templates in config\
setlocal
set "PS=powershell"
where pwsh >nul 2>&1 && set "PS=pwsh"
%PS% -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\setup.ps1" %*
set "CODE=%ERRORLEVEL%"
rem Keep the window open when started by double-click, so the result can be read.
echo %CMDCMDLINE% | find /i "%~0" >nul && pause
exit /b %CODE%
