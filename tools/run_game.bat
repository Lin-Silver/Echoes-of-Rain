@echo off
rem Launches the game (desktop, Compatibility renderer).
set "ROOT=%~dp0.."
"%ROOT%\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe" --path "%ROOT%\game"
pause
