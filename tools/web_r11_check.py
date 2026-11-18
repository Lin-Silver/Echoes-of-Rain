"""Round 11 browser checks with real keyboard events (Playwright, isolated
profiles, the read-only ?qa_observe=1 snapshot; nothing is injected):

* R11-04  S04 own words: ONE Esc in the focused text box returns to the four
          choices (empty and typed), plus Enter/confirm/reject/no-match.
* R11-01  the QA save with Qi in the archive before C30 (labelled rule
          setup + an accepted director plan): C30 -> C31 -> C32 offline,
          with a save/refresh/Continue after C30.
* R10-01  the genuine Round 9 interrupted C32 save resumes and finishes once.
* R11-03  real natural-P save (earned 55, no rule fixture): the FIRST E at the
          travel pillar opens travel with Ling beside Lian; talking to her
          away from devices still works.

Usage (from the project root):
    python -I tools/web_r11_check.py --build build/<web-dir> --out build/<new-dir> --browser chrome|edge
        --fixtures build/r11-evidence/fixtures --natural-save <save-87-natural-promise.json>
This is scripted automation, not a human playtest.
"""
import argparse, json, os, subprocess, sys, tempfile, time
from playwright.sync_api import sync_playwright

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import web_browser_check as w  # noqa: E402
import web_boss_check as b  # noqa: E402

check, results, events = w.check, w.results, w.events


def boot(pw, exe, out, fixture, label):
    g = b.QaGame(pw, exe, tempfile.mkdtemp(prefix="profile-%s-" % label, dir=out), out)
    g.boot()
    g.import_file(w.TITLE["import"], "save.json", open(fixture, "rb").read())
    g.wait(2000)
    return g


def flags(g):
    s = g.qa()
    return s.get("flags", []) if s else []


def finish(g, seconds=40):
    """Plays lines to the end; a choice here is unexpected (returns False)."""
    end = time.time() + seconds
    while time.time() < end:
        s = g.qa()
        if s and not s["busy"]:
            return True
        if s and s.get("mode") in ("choice", "input"):
            return False
        g.p.keyboard.press("Enter")
        g.wait(260)
    return False


def persist(out, name, value):
    with open(os.path.join(out, name + ".json"), "w", encoding="utf-8") as f:
        json.dump(value, f, ensure_ascii=False, indent=1)


# --- R11-04 ---------------------------------------------------------------------

S04_CASES = [
    # name, typed text (None = none), keys after typing, confirm pick, fallback pick, expected answer, trust
    ("escape-empty", None, "Escape", None, 3, "D", 40),
    ("escape-typed", "I will stay", "Escape", None, 0, "A", 43),
    ("confirmed", "I'll stay with you until the lamp goes out", "Enter", 0, None, "B", 43),
    ("rejected", "Yes, I am afraid too", "Enter", 1, 2, "C", 43),
    ("unmatched", "purple elephants", "Enter", None, 0, "A", 43),
    ("empty-enter", None, "Enter", None, 1, "B", 43),
]


def run_s04(pw, exe, out, fx):
    for name, text, key, confirm, fallback, expect, trust in S04_CASES:
        label = "s04-" + name
        g = boot(pw, exe, out, os.path.join(fx, "s04-pending.json"), label)
        try:
            b.need(g.walk_to(1776, tol=3, answer_choices=False), label + ": to the library")
            g.p.keyboard.press("e")
            b.need(g.choose(0), label + ": stay")
            b.need(g.choose(4), label + ": in my own words")
            b.need(b._wait_until(g, lambda s: s.get("mode") == "input", 15), label + ": the text box")
            g.wait(1000)  # focus settled, past every acceptance guard
            if text is not None:
                g.p.keyboard.type(text, delay=20)
                g.wait(300)
            g.shot(label + "-typed")
            g.p.keyboard.press(key)  # exactly one press
            ok = b._wait_until(g, lambda s: s.get("mode") == "choice", 3 if key == "Escape" else 15)
            before = g.qa()
            persist(out, label + "-after-key", before)
            g.shot(label + "-after-key")
            if key == "Escape":
                check(ok, label + ": ONE Esc returns to the choices", "mode=%s" % (before or {}).get("mode"))
                check(not (before or {}).get("paused", False), label + ": Esc did not open the pause menu")
            else:
                check(ok, label + ": Enter reaches the confirmation or the choices")
            check("LING_LIBRARY_NIGHT" not in (before or {}).get("flags", []), label + ": nothing committed yet")
            if confirm is not None:
                check(g.choose(confirm), label + ": answer the local-match confirmation")
            if fallback is not None:
                check(g.choose(fallback), label + ": pick one of the four answers")
            check(finish(g), label + ": the scene finishes")
            save = b._export(g, label + "-done")
            f = save["world"]["flags"]
            check(f.get("S04_RESPONSE_" + expect) is True and f.get("LING_LIBRARY_NIGHT") is True, label + ": answer " + expect)
            check(save["npcs"]["NPC_LING"]["trust_hidden"] == trust, label + ": trust", str(save["npcs"]["NPC_LING"]["trust_hidden"]))
            check(save["event_ledger"]["applied_event_ids"].count("S04:RESPONSE") == 1, label + ": one response")
            check(bool(f.get("S04_OWN_WORDS")) == (confirm == 0), label + ": own-words marker only after accepting the match")
            if text:
                check(not any(text in m["summary"] for m in save["npcs"]["NPC_LING"]["memories"]), label + ": typed text is not Ling's memory")
        except b.Abort as e:
            results.append({"ok": False, "check": label + ": run stopped after a failed prerequisite", "detail": str(e)})
        finally:
            g.close()


