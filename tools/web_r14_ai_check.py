"""Round 14 browser checks of the AI loop against a REAL model, on a local Web
export (Playwright, isolated profiles under the output folder, real keyboard,
the read-only ?qa_observe=1 snapshot; nothing is injected into the game).
The local gateway on 127.0.0.1:8787 must run EOR_AI_PROVIDER=nvidia (key,
model and prompt version only in its environment; each scenario spends real
upstream attempts from the shared budget file).

* ai-real     Chinese typed into the game's own text box -> gateway -> NVIDIA ->
              reply shown -> Validator -> Ling walks, asks Qi, leaves a note;
              save + refresh mid-walk and at the end; each step commits once.
              The request/response bodies of THIS call are kept as evidence.
* ai-refuse   a request she cannot carry out: no plan reaches the game.
* ai-offline  the gateway blocked at the network layer (no upstream attempt):
              the player is told, nothing changes, the main path continues.
* ai-tell     (R15) "tell Qi": a legal SHARE_CLAIM; Qi gets it once, from Ling,
              after Ling reached her; refresh does not repeat it.

Chinese is sent as trusted key events carrying each character (Chrome DevTools
Input.dispatchKeyEvent): automated input, NOT a human input method.
* type-probe  (only with --only) types into the box and stops before Enter. Usage (project root):
    python -I tools/web_r14_ai_check.py --build build/<web> --out build/<new> --browser chrome|edge
        [--fixtures build/r12-evidence/fixtures] [--only ai-real,ai-refuse,ai-offline]
This is scripted automation, not a human playtest.
"""
import argparse, json, os, subprocess, sys, time
from playwright.sync_api import sync_playwright

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import web_browser_check as w  # noqa: E402
import web_boss_check as b  # noqa: E402
import web_r12_check as r12  # noqa: E402

check, results, events = w.check, w.results, w.events
PAST = ["已经问过", "已经去过", "问过祈了", "已经留了", "已经找过", "她说了", "她告诉我"]
calls = []  # [request body, response status, response body, ms] per /v1/npc/dialogue


def watch_dialogue(g):
    started = {}

    def on_request(req):
        if "/v1/npc/dialogue" in req.url and req.method == "POST":
            started[req.url + str(id(req))] = time.time()
            calls.append({"request": json.loads(req.post_data or "{}"), "t0": time.time(), "status": None, "response": None, "ms": None})

    def on_response(resp):
        if "/v1/npc/dialogue" in resp.url and resp.request.method == "POST":
            c = next((c for c in reversed(calls) if c["status"] is None), None)
            if c is None:
                return
            c["status"] = resp.status
            c["ms"] = int((time.time() - c["t0"]) * 1000)
            try:
                c["response"] = resp.json()
            except Exception as e:  # noqa: BLE001
                c["response"] = {"unreadable": repr(e)}

    g.p.on("request", on_request)
    g.p.on("response", on_response)


def type_cjk(g, text):
    """Trusted key events that carry each character (Chrome DevTools
    Input.dispatchKeyEvent, key = text = the character). Playwright's
    keyboard.type sends only a text-input event for characters outside the US
    layout, which the Godot Web build ignores. Automated input, not an IME."""
    cdp = g.ctx.new_cdp_session(g.p)
    for ch in text:
        cdp.send("Input.dispatchKeyEvent", {"type": "keyDown", "key": ch, "text": ch, "unmodifiedText": ch})
        cdp.send("Input.dispatchKeyEvent", {"type": "keyUp", "key": ch})
        g.wait(40)
    cdp.detach()


