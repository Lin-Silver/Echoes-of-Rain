@echo off
rem Local, offline playtest of the Web build (Chapter 1).
rem  - Serves build\playtest-web on http://127.0.0.1:8070 (a minimised window).
rem  - Opens Chrome with the project-local profile build\playtest-profile: your
rem    normal browser profile and its data are not touched. Saves made while
rem    playing stay in that profile; delete build\playtest-profile to start over.
rem  - AI free talk is offline in this build (no gateway runs): the game says so
rem    if you try it; scripted dialogue, choices and the whole main path work.
rem Press a key in this window when you are done: it stops the local server.
setlocal
set "ROOT=%~dp0.."
set "WEB=%ROOT%\build\playtest-web"
set "PROFILE=%ROOT%\build\playtest-profile"
set "CHROME=%ProgramFiles%\Google\Chrome\Application\chrome.exe"
if not exist "%WEB%\index.pck" (
  echo No playtest build at "%WEB%".
  goto end
)
if not exist "%CHROME%" (
  echo Chrome not found at "%CHROME%". Open http://127.0.0.1:8070/ in a browser profile of your choice.
)
start "EoR playtest server" /min python -m http.server 8070 --bind 127.0.0.1 --directory "%WEB%"
timeout /t 2 >nul
if exist "%CHROME%" start "" "%CHROME%" --user-data-dir="%PROFILE%" --no-first-run --no-default-browser-check http://127.0.0.1:8070/
echo.
echo Playing at http://127.0.0.1:8070/  -  press a key here when you are done to stop the local server.
pause >nul
taskkill /fi "WINDOWTITLE eq EoR playtest server*" /f >nul 2>&1
echo Local server stopped.
:end
pause
