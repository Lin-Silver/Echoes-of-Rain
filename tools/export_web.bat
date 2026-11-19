@echo off
rem Exports a FRESH Web build to build\web through the isolated entry
rem (tools\godot_isolated.sh: project-local user data, editor settings and
rem export template) and serves it locally on http://127.0.0.1:8060.
rem The previous build is deleted first; if the export fails, nothing is served.
setlocal
set "ROOT=%~dp0.."
set "SH=%ProgramFiles%\Git\bin\sh.exe"
set "OUT=%ROOT%\build\web"
if not exist "%SH%" (
  echo Git for Windows sh.exe not found at "%SH%".
  goto failed
)
if exist "%OUT%" rmdir /s /q "%OUT%"
if exist "%OUT%" goto failed
mkdir "%OUT%"
"%SH%" "%ROOT%\tools\godot_isolated.sh" --headless --path game --export-release Web "%OUT%\index.html"
if errorlevel 1 goto failed
if not exist "%OUT%\index.html" goto failed
if not exist "%OUT%\index.pck" goto failed
if not exist "%OUT%\index.wasm" goto failed
echo Export OK: %OUT%
echo Serving http://127.0.0.1:8060  (Ctrl+C to stop)
python -m http.server 8060 --bind 127.0.0.1 --directory "%OUT%"
goto end
:failed
echo EXPORT FAILED - the local server was NOT started and no previous build is served.
pause & exit /b 1
:end
pause
