"""Round 16 browser checks (Playwright, isolated profiles, real keys, the
read-only ?qa_observe=1 snapshot) against the local MOCK gateway on
127.0.0.1:8787 (deterministic stand-in, not a model; its reply shapes copy the
real samples). Each request the game really sends is captured, so the NEXT
turn's context is checked as the game built it.

* refuse    "go into the mine…": decision decline; the proposal still claims a
            promise -> R17: nothing is offered; only Lian's words are kept.
* counter   a different suggestion is offered; No and Esc run nothing.
* ask       ask Qi: a meeting, no message delivered.
* tell      the call-80 shape (promise names only the move): bound to the whole
            plan; delivered once; the follow-up request carries promise_kept,
            before and after a refresh.
* appoint   an appointment the player confirms: stored in the game's words;
            after a refresh the next request still carries it as to do.

Usage: python -X utf8 -I tools/web_r16_check.py --build build/<web> --out build/<new> --browser chrome|edge
Scripted automation, not a human playtest.
"""
import argparse, json, os, subprocess, sys, time
from playwright.sync_api import sync_playwright

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import web_browser_check as w  # noqa: E402
import web_boss_check as b  # noqa: E402
import web_r12_check as r12  # noqa: E402
import web_r14_ai_check as ai  # noqa: E402

check, results, events = w.check, w.results, w.events
FX = os.path.join("build", "r12-evidence", "fixtures", "r12_ai_town.json")


def talk(g, text, label, keep=False, esc=False):
    """E on Ling, free talk, type, Enter; answer an offer (keep, Esc, or the
    default first option = no); leave. Returns (call, offered)."""
    s = g.qa()
    b.need(g.walk_to(s["npcs"]["NPC_LING"] + 10, tol=4, answer_choices=False), label + ": beside Ling")
    g.p.keyboard.press("e")
    b.need(g.choose(1), label + ": free talk")
    b.need(b._wait_until(g, lambda s: s.get("mode") == "input", 10), label + ": the game's text box")
    g.wait(400)
    n = len(ai.calls)
    g.p.keyboard.type(text, delay=25)
    g.p.keyboard.press("Enter")
    t0 = time.time()
    while time.time() - t0 < 30 and not (len(ai.calls) > n and ai.calls[-1]["status"] is not None):
        g.wait(250)
    offered = False
    for _ in range(60):
        g.wait(350)
        s = g.qa()
        if not s or not s["busy"]:
            break
        if s.get("mode") == "choice":
            offered = True
            g.shot(label + "-offer")
            if esc:
                g.p.keyboard.press("Escape")
                esc = False
                continue
            if keep:
                g.p.keyboard.press("ArrowDown")
                g.wait(120)
            g.p.keyboard.press("Enter")
        elif s.get("mode") == "input":
            g.p.keyboard.press("Escape")
        else:
            g.p.keyboard.press("Enter")
    return (ai.calls[-1] if len(ai.calls) > n else None), offered


def kinds(call):
    return [m.get("kind") for m in call["request"]["context"]["memory_summaries"]]


def ling_mems(save):
    return save["npcs"]["NPC_LING"]["memories"]


