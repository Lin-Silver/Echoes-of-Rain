@echo off
rem Runs the Godot test suite through the one isolated entry (tools\run_tests.sh):
rem user data and editor settings stay in the project's build\r15-appdata.
rem   run_tests.bat            import + full suite
rem   run_tests.bat --e2e      network tests against local mock gateways (started and stopped here)
rem   run_tests.bat <filter>   one test file or method
rem Needs Git for Windows (sh.exe). Logs: build\test-logs\.
setlocal
set "ROOT=%~dp0.."
set "SH=%ProgramFiles%\Git\bin\sh.exe"
if not exist "%SH%" (
  echo Git for Windows sh.exe not found at "%SH%" - tests not run.
  set "RESULT=1"
  goto done
)
"%SH%" "%ROOT%\tools\run_tests.sh" %*
set "RESULT=%ERRORLEVEL%"
:done
if "%RESULT%"=="0" (echo ALL TEST RUNS PASSED) else (echo TEST RUN FAILED)
pause & exit /b %RESULT%
