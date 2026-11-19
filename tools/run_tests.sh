#!/bin/sh
# The one test entry (version-controlled). Every Godot launch goes through
# tools/godot_isolated.sh (project-local user data and editor settings).
#   sh tools/run_tests.sh                 import + full suite (--fixed-fps 60)
#   sh tools/run_tests.sh <filter>        one test file or method (substring)
#   sh tools/run_tests.sh --e2e [filter]  network tests against local MOCK
#                                         gateways it starts (8787, delayed 8789)
#                                         and stops on any exit; real time
# Logs: build/test-logs/<timestamp>-<name>.txt; exit code = the runner's.
cd "/d/Echoes of Rain"
mkdir -p build/test-logs
TS=$(date +%Y%m%d-%H%M%S)
E2E=0
[ "$1" = "--e2e" ] && { E2E=1; shift; }
F="$1"
sh tools/godot_isolated.sh --headless --path game --import > build/test-logs/$TS-import.txt 2>&1 || { echo "IMPORT FAILED (see build/test-logs/$TS-import.txt)"; exit 1; }
if [ $E2E = 1 ]; then
  ALLOWED_ORIGINS="http://127.0.0.1:8060" node gateway/src/dev_server.mjs 8787 > build/test-logs/$TS-mock-8787.txt 2>&1 &
  M1=$!
  ALLOWED_ORIGINS="http://127.0.0.1:8060" EOR_MOCK_DELAY_MS=6000 node gateway/src/dev_server.mjs 8789 > build/test-logs/$TS-mock-8789.txt 2>&1 &
  M2=$!
  trap 'kill $M1 $M2 2>/dev/null' INT TERM HUP EXIT
  sleep 2
  set -- ${F:-test_ai_integration test_round11_visible_loop round15_wait round16_ui_loop round17_ui}
  RC=0
  for f in "$@"; do
    EOR_GATEWAY_E2E=1 EOR_DELAY_GATEWAY=http://127.0.0.1:8789 sh tools/godot_isolated.sh --headless --path game res://tests/test_runner.tscn -- --filter=$f > build/test-logs/$TS-e2e-$f.txt 2>&1 || RC=1
    echo "e2e $f: $(grep -E '^TESTS:' build/test-logs/$TS-e2e-$f.txt)"
  done
  exit $RC
fi
NAME=${F:-full}
ARGS=""
[ -n "$F" ] && ARGS="-- --filter=$F"
sh tools/godot_isolated.sh --headless --fixed-fps 60 --path game res://tests/test_runner.tscn $ARGS > build/test-logs/$TS-$NAME.txt 2>&1
RC=$?
grep -E "^TESTS:|^\[FAIL\]" build/test-logs/$TS-$NAME.txt
echo "log: build/test-logs/$TS-$NAME.txt"
exit $RC
