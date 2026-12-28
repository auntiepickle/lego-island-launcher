@echo off
setlocal
rem PowerShell 7 hands down a module path that breaks Windows PowerShell 5.1
set "PSModulePath="
set "DO=%~1"
if "%DO%"=="" set "DO=play"
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0lib\windows.ps1" -Do "%DO%"
exit /b %ERRORLEVEL%
