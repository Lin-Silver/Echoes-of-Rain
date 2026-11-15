"""Proves that test entry points never touch the player's real save slot.

Creates a fresh, project-internal APPDATA, seeds the *official* slot
(slot_1.json, slot_1.bak.json) and settings.cfg with a valid fixture, runs
every test entry point against it, and compares SHA-256 before/after.

Usage: python -I tools/check_test_isolation.py [--skip-visual]
Exit code 0 only if every seeded file is byte-identical afterwards.
"""
import hashlib
import json
import os
import subprocess
import sys
import uuid
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
GODOT = ROOT / "Godot_v4.7.2-stable_win64.exe" / "Godot_v4.7.2-stable_win64_console.exe"


def sha(p: Path):
    return hashlib.sha256(p.read_bytes()).hexdigest() if p.exists() else None


def main():
    skip_visual = "--skip-visual" in sys.argv
    out = ROOT / "build" / ("isolation-check-" + uuid.uuid4().hex[:8])
    appdata = out / "appdata"
    user = appdata / "Godot" / "app_userdata" / "Echoes of Rain"
    (user / "saves").mkdir(parents=True)
    fixture = (ROOT / "game/tests/fixtures/save_forest_milestone_4f0e540.json").read_bytes()
    seeded = [user / "saves" / "slot_1.json", user / "saves" / "slot_1.bak.json", user / "settings.cfg"]
    seeded[0].write_bytes(fixture)
    seeded[1].write_bytes(fixture)
    seeded[2].write_text('[settings]\n\nlocale="zh_CN"\nai_enabled=false\n', encoding="utf-8")
    before = {p.name: sha(p) for p in seeded}
    env = dict(os.environ, APPDATA=str(appdata))
    env.pop("EOR_GATEWAY_E2E", None)
    runs = [
        ("full", ["--headless", "--fixed-fps", "60", "--path", "game", "res://tests/test_runner.tscn"], {}),
        ("filtered", ["--headless", "--fixed-fps", "60", "--path", "game", "res://tests/test_runner.tscn", "--", "--filter=test_mine_rules"], {}),
        ("http_filter", ["--headless", "--path", "game", "res://tests/test_runner.tscn", "--", "--filter=test_ai_integration"], {"EOR_GATEWAY_E2E": "1"}),
    ]
    if not skip_visual:
        runs.append(("visual_mine", ["--path", "game", "res://tests/visual_mine.tscn", "--", "--out=" + str(out / "visual_mine")], {}))
    results = []
    for name, args, extra in runs:
        log = out / (name + ".log")
        with log.open("w", encoding="utf-8") as f:
            r = subprocess.run([str(GODOT)] + args, cwd=ROOT, env=dict(env, **extra), stdout=f, stderr=subprocess.STDOUT, stdin=subprocess.DEVNULL, timeout=1500)
        results.append({"run": name, "exit": r.returncode, "log": str(log)})
        print(name, "exit", r.returncode)
    after = {p.name: sha(p) for p in seeded}
    ok = before == after
    report = {"isolated_appdata": str(appdata), "before": before, "after": after, "runs": results, "official_slot_untouched": ok}
    (out / "result.json").write_text(json.dumps(report, indent=2), encoding="utf-8")
    print(json.dumps(report, indent=2))
    sys.exit(0 if ok else 1)


if __name__ == "__main__":
    main()
