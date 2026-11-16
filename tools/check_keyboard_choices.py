"""Keyboard-only check of consecutive dialogue choices (found in Round 8).

Runs res://tests/keyboard_choice_check.tscn at real speed (no --fixed-fps):
it opens the C27 console after a labelled rule setup and sends only Enter key
events. A run PASSES only if the child exits 0, prints the success marker
(the first plan adopted, which needs the second consecutive choice to have a
focused button), and logs no engine/script error ("ERROR:" / "SCRIPT ERROR").
Warnings are allowed. Five runs, because the original defect was a race.

Usage:
    python -I tools/check_keyboard_choices.py              (exit 0 only if all runs pass)
    python -I tools/check_keyboard_choices.py --self-check (wrapper logic only, no Godot)
"""
import os, subprocess, sys, uuid
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
GODOT = ROOT / "Godot_v4.7.2-stable_win64.exe" / "Godot_v4.7.2-stable_win64_console.exe"
MARKER = "KEYBOARD CHOICES RESULT plan=STABILIZE"
RUNS = 5


def judge(returncode, log):
    """A run passes only with exit 0, the marker, and no engine/script error."""
    errors = [l for l in log.splitlines() if l.startswith("ERROR:") or "SCRIPT ERROR" in l]
    return returncode == 0 and MARKER in log and not errors


def run_godot(appdata):
    r = subprocess.run([str(GODOT), "--headless", "--path", "game", "res://tests/keyboard_choice_check.tscn"], cwd=ROOT,
                       env=dict(os.environ, APPDATA=str(appdata)), capture_output=True, text=True,
                       encoding="utf-8", errors="replace", stdin=subprocess.DEVNULL, timeout=300)
    return r.returncode, r.stdout + r.stderr


def main(run=run_godot, out=None, runs=RUNS, quiet=False):
    out = out or ROOT / "build" / ("keyboard-choices-" + uuid.uuid4().hex[:8])
    passed = 0
    for n in range(runs):
        (out / str(n) / "appdata").mkdir(parents=True, exist_ok=True)
        code, log = run(out / str(n) / "appdata")
        (out / str(n) / "run.log").write_text(log, encoding="utf-8")
        ok = judge(code, log)
        passed += ok
        if not quiet:
            print(("PASS" if ok else "FAIL") + " run %d (child exit %d): Enter-only keyboard, second consecutive choice focused and selectable" % (n + 1, code))
    if not quiet:
        print("%d/%d runs passed; logs in %s" % (passed, runs, out))
    return 0 if passed == runs else 1


def self_check():
    """R9-02: the wrapper must fail on a late non-zero exit or a late error."""
    out = ROOT / "build" / ("keyboard-choices-selfcheck-" + uuid.uuid4().hex[:8])
    cases = [
        ("normal success", lambda a: (0, "start\n" + MARKER + "\n"), 0),
        ("non-zero exit after the marker", lambda a: (9, MARKER + "\n"), 1),
        ("engine ERROR after the marker", lambda a: (0, MARKER + "\nERROR: injected late engine error\n"), 1),
        ("SCRIPT ERROR after the marker", lambda a: (0, MARKER + "\nSCRIPT ERROR: injected\n"), 1),
        ("warning only", lambda a: (0, MARKER + "\nWARNING: harmless\n"), 0),
        ("no marker", lambda a: (0, "nothing\n"), 1),
    ]
    ok_all = True
    for name, fake, want in cases:
        got = main(run=fake, out=out / name.replace(" ", "_"), runs=2, quiet=True)
        ok = got == want
        ok_all &= ok
        print(("PASS" if ok else "FAIL") + " self-check: %s -> wrapper exit %d (expected %d)" % (name, got, want))
    return 0 if ok_all else 1


if __name__ == "__main__":
    sys.exit(self_check() if "--self-check" in sys.argv else main())
