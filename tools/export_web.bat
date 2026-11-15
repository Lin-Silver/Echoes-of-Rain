@echo off
rem Exports a FRESH Web build (single-threaded, Compatibility) to build\web and serves it locally.
rem Requires the 4.7.2 Web export templates (python -I tools\install_web_templates.py ...).
rem The previous build is deleted first; if the export fails, nothing is served.
setlocal
set "ROOT=%~dp0.."
set "GODOT=%ROOT%\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe"
set "OUT=%ROOT%\build\web"
if exist "%OUT%" rmdir /s /q "%OUT%"
if exist "%OUT%" goto failed
mkdir "%OUT%"
"%GODOT%" --headless --path "%ROOT%\game" --export-release "Web" "%OUT%\index.html"
if errorlevel 1 goto failed
if not exist "%OUT%\index.html" goto failed
if not exist "%OUT%\index.pck" goto failed
if not exist "%OUT%\index.wasm" goto failed
echo Export OK: %OUT%
echo Serving http://localhost:8060  (Ctrl+C to stop)
python -m http.server 8060 --bind 127.0.0.1 --directory "%OUT%"
goto end
:failed
echo EXPORT FAILED - the local server was NOT started and no previous build is served.
pause & exit /b 1
:end
pause
