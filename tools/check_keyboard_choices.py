"""Keyboard-only check of consecutive dialogue choices (found in Round 8).

Runs res://tests/keyboard_choice_check.tscn at real speed (no --fixed-fps):
it opens the C27 console after a labelled rule setup and sends only Enter key
events. The first plan must be adopted, which needs the second consecutive
choice to have a focused button. Fresh project-internal APPDATA.

Usage: python -I tools/check_keyboard_choices.py   (exit 0 only on success)
"""
import os, subprocess, sys, uuid
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
GODOT = ROOT / "Godot_v4.7.2-stable_win64.exe" / "Godot_v4.7.2-stable_win64_console.exe"
RUNS = 5  # the original defect was a timing race (failed in 1-2 of 3 runs)
out = ROOT / "build" / ("keyboard-choices-" + uuid.uuid4().hex[:8])
passed = 0
for n in range(RUNS):
    (out / str(n) / "appdata").mkdir(parents=True)
    r = subprocess.run([str(GODOT), "--headless", "--path", "game", "res://tests/keyboard_choice_check.tscn"], cwd=ROOT,
                       env=dict(os.environ, APPDATA=str(out / str(n) / "appdata")), capture_output=True, text=True,
                       encoding="utf-8", errors="replace", stdin=subprocess.DEVNULL, timeout=300)
    log = r.stdout + r.stderr
    (out / str(n) / "run.log").write_text(log, encoding="utf-8")
    ok = "KEYBOARD CHOICES RESULT plan=STABILIZE" in log and "SCRIPT ERROR" not in log
    passed += ok
    print(("PASS" if ok else "FAIL") + " run %d: Enter-only keyboard, second consecutive choice focused and selectable" % (n + 1))
print("%d/%d runs passed; logs in %s" % (passed, RUNS, out))
sys.exit(0 if passed == RUNS else 1)