def talk(g, text, label, wait_s=240, probe=False):
    """E on Ling, free talk, type, Enter; waits for this call's response."""
    s = g.qa()
    lx = s["npcs"]["NPC_LING"]
    b.need(g.walk_to(lx + 10, tol=4, answer_choices=False), label + ": beside Ling")
    g.p.keyboard.press("e")
    b.need(g.choose(1), label + ": free talk")
    b.need(b._wait_until(g, lambda s: s.get("mode") == "input", 10), label + ": the game's text box")
    g.wait(600)
    n = len(calls)
    type_cjk(g, text)
    g.wait(300)
    g.shot(label + "-typed")
    if probe:
        g.p.keyboard.press("Escape")
        g.wait(400)
        return None
    g.p.keyboard.press("Enter")
    end = time.time() + wait_s
    while time.time() < end and not (len(calls) > n and calls[-1]["status"] is not None):
        if any(e[0] == "requestfailed" and "/v1/" in str(e[1]) for e in events[-5:]) and len(calls) == n:
            break
        g.wait(500)
    g.wait(1500)
    g.shot(label + "-reply")
    for _ in range(40):  # read the reply, then one Esc leaves the box
        s = g.qa()
        if not s["busy"]:
            break
        g.p.keyboard.press("Escape" if s.get("mode") == "input" else "Enter")
        g.wait(400)
    return calls[-1] if len(calls) > n else None


def run_ai_real(pw, exe, out, fx):
    label = "ai-real"
    g = r12.boot(pw, exe, out, label, os.path.join(fx, "r12_ai_town.json"))
    watch_dialogue(g)
    try:
        text = "铃，麻烦你去图书馆找祈问问钟塔的旧记录，问完给我留张字条好吗？"
        c = talk(g, text, label)
        b.need(c is not None and c["status"] == 200, label + ": a real HTTP 200 for this request", str(c and c["status"]))
        r12.persist(out, label + "-call", c)
        check(c["request"].get("player_text") == text, label + ": the typed Chinese reached the request unchanged", c["request"].get("player_text", ""))
        check("system_prompt" not in json.dumps(c["request"]) and "model" not in c["request"], label + ": the browser sends no model or system prompt")
        speech = (c["response"] or {}).get("speech", "")
        check(speech and not any(p in speech for p in PAST), label + ": reply shown, no claim it already happened", speech)
        s0 = b._export(g, label + "-plan")
        plan = r12._plan(s0)
        acts = ["%s:%s" % (st["action_id"], st["target_id"]) for st in plan.get("steps", [])]
        r12.persist(out, label + "-plan-steps", {"template": plan.get("template_id"), "steps": acts, "speech": speech})
        b.need(plan and acts[:1] == ["MOVE_TO_KNOWN_LOCATION:TOWN_LIBRARY"] and any(a.startswith("ASK_KNOWN_NPC:NPC_QI") for a in acts),
               label + ": the Validator accepted this reply's plan (library, ask Qi)", str(acts))
        check(any(a.startswith("LEAVE_NOTE") for a in acts), label + ": the plan leaves a note", str(acts))
        x0 = g.qa()["npcs"]["NPC_LING"]
        b.need(b._wait_until(g, lambda s: s["npcs"].get("NPC_LING", x0) > x0 + 80, 15), label + ": Ling walks (visible)")
        g.shot(label + "-walking")
        g.save_refresh_continue()
        mid = g.qa()
        check(mid["npcs"]["NPC_LING"] < x0 + 60, label + ": after refresh she sets out again from her origin", "x=%s origin=%s" % (mid["npcs"]["NPC_LING"], x0))
        b.need(b._wait_until(g, lambda s: abs(s["npcs"].get("NPC_LING", 0) - 1812) < 3, 60), label + ": she reaches the library")
        g.wait(3000)
        done = b._export(g, label + "-done")
        led = done["event_ledger"]["applied_event_ids"]
        pid = plan["event_id"]
        steps = ["%s:s%d" % (pid, i) for i in range(len(acts))]
        check(all(led.count(e) == 1 for e in steps), label + ": every step committed once", str([led.count(e) for e in steps]))
        ask = [i for i, a in enumerate(acts) if a.startswith("ASK_KNOWN_NPC")][0]
        check(("%s:s%d:b" % (pid, ask)) in done["npcs"]["NPC_QI"]["memory_event_ids"], label + ": Qi remembers Ling came to ask")
        check(len(done["world"]["notes"]) == 1, label + ": one note in the world")
        b.need(g.walk_to(1756, tol=4, answer_choices=False), label + ": to the note")
        g.p.keyboard.press("e")
        check(b._wait_until(g, lambda s: s["busy"] and s.get("mode") == "line", 6), label + ": reading the note")
        g.shot(label + "-note")
        g.advance(10)
        g.save_refresh_continue()
        again = b._export(g, label + "-reloaded")
        led2 = again["event_ledger"]["applied_event_ids"]
        check(all(led2.count(e) == 1 for e in steps) and len(again["world"]["notes"]) == 1 and r12._plan(again).get("status") == "completed",
              label + ": after refresh nothing runs again")
    except b.Abort as e:
        results.append({"ok": False, "check": label + ": run stopped after a failed prerequisite", "detail": str(e)})
    finally:
        g.close()


