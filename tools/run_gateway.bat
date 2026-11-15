@echo off
rem Starts the local MOCK AI gateway on http://127.0.0.1:8787 (no real model, no keys).
cd /d "%~dp0..\gateway"
node src\dev_server.mjs 8787
pause
