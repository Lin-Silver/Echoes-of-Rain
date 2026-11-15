@echo off
rem Runs the Godot test suite headless. Set EOR_GATEWAY_E2E=1 with run_gateway.bat running to include live end-to-end tests.
setlocal
set "ROOT=%~dp0.."
set "GODOT=%ROOT%\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe"
"%GODOT%" --headless --import --path "%ROOT%\game"
"%GODOT%" --headless --path "%ROOT%\game" res://tests/test_runner.tscn
echo Test exit code: %ERRORLEVEL%
pause