# --- R11-01 ---------------------------------------------------------------------

def run_c30_away(pw, exe, out, fx):
    label = "c30-away"
    g = boot(pw, exe, out, os.path.join(fx, "qi-away-before-c30.json"), label)
    try:
        s = g.qa()
        b.need("EV_CHE_REUNION" in s["flags"] and "PENDANT_8" in s["flags"] and "C30_DONE" not in s["flags"],
               label + ": the QA save (Qi in the archive, C30 due; labelled rule setup + real plan)")
        persist(out, label + "-on-load", s)
        g.shot(label + "-on-load")
        qi0 = s.get("npcs", {}).get("NPC_QI")
        check(qi0 is not None and abs(qi0 - 1872) < 200, label + ": Qi walks in from the archive door (a body)", str(qi0))
        b.need(b._wait_until(g, lambda s: s.get("npcs", {}).get("NPC_QI") is not None and abs(s["npcs"]["NPC_QI"] - 1736) < 3
                             and not b._walking(s, "NPC_QI"), 30), label + ": Qi is back at her desk")
        b.need(g.walk_to(1776, tol=3, answer_choices=False), label + ": to the library door")
        g.p.keyboard.press("e")
        b.need(b._wait_until(g, lambda s: "C30_DONE" in s["flags"], 40), label + ": C30 with Qi in person")
        b._wait_until(g, lambda s: not s["busy"], 20)
        g.shot(label + "-c30-done")
        g.save_refresh_continue()
        mid = b._export(g, label + "-after-refresh")
        check(mid["event_ledger"]["applied_event_ids"].count("C30:RECORD") == 1, label + ": refresh after C30: C30 once")
        b.need(b._wait_until(g, lambda s: "LING_RECORDS_HANDED" in s["flags"], 60), label + ": Ling's handover")
        b.need(b._wait_until(g, lambda s: s.get("npcs", {}).get("NPC_LING") is not None and abs(s["npcs"]["NPC_LING"] - 180) < 3
                             and not b._walking(s, "NPC_LING"), 90), label + ": Ling waits at the town gate")
        g.walk_to(208, tol=6, seconds=90, answer_choices=False)  # C31 opens on the bridge and stops the walk
        b.need(b._wait_until(g, lambda s: s.get("line", "").startswith("C31") or s.get("mode") == "choice", 20),
               label + ": C31 starts on the gate bridge", g.last_line if hasattr(g, "last_line") else "")
        b.need(g.choose(0), label + ": C31 invite")
        b.need(b._wait_until(g, lambda s: "FREE_EXPLORE_10" in s["flags"], 60), label + ": C32 and the chapter end")
        b._wait_until(g, lambda s: not s["busy"], 20)
        g.shot(label + "-free")
        done = b._export(g, label + "-finished")
        led = done["event_ledger"]["applied_event_ids"]
        for e in ("C30:RECORD", "C31:PROMISE", "C32:FREE"):
            check(led.count(e) == 1, label + ": %s once" % e)
        check(done["npcs"]["NPC_QI"]["memory_event_ids"].count("C30:RECORD") == 1, label + ": Qi's C30 memory once")
        g.save_refresh_continue()
        again = b._export(g, label + "-reloaded")
        check(again["event_ledger"]["applied_event_ids"] == led, label + ": reloading the finished chapter changes nothing")
    except b.Abort as e:
        results.append({"ok": False, "check": label + ": run stopped after a failed prerequisite", "detail": str(e)})
    finally:
        g.close()


def run_old_c32(pw, exe, out, fx):
    label = "old-c32"
    g = boot(pw, exe, out, os.path.join(fx, "r9-c32-reloaded.json"), label)
    try:
        check(b._wait_until(g, lambda s: s.get("line") in ("C32-01", "C31-X-COMPANION"), 15), label + ": resumes by itself")
        check(finish(g), label + ": finishes without a question")
        done = b._export(g, label + "-finished")
        led = done["event_ledger"]["applied_event_ids"]
        check(done["world"]["flags"].get("FREE_EXPLORE_10") is True and led.count("C31:PROMISE") == 1 and led.count("C32:FREE") == 1,
              label + ": promise and completion once")
    finally:
        g.close()


# --- R11-03 ---------------------------------------------------------------------

