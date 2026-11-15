@echo off
rem Exports the Web build (single-threaded, Compatibility) to build\web and serves it locally.
rem Requires the 4.7.2 Web export templates (tools\install_web_templates.py).
setlocal
set "ROOT=%~dp0.."
set "GODOT=%ROOT%\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe"
if not exist "%ROOT%\build\web" mkdir "%ROOT%\build\web"
"%GODOT%" --headless --path "%ROOT%\game" --export-release "Web" "%ROOT%\build\web\index.html"
echo Export exit code: %ERRORLEVEL%
echo Serving http://localhost:8060  (Ctrl+C to stop)
python -m http.server 8060 --bind 127.0.0.1 --directory "%ROOT%\build\web"
pause
