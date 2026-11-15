@echo off
rem Runs the Godot test suite headless. Exits non-zero if the import or any test fails.
rem 1) Fast suite with --fixed-fps 60 (includes bot playthroughs). Saves/settings go to a test sandbox.
rem 2) If EOR_GATEWAY_E2E=1 and run_gateway.bat is running: live HTTP end-to-end tests in real time.
setlocal
set "ROOT=%~dp0.."
set "GODOT=%ROOT%\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe"
set "RESULT=0"
"%GODOT%" --headless --import --path "%ROOT%\game"
if errorlevel 1 (
  echo IMPORT FAILED - tests not run.
  set "RESULT=1"
  goto done
)
set "SAVED_E2E=%EOR_GATEWAY_E2E%"
set "EOR_GATEWAY_E2E="
"%GODOT%" --headless --fixed-fps 60 --path "%ROOT%\game" res://tests/test_runner.tscn
if errorlevel 1 set "RESULT=1"
if "%SAVED_E2E%"=="1" (
  set "EOR_GATEWAY_E2E=1"
  "%GODOT%" --headless --path "%ROOT%\game" res://tests/test_runner.tscn -- --filter=test_ai_integration
  if errorlevel 1 set "RESULT=1"
)
:done
if "%RESULT%"=="0" (echo ALL TEST RUNS PASSED) else (echo TEST RUN FAILED)
pause & exit /b %RESULT%
