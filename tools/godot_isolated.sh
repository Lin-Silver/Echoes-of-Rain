#!/bin/sh
# Every Round 15 Godot launch (tests, import, Web export) goes through here.
#  1. APPDATA -> a project-local folder (default build/r15-appdata).
#  2. Export templates present and readable there (copied once from the
#     project-local build/r5-web-appdata, never from the user's profile).
#  3. Godot itself reports where user data and config (editor settings)
#     resolve; anything outside the isolated folder -> refuse (exit 3).
#  4. The launched Godot is stopped if this script is interrupted or fails.
# usage: [EOR_ISOLATED_DIR=build/<dir>] tools/godot_isolated.sh <godot args...>
cd "/d/Echoes of Rain"
G="Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe"
export APPDATA="D:/Echoes of Rain/${EOR_ISOLATED_DIR:-build/r15-appdata}"
T="${EOR_ISOLATED_DIR:-build/r15-appdata}/Godot/export_templates/4.7.2.stable"
if [ ! -r "$T/web_nothreads_release.zip" ]; then
  mkdir -p "$T" && cp build/r5-web-appdata/Godot/export_templates/4.7.2.stable/* "$T/"
fi
[ -r "$T/web_nothreads_release.zip" ] || { echo "ISOLATION: export templates not readable in $T"; exit 3; }
P=$("$G" --headless --path game --script res://tests/print_paths.gd < /dev/null 2>/dev/null | tr -d '\r' | grep '^PATHS')
echo "$P"
case "$P" in
  *"user=D:/Echoes of Rain/${EOR_ISOLATED_DIR:-build/r15-appdata}/"*"config=D:/Echoes of Rain/${EOR_ISOLATED_DIR:-build/r15-appdata}"*) ;;
  *) echo "ISOLATION: refusing to run, Godot resolved paths outside the isolated folder"; exit 3 ;;
esac
"$G" "$@" < /dev/null &
PID=$!
trap 'kill $PID 2>/dev/null' INT TERM HUP EXIT
wait $PID
RC=$?
trap - INT TERM HUP EXIT
exit $RC
