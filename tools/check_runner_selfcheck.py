"""Self-check of the Godot test runner's error accounting (R6-02).

Runs the runner on res://tests/selfcheck, whose suite logs an error from a
GameState NEW_GAME signal callback (test setup, outside the test body), and
requires: exit code != 0, the test reported FAIL, and the error text in the
failure list. Uses a fresh project-internal APPDATA.

Usage: python -I tools/check_runner_selfcheck.py
Exit code 0 only if the runner correctly failed.
"""
import os
import subprocess
import sys
import uuid
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
GODOT = ROOT / "Godot_v4.7.2-stable_win64.exe" / "Godot_v4.7.2-stable_win64_console.exe"


def main():
    out = ROOT / "build" / ("runner-selfcheck-" + uuid.uuid4().hex[:8])
    (out / "appdata").mkdir(parents=True)
    env = dict(os.environ, APPDATA=str(out / "appdata"))
    r = subprocess.run([str(GODOT), "--headless", "--path", "game", "res://tests/test_runner.tscn", "--",
                        "--tests-dir=res://tests/selfcheck"], cwd=ROOT, env=env, capture_output=True,
                       text=True, encoding="utf-8", errors="replace", stdin=subprocess.DEVNULL, timeout=600)
    log = r.stdout + r.stderr
    (out / "runner.log").write_text(log, encoding="utf-8")
    checks = {
        "exit_nonzero": r.returncode != 0,
        "test_reported_fail": "[FAIL] test_runner_setup_error.gd::test_body_is_clean" in log,
        "error_in_failures": "FAILURE " in log and "SELFCHECK_SETUP_ERROR" in log,
        "zero_passed": "0 passed" in log,
    }
    for k, v in checks.items():
        print(("PASS " if v else "FAIL ") + k)
    print("runner exit", r.returncode, "log", out / "runner.log")
    sys.exit(0 if all(checks.values()) else 1)


if __name__ == "__main__":
    main()