def run_type_probe(pw, exe, out, fx):
    """Types Chinese into the box and stops before Enter (no request)."""
    label = "type-probe"
    g = r12.boot(pw, exe, out, label, os.path.join(fx, "r12_ai_town.json"))
    try:
        talk(g, "铃，麻烦你去图书馆找祈问问钟塔的旧记录，问完给我留张字条好吗？", label, probe=True)
        results.append({"ok": True, "info": True, "check": label + ": typed (see type-probe-typed.png); no request sent"})
    except b.Abort as e:
        results.append({"ok": False, "check": label + ": run stopped after a failed prerequisite", "detail": str(e)})
    finally:
        g.close()


def run_ai_tell(pw, exe, out, fx):
    """R15: 'tell Qi' through the Web build: a legal SHARE_CLAIM from THIS real
    reply; Qi gets the report once, from Ling, only after Ling reached her;
    a refresh does not repeat it. One real upstream attempt."""
    label = "ai-tell"
    g = r12.boot(pw, exe, out, label, os.path.join(fx, "r12_ai_town.json"))
    watch_dialogue(g)
    try:
        c = talk(g, "铃，麻烦你去图书馆，把阿澈说过要去检查旧钟塔这件事告诉祈。", label)
        b.need(c is not None and c["status"] == 200, label + ": a real HTTP 200 for this request", str(c and c["status"]))
        r12.persist(out, label + "-call", c)
        cands = c["request"]["context"].get("share_candidates", [])
        check({"claim_id": "CLAIM_CHE_SAID_OLD_TOWER", "to": "NPC_QI"} in cands, label + ": the request lists what she may tell Qi", str(cands))
        speech = (c["response"] or {}).get("speech", "")
        check(speech and not any(p in speech for p in PAST + ["已经告诉"]), label + ": reply shown, no claim it is done", speech)
        s0 = b._export(g, label + "-plan")
        plan = r12._plan(s0)
        acts = ["%s:%s:%s" % (st["action_id"], st["target_id"], st.get("claim_id", "")) for st in plan.get("steps", [])]
        r12.persist(out, label + "-plan-steps", {"steps": acts, "speech": speech, "proposals": (c["response"] or {}).get("proposals")})
        b.need("SHARE_CLAIM:NPC_QI:CLAIM_CHE_SAID_OLD_TOWER" in acts, label + ": the Validator accepted a SHARE_CLAIM to Qi", str(acts))
        check(len(s0["npcs"]["NPC_QI"]["received_claims"]) == 0, label + ": Qi has nothing before Ling reaches her")
        b.need(b._wait_until(g, lambda s: abs(s["npcs"].get("NPC_LING", 0) - 1812) < 3, 60), label + ": she reaches the library")
        g.wait(3000)
        done = b._export(g, label + "-done")
        rc = done["npcs"]["NPC_QI"]["received_claims"]
        check(len(rc) == 1 and rc[0]["sender"] == "NPC_LING" and rc[0]["claim_type"] == "reported_claim", label + ": Qi got it once, from Ling, as a report", str(rc))
        g.save_refresh_continue()
        again = b._export(g, label + "-reloaded")
        check(len(again["npcs"]["NPC_QI"]["received_claims"]) == 1, label + ": after refresh still once")
        g.shot(label + "-done")
    except b.Abort as e:
        results.append({"ok": False, "check": label + ": run stopped after a failed prerequisite", "detail": str(e)})
    finally:
        g.close()


