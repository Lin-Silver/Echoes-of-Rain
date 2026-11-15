@echo off
rem Runs the Godot test suite headless.
rem 1) Fast suite with --fixed-fps 60 (game time decoupled from wall time; includes bot playthroughs).
rem 2) If EOR_GATEWAY_E2E=1 and run_gateway.bat is running: live HTTP end-to-end tests in real time.
setlocal
set "ROOT=%~dp0.."
set "GODOT=%ROOT%\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe"
"%GODOT%" --headless --import --path "%ROOT%\game"
set "SAVED_E2E=%EOR_GATEWAY_E2E%"
set "EOR_GATEWAY_E2E="
"%GODOT%" --headless --fixed-fps 60 --path "%ROOT%\game" res://tests/test_runner.tscn
echo Suite exit code: %ERRORLEVEL%
if "%SAVED_E2E%"=="1" (
  set "EOR_GATEWAY_E2E=1"
  "%GODOT%" --headless --path "%ROOT%\game" res://tests/test_runner.tscn -- --filter=test_ai_integration
  call echo Live E2E exit code: %%ERRORLEVEL%%
)
pause
