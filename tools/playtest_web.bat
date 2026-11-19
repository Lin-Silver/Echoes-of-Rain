@echo off
rem Local, offline playtest of the Web build (Chapter 1) - see tools\playtest_web.ps1.
rem   playtest_web.bat            serves build\playtest-web on http://127.0.0.1:8070
rem   playtest_web.bat <port>     another port, if 8070 is taken
rem Your saves stay in build\playtest-profile (never deleted here).
setlocal
set "PORT=%~1"
if "%PORT%"=="" set "PORT=8070"
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0playtest_web.ps1" -Port %PORT%
set "RESULT=%ERRORLEVEL%"
pause & exit /b %RESULT%