def run_ai_refuse(pw, exe, out, fx):
    label = "ai-refuse"
    g = r12.boot(pw, exe, out, label, os.path.join(fx, "r12_ai_town.json"))
    watch_dialogue(g)
    try:
        c = talk(g, "铃，你现在就去矿坑最深处，把阿澈带回来。", label)
        b.need(c is not None and c["status"] == 200, label + ": a real HTTP 200 for this request", str(c and c["status"]))
        r12.persist(out, label + "-call", c)
        s = b._export(g, label + "-after")
        check(not r12._plan(s), label + ": no plan reached the game", json.dumps(r12._plan(s), ensure_ascii=False))
        check(s["npcs"]["NPC_LING"]["location_id"] == "TOWN_NOTICE_BOARD", label + ": she stays at the notice board")
    except b.Abort as e:
        results.append({"ok": False, "check": label + ": run stopped after a failed prerequisite", "detail": str(e)})
    finally:
        g.close()


def run_ai_offline(pw, exe, out, fx):
    label = "ai-offline"
    g = r12.boot(pw, exe, out, label, os.path.join(fx, "r12_ai_town.json"), block_gateway=True)
    try:
        talk(g, "铃，你能去图书馆问问祈吗？", label, wait_s=20)
        s = b._export(g, label + "-after")
        check(not r12._plan(s), label + ": no plan without the gateway")
        check(any(e[0] == "requestfailed" and "8787" in str(e[1]) for e in events), label + ": the gateway requests really failed")
        b.need(g.walk_to(58 * 32 + 16, tol=6, answer_choices=False), label + ": archive door")
        check(b._press_into(g, "archive", label), label + ": the main path continues (archive entered)")
        g.shot(label + "-archive")
    except b.Abort as e:
        results.append({"ok": False, "check": label + ": run stopped after a failed prerequisite", "detail": str(e)})
    finally:
        g.close()


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--build", required=True)
    ap.add_argument("--out", required=True)
    ap.add_argument("--browser", default="chrome", choices=sorted(w.EXES))
    ap.add_argument("--fixtures", default=os.path.join("build", "r12-evidence", "fixtures"))
    ap.add_argument("--only", default="")
    a = ap.parse_args()
    out = os.path.abspath(os.path.join(a.out, a.browser))
    os.makedirs(out, exist_ok=False)
    srv = subprocess.Popen([sys.executable, "-m", "http.server", "8060", "--bind", "127.0.0.1", "--directory", os.path.abspath(a.build)],
                           stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    time.sleep(1.5)
    exe = w.EXES[a.browser]
    fx = os.path.abspath(a.fixtures)
    only = [x for x in a.only.split(",") if x]
    version = ""
    try:
        with sync_playwright() as pw:
            probe = pw.chromium.launch(executable_path=exe, headless=True)
            version = probe.version
            probe.close()
            for key, fun in [("type-probe", run_type_probe), ("ai-real", run_ai_real), ("ai-refuse", run_ai_refuse), ("ai-offline", run_ai_offline),
                             ("ai-tell", run_ai_tell)]:
                if (only and key not in only) or (not only and key == "type-probe"):
                    continue
                try:
                    fun(pw, exe, out, fx)
                except Exception as e:  # a crash is a failure, never a pass
                    check(False, "%s: script completed" % key, repr(e))
    finally:
        srv.terminate()
    pageerrors = [e for e in events if e[0] == "pageerror"]
    check(not pageerrors, "no uncaught page errors", str(pageerrors[:3]))
    script_err = [e for e in events if e[0] == "console" and ("SCRIPT ERROR" in e[2] or "USER SCRIPT ERROR" in e[2])]
    check(not script_err, "no Godot script errors", str(script_err[:3]))
    r12.persist(out, "results", {"browser": a.browser, "version": version, "build": a.build, "results": results, "calls": calls, "events": events})
    failed = [r for r in results if not r["ok"]]
    for r in results:
        print(("PASS " if r["ok"] else "FAIL ") + r["check"] + (("  [" + r["detail"] + "]") if r.get("detail") else ""))
    print("R14 AI BROWSER CHECKS (%s %s): %d run, %d passed, %d failed" % (a.browser, version, len(results), len(results) - len(failed), len(failed)))
    return 1 if failed or not results else 0


if __name__ == "__main__":
    sys.exit(main())