def run_all(pw, exe, out):
    label = "r16"
    g = r12.boot(pw, exe, out, label, os.path.abspath(FX))
    ai.watch_dialogue(g)
    try:
        # refuse
        c, offered = talk(g, "go into the mine and bring him back", label + "-refuse")
        b.need(c and c["status"] == 200, label + ": refuse: HTTP 200 from the mock")
        check(not offered, label + ": refuse: R17 - a refusal offers nothing (R16 offered the claimed promise)")
        sv = b._export(g, label + "-refuse")
        check([m["kind"] for m in ling_mems(sv)] == ["player_request"], label + ": refuse: default answer keeps only Lian's words",
              json.dumps(ling_mems(sv), ensure_ascii=False))
        # counter: a different suggestion, the player decides (no, Esc, yes)
        c, offered = talk(g, "go to the forest and find him", label + "-counter-no")
        sv = b._export(g, label + "-counter-no")
        check(offered and not sv["npcs"]["NPC_LING"].get("action_plan"), label + ": counter: offered; No -> nothing runs")
        c, offered = talk(g, "go to the forest and find him", label + "-counter-esc", esc=True)
        sv = b._export(g, label + "-counter-esc")
        check(offered and not sv["npcs"]["NPC_LING"].get("action_plan"), label + ": counter: Esc -> nothing runs")
        check(not [m for m in ling_mems(sv) if m["kind"] == "promise"], label + ": counter: no promise after No / Esc")
        # ask
        c, _ = talk(g, "ask qi about the record", label + "-ask")
        b.need(b._wait_until(g, lambda s: abs(s["npcs"].get("NPC_LING", 0) - 1812) < 3, 60), label + ": ask: she reaches the library")
        g.wait(3000)
        sv = b._export(g, label + "-asked")
        check(len(sv["npcs"]["NPC_QI"]["received_claims"]) == 0, label + ": ask: no message delivered")
        # tell
        c, _ = talk(g, "tell qi what he said", label + "-tell")
        g.wait(4000)  # she is already at the library: the tell step runs
        sv = b._export(g, label + "-told")
        pr = [m for m in ling_mems(sv) if m["kind"] == "promise"]
        check(pr and [st["action_id"] for st in pr[0]["promise"]["steps"]] == ["MOVE_TO_KNOWN_LOCATION", "SHARE_CLAIM"],
              label + ": tell: the promise covers the whole plan", json.dumps(pr, ensure_ascii=False))
        rc = sv["npcs"]["NPC_QI"]["received_claims"]
        check(len(rc) == 1 and rc[0]["sender"] == "NPC_LING", label + ": tell: Qi got it once, from Ling", str(rc))
        c, _ = talk(g, "did you do it", label + "-followup")
        check("promise_kept" in kinds(c), label + ": follow-up: the request the game sent says kept", str(kinds(c)))
        check("legacy" not in kinds(c), label + ": follow-up: her real meeting is not unverified", str(kinds(c)))
        g.save_refresh_continue()
        c, _ = talk(g, "did you do it", label + "-followup-refresh")
        check("promise_kept" in kinds(c), label + ": after refresh: still kept", str(kinds(c)))
        # appointment
        c, offered = talk(g, "tomorrow morning the bell tower road together", label + "-appoint", keep=True)
        check(offered, label + ": appointment: offered to the player")
        sv = b._export(g, label + "-appointed")
        ap = [m for m in ling_mems(sv) if m["kind"] == "promise" and m["promise"].get("binding") == "confirmed"]
        check(len(ap) == 1 and ap[0]["promise"]["steps"][0]["target_id"] == "TOWN_BELL_TOWER_ROAD", label + ": appointment: stored once, as confirmed")
        g.save_refresh_continue()
        c, _ = talk(g, "hello", label + "-after-appointment")
        sent = c["request"]["context"]["memory_summaries"]
        check(any(m["kind"] == "promise" and m["event_id"] == ap[0]["event_id"] for m in sent), label + ": after refresh: the appointment is still to do in the request",
              json.dumps(sent, ensure_ascii=False))
        check(not any(m["kind"].startswith("promise") and ("矿坑" in m["summary"] or "mine" in m["summary"].lower()) for m in sent),
              label + ": the refused mine request never appears as a promise")
        r12.persist(out, label + "-calls", ai.calls)
    except b.Abort as e:
        results.append({"ok": False, "check": label + ": run stopped after a failed prerequisite", "detail": str(e)})
    finally:
        g.close()


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--build", required=True)
    ap.add_argument("--out", required=True)
    ap.add_argument("--browser", default="chrome", choices=sorted(w.EXES))
    a = ap.parse_args()
    out = os.path.abspath(os.path.join(a.out, a.browser))
    os.makedirs(out, exist_ok=False)
    srv = subprocess.Popen([sys.executable, "-m", "http.server", "8060", "--bind", "127.0.0.1", "--directory", os.path.abspath(a.build)],
                           stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    time.sleep(1.5)
    exe = w.EXES[a.browser]
    version = ""
    try:
        with sync_playwright() as pw:
            probe = pw.chromium.launch(executable_path=exe, headless=True)
            version = probe.version
            probe.close()
            try:
                run_all(pw, exe, out)
            except Exception as e:  # a crash is a failure, never a pass
                check(False, "r16: script completed", repr(e))
    finally:
        srv.terminate()
    pageerrors = [e for e in events if e[0] == "pageerror"]
    check(not pageerrors, "no uncaught page errors", str(pageerrors[:3]))
    script_err = [e for e in events if e[0] == "console" and ("SCRIPT ERROR" in e[2] or "USER SCRIPT ERROR" in e[2])]
    check(not script_err, "no Godot script errors", str(script_err[:3]))
    r12.persist(out, "results", {"browser": a.browser, "version": version, "build": a.build, "results": results, "events": events})
    failed = [r for r in results if not r["ok"]]
    print("R16 BROWSER CHECKS (%s %s): %d run, %d passed, %d failed" % (a.browser, version, len(results), len(results) - len(failed), len(failed)))
    return 1 if failed or not results else 0


if __name__ == "__main__":
    sys.exit(main())