def run_companion(pw, exe, out, natural_save):
    src = json.load(open(natural_save, encoding="utf-8"))
    ok_src = src["world"]["flags"].get("COMPANION_JOINED") is True and src["npcs"]["NPC_LING"]["trust_hidden"] == 55 \
        and not any(x.startswith("FIXTURE:") for x in src["event_ledger"]["applied_event_ids"])
    check(ok_src, "companion: a real browser natural-P save (earned 55, no rule fixture)")
    for target in (232, 208):
        label = "companion-pillar-%d" % target
        g = boot(pw, exe, out, natural_save, label)
        try:
            if target == 232:
                g.walk_to(208, tol=2, answer_choices=False)
                g.wait(1500)  # Ling settles; Lian turns back toward her
            g.walk_to(target, tol=2, answer_choices=False)
            before = g.qa()
            g.last_line = ""
            g.p.keyboard.press("e")  # the first and only press
            g.wait(700)
            b._wait_until(g, lambda s: s.get("mode") == "choice", 6)
            after = g.qa()
            persist(out, label, {"before": before, "after": after})
            g.shot(label)
            check(after.get("mode") == "choice" and g.last_line == "TRAVEL-X-ASK", "R11-03: FIRST E opens travel at x=%d" % target,
                  "line=%s player_x=%s ling_x=%s" % (g.last_line, before.get("x"), before.get("npcs", {}).get("NPC_LING")))
        finally:
            g.close()
    label = "companion-talk"
    g = boot(pw, exe, out, natural_save, label)
    try:
        g.walk_to(1150, tol=4, answer_choices=False)
        g.wait(1500)
        s = g.qa()
        ling = s.get("npcs", {}).get("NPC_LING")
        if ling is not None:
            g.walk_to(ling + (8 if ling > s["x"] else -8), tol=3, answer_choices=False)
        before = g.qa()
        g.last_line = ""
        g.p.keyboard.press("e")
        g.wait(700)
        b._wait_until(g, lambda s: bool(s.get("line")), 6)
        persist(out, label, {"before": before, "line": g.last_line})
        # Her own lines: the ending reaction (E-X-REPORT-*, E0x-*) or the companion line.
        check(g.last_line.startswith("E-X-REPORT") or g.last_line.startswith("E0") or g.last_line == "C31-X-COMPANION-TALK",
              "R11-03: away from devices E talks to Ling", "line=%s player_x=%s ling_x=%s" % (
                  g.last_line, before.get("x"), before.get("npcs", {}).get("NPC_LING")))
        g.shot(label)
    finally:
        g.close()


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--build", required=True)
    ap.add_argument("--out", required=True)
    ap.add_argument("--browser", default="chrome", choices=sorted(w.EXES))
    ap.add_argument("--fixtures", default=os.path.join("build", "r11-evidence", "fixtures"))
    ap.add_argument("--natural-save", required=True)
    ap.add_argument("--port", type=int, default=8070)
    ap.add_argument("--only", default="", help="comma list of: s04,c30,c32,companion")
    a = ap.parse_args()
    out = os.path.abspath(os.path.join(a.out, a.browser))
    os.makedirs(out, exist_ok=False)
    w.URL = "http://127.0.0.1:%d/" % a.port
    b.QA_URL = w.URL + "?qa_observe=1"
    srv = subprocess.Popen([sys.executable, "-m", "http.server", str(a.port), "--bind", "127.0.0.1",
                            "--directory", os.path.abspath(a.build)], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    time.sleep(1.5)
    exe = w.EXES[a.browser]
    version = ""
    fx = os.path.abspath(a.fixtures)
    try:
        with sync_playwright() as pw:
            probe = pw.chromium.launch(executable_path=exe, headless=True)
            version = probe.version
            probe.close()
            only = [x for x in a.only.split(",") if x]
            for key, fun, args in (("s04", run_s04, (fx,)), ("c30", run_c30_away, (fx,)), ("c32", run_old_c32, (fx,)),
                                   ("companion", run_companion, (os.path.abspath(a.natural_save),))):
                if only and key not in only:
                    continue
                try:
                    fun(pw, exe, out, *args)
                except Exception as e:  # a crash is a failure, never a pass
                    check(False, fun.__name__ + ": script completed", repr(e))
    finally:
        srv.terminate()
    pageerrors = [e for e in events if e[0] == "pageerror"]
    check(not pageerrors, "no uncaught page errors", str(pageerrors[:3]))
    script_err = [e for e in events if e[0] == "console" and ("SCRIPT ERROR" in e[2] or "USER SCRIPT ERROR" in e[2])]
    check(not script_err, "no Godot script errors", str(script_err[:3]))
    persist(out, "results", {"browser": a.browser, "version": version, "build": a.build, "results": results, "events": events})
    failed = [r for r in results if not r["ok"]]
    for r in results:
        print(("INFO " if r.get("info") else ("PASS " if r["ok"] else "FAIL ")) + r["check"] + (("  [" + r["detail"] + "]") if r.get("detail") else ""))
    print("R11 BROWSER CHECKS (%s %s): %d run, %d passed, %d failed" % (a.browser, version, len(results), len(results) - len(failed), len(failed)))
    return 1 if failed or not results else 0


if __name__ == "__main__":
    sys.exit(main())
