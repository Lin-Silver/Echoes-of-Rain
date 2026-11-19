#!/bin/sh
# Every Godot launch for tests, imports and Web exports goes through here.
# Checks come FIRST - nothing is written and Godot is not started until the
# target folder is proven to be inside this project:
#  1. The isolated folder (EOR_ISOLATED_DIR, default build/r15-appdata) is
#     normalised (symlinks, "..", case) and must lie under <project>/build/.
#  2. The project must not redirect user data (application/config/
#     use_custom_user_dir) and Godot must not run self-contained (._sc_ / _sc_
#     next to the executable): either would bypass APPDATA.
#  3. Only then: APPDATA is set to that folder, the Web export template is
#     copied there from the project-local build/r5-web-appdata if missing
#     (never from the user's profile), and Godot reports where it resolved
#     user data and config; anything else -> stop (exit 3).
#  4. The launched Godot is stopped if this script is interrupted or fails.
# usage: [EOR_ISOLATED_DIR=build/<dir>] tools/godot_isolated.sh <godot args...>
ROOT="/d/Echoes of Rain"
cd "$ROOT" || exit 3
G="Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe"
DIR="${EOR_ISOLATED_DIR:-build/r15-appdata}"
fail() { echo "ISOLATION: $1 - not started, nothing written"; exit 3; }
# 1. normalise (the folder may not exist yet: -m) and require <project>/build/
N=$(realpath -m "$ROOT/$DIR" 2>/dev/null) || fail "cannot normalise $DIR"
B=$(realpath -m "$ROOT/build")
case "$N/" in
  "$B"/?*/) ;;
  *) fail "$DIR resolves to $N, outside $B" ;;
esac
# 2. nothing may bypass APPDATA
grep -Eq '^config/use_custom_user_dir *= *true' game/project.godot && fail "project.godot sets use_custom_user_dir"
for m in ._sc_ _sc_; do [ -e "Godot_v4.7.2-stable_win64.exe/$m" ] && fail "self-contained marker $m next to Godot"; done
WIN=$(cygpath -m "$N" 2>/dev/null || echo "$N")
# 3. only now write and launch
export APPDATA="$WIN"
T="$N/Godot/export_templates/4.7.2.stable"
if [ ! -r "$T/web_nothreads_release.zip" ]; then
  mkdir -p "$T" && cp build/r5-web-appdata/Godot/export_templates/4.7.2.stable/web_nothreads_release.zip "$T/" || fail "template copy"
fi
[ -r "$T/web_nothreads_release.zip" ] || fail "export template not readable in $T"
P=$("$G" --headless --path game --script res://tests/print_paths.gd < /dev/null 2>/dev/null | tr -d '\r' | grep '^PATHS')
echo "$P"
case "$P" in
  *"user=$WIN/"*"config=$WIN "*) ;;
  *) fail "Godot resolved paths outside $WIN" ;;
esac
"$G" "$@" < /dev/null &
PID=$!
trap 'kill $PID 2>/dev/null' INT TERM HUP EXIT
wait $PID
RC=$?
trap - INT TERM HUP EXIT
exit $RC
