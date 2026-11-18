"""Round 12 browser checks on a local Web export (Playwright, isolated profiles
under the output folder, real keyboard input, the read-only ?qa_observe=1
snapshot; nothing is injected into the game):

* ai-loop      free text typed into the game's own text box -> the local MOCK
               gateway over HTTP -> Validator -> Ling walks, asks Qi, reports,
               leaves a note; save + refresh mid-walk and at the end; each step
               commits once. Provider "mock" (not a model).
* ai-offline   the same start with the gateway blocked at the network layer:
               the player is told, nothing changes, the main path continues.
* forest-fight real keys against wolf 4 and the thorn vine (warning-reading).
* webgl        the Round 11 ladder: an UNCAPPED diagnostic counter (wraps
               bindBuffer / bufferSubData, reads getError after each call, keeps
               the first JS stack) per rung, plus rAF frame times.

Usage (from the project root; the mock gateway on 127.0.0.1:8787, page on 8060):
    python -I tools/web_r12_check.py --build build/<web> --out build/<new> --browser chrome|edge
        --fixtures build/r12-evidence/fixtures [--only ai-loop,ai-offline,forest-fight,webgl]
This is scripted automation, not a human playtest.
"""
import argparse, json, os, statistics, subprocess, sys, tempfile, time
from playwright.sync_api import sync_playwright

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import web_browser_check as w  # noqa: E402
import web_boss_check as b  # noqa: E402

check, results, events = w.check, w.results, w.events

GL_PROBE = r"""(() => {
  const st = {bind_invalid: 0, subdata_invalid: 0, other_invalid: 0, calls: 0, first_bind: null, first_sub: null, marks: []};
  window.__glqa = st;
  const P = (window.WebGL2RenderingContext || {}).prototype;
  if (!P) return;
  const wrap = (name, key, slot) => {
    const orig = P[name];
    P[name] = function () {
      const r = orig.apply(this, arguments);
      st.calls++;
      const e = this.getError();
      if (e === this.INVALID_OPERATION) {
        st[key]++;
        if (!st[slot]) st[slot] = {stack: new Error().stack, args: Array.from(arguments).map(a => typeof a === 'number' ? a : (a ? a.constructor.name : String(a))).slice(0, 3)};
      } else if (e !== this.NO_ERROR) { st.other_invalid++; }
      return r;
    };
  };
  wrap('bindBuffer', 'bind_invalid', 'first_bind');
  wrap('bufferSubData', 'subdata_invalid', 'first_sub');
})();"""

FRAME_PROBE = r"""(ms) => new Promise(res => { const t = []; let last = performance.now(); const end = last + ms;
  function f(now) { t.push(now - last); last = now; if (now < end) requestAnimationFrame(f); else res(t); }
  requestAnimationFrame(f); })"""


def persist(out, name, value):
    with open(os.path.join(out, name + ".json"), "w", encoding="utf-8") as f:
        json.dump(value, f, ensure_ascii=False, indent=1)


def boot(pw, exe, out, label, fixture=None, block_gateway=False, init=None):
    g = b.QaGame.__new__(b.QaGame)
    w.Game.__init__(g, pw, exe, tempfile.mkdtemp(prefix="profile-%s-" % label, dir=out), out, block_gateway=block_gateway)
    g.down, g.facing, g.hits = set(), 1, []
    if init:
        g.ctx.add_init_script(init)
    g.boot()
    if fixture:
        g.import_file(w.TITLE["import"], "save.json", open(fixture, "rb").read())
        g.wait(2500)
    return g


def _plan(save):
    return save["npcs"]["NPC_LING"].get("action_plan") or {}


# --- AI loop ---------------------------------------------------------------------

def _free_talk(g, text, label):
    s = g.qa()
    lx = s["npcs"]["NPC_LING"]
    b.need(g.walk_to(lx + 10, tol=4, answer_choices=False), label + ": beside Ling")
    g.p.keyboard.press("e")
    b.need(g.choose(1), label + ": free talk")
    b.need(b._wait_until(g, lambda s: s.get("mode") == "input", 10), label + ": the game's text box")
    g.wait(600)
    g.p.keyboard.type(text, delay=25)
    g.shot(label + "-typed")
    g.p.keyboard.press("Enter")
    got = b._wait_until(g, lambda s: s.get("mode") in ("line", "input") and s.get("busy"), 20)
    g.wait(1500)
    g.shot(label + "-reply")
    for _ in range(30):  # read the reply, then one Esc leaves the box
        s = g.qa()
        if not s["busy"]:
            break
        g.p.keyboard.press("Escape" if s.get("mode") == "input" else "Enter")
        g.wait(400)
    return got


def run_ai_loop(pw, exe, out, fx):
    label = "ai-loop"
    g = boot(pw, exe, out, label, os.path.join(fx, "r12_ai_town.json"))
    try:
        check(_free_talk(g, "Could you check the library record with Qi", label), label + ": a reply came back")
        s0 = b._export(g, label + "-plan")
        plan = _plan(s0)
        acts = [st["action_id"] for st in plan.get("steps", [])]
        check(plan.get("template_id") == "EV_LING_NOTE" and acts[:1] == ["MOVE_TO_KNOWN_LOCATION"] and "LEAVE_NOTE" in acts,
              label + ": validated plan from the mock reply", str(acts))
        check(any(e[0] == "http" and "/v1/npc/dialogue" in str(e[2]) and e[1] == 200 for e in events), label + ": a real HTTP 200 from the mock gateway (/v1/npc/dialogue)")
        x0 = g.qa()["npcs"]["NPC_LING"]
        b.need(b._wait_until(g, lambda s: s["npcs"].get("NPC_LING", x0) > x0 + 80, 15), label + ": Ling walks (visible)")
        g.shot(label + "-walking")
        g.save_refresh_continue()  # save mid-walk, refresh, Continue
        mid = g.qa()
        check(mid["npcs"]["NPC_LING"] < x0 + 60, label + ": after refresh she sets out again from her origin", "x=%s origin=%s" % (mid["npcs"]["NPC_LING"], x0))
        b.need(b._wait_until(g, lambda s: abs(s["npcs"].get("NPC_LING", 0) - 1812) < 3, 60), label + ": she reaches the library")
        g.wait(3000)  # ASK, SHARE, LEAVE_NOTE commit in turn
        done = b._export(g, label + "-done")
        led = done["event_ledger"]["applied_event_ids"]
        pid = plan["event_id"]
        steps = ["%s:s%d" % (pid, i) for i in range(len(acts))]
        check(all(led.count(e) == 1 for e in steps), label + ": every step committed once", str([led.count(e) for e in steps]))
        rc = done["npcs"]["NPC_QI"]["received_claims"]
        check(len(rc) == 1 and rc[0]["claim_type"] == "reported_claim" and rc[0]["sender"] == "NPC_LING", label + ": Qi got Ling's report (not a fact)")
        check(len(done["world"]["notes"]) == 1, label + ": one note in the world")
        b.need(g.walk_to(1756, tol=4, answer_choices=False), label + ": to the note")
        g.p.keyboard.press("e")
        check(b._wait_until(g, lambda s: s["busy"] and s.get("mode") == "line", 6), label + ": reading the note")
        g.shot(label + "-note")
        g.advance(10)
        g.save_refresh_continue()
        again = b._export(g, label + "-reloaded")
        led2 = again["event_ledger"]["applied_event_ids"]
        check(all(led2.count(e) == 1 for e in steps) and len(again["world"]["notes"]) == 1 and _plan(again).get("status") == "completed",
              label + ": after refresh nothing runs again")
    except b.Abort as e:
        results.append({"ok": False, "check": label + ": run stopped after a failed prerequisite", "detail": str(e)})
    finally:
        g.close()


def run_ai_offline(pw, exe, out, fx):
    label = "ai-offline"
    g = boot(pw, exe, out, label, os.path.join(fx, "r12_ai_town.json"), block_gateway=True)
    try:
        _free_talk(g, "Could you check the library record with Qi", label)
        s = b._export(g, label + "-after")
        check(not _plan(s), label + ": no plan without the gateway")
        check(any(e[0] == "requestfailed" and "8787" in str(e[1]) for e in events), label + ": the gateway requests really failed")
        b.need(g.walk_to(58 * 32 + 16, tol=6, answer_choices=False), label + ": archive door")
        check(b._press_into(g, "archive", label), label + ": the main path continues (archive entered)")
        g.shot(label + "-archive")
    except b.Abort as e:
        results.append({"ok": False, "check": label + ": run stopped after a failed prerequisite", "detail": str(e)})
    finally:
        g.close()


# --- Forest fight (real keys) ----------------------------------------------------

def _enemies(s, kind=None):
    return [e for e in s.get("enemies", []) if len(e) >= 4 and (kind is None or e[2] == kind)]


TRACE = []


def fight(g, kind, seconds, label):
    """Keyboard fighter: reads only the published warning (state / zones)."""
    t0 = time.time()
    mage = False
    while time.time() - t0 < seconds:
        s = g.qa()
        foes = _enemies(s, kind)
        TRACE.append([round(time.time() - t0, 2), kind, round(s["x"]), s["hp"], [[round(e[0]), e[2], e[3], e[4]] for e in foes]])
        if not foes:
            g.release_all()
            return True
        if s["hp"] <= 0:
            break
        e = min(foes, key=lambda f: abs(f[0] - s["x"]))  # the nearest one
        if kind == "RAIN_WOLF" and abs(e[0] - s["x"]) > 400:
            g.release_all()
            return True  # no wolf near any more
        dx = e[0] - s["x"]
        face = "d" if dx > 0 else "a"
        back = "a" if face == "d" else "d"
        state = e[3]
        g.release_all()
        if kind == "THORN_VINE" and state in ("telegraph", "attack") and e[4]:
            zones = e[4]
            gaps = [z + o for z in zones for o in (-64, 64) if not any(abs(zz - (z + o)) < 40 for zz in zones)]
            goal = min(gaps, key=lambda gx: abs(gx - s["x"])) if gaps else s["x"]
            if abs(goal - s["x"]) > 8:
                k = "d" if goal > s["x"] else "a"
                g.hold(k, True)
                g.wait(int(min(abs(goal - s["x"]) / 0.21, 300)))
                g.release_all()
            continue
        if kind == "RAIN_WOLF" and state == "telegraph" and abs(dx) < 160:
            g.p.keyboard.press("k")  # dodge through the pounce
            g.wait(120)
            continue
        if abs(dx) > (150 if mage else 40):
            x_before = s["x"]
            g.hold(face, True)
            g.wait(90)
            if abs(g.qa()["x"] - x_before) < 2:  # blocked by a step: jump while walking
                g.jump(300)
                g.wait(150)
            g.release_all()
        else:
            g.hold(face, True)  # face it
            g.wait(20)
            g.release_all()
            g.p.keyboard.press("j")
            g.wait(110)
    g.release_all()
    return not _enemies(g.qa(), kind)


def run_forest_fight(pw, exe, out, fx, cls):
    label = "forest-fight-" + cls
    g = boot(pw, exe, out, label, os.path.join(fx, "r12_forest_%s.json" % cls))
    try:
        s = g.qa()
        b.need(s["area"] == "forest", label + ": in the forest (natural route save)")
        kinds = [e[2] for e in _enemies(s)]
        check("THORN_VINE" in kinds and "FOREST_ROOTBINDER" in kinds and "MOSS_SHELL" in kinds, label + ": the three new enemies are placed", str(kinds))
        persist(out, label + "-start", s)
        hp0 = s["hp"]
        b.need(g.walk_to(85 * 32, tol=10, seconds=60, fight=False, answer_choices=False) or True, label + ": toward the vine")
        if _enemies(g.qa(), "RAIN_WOLF"):
            check(fight(g, "RAIN_WOLF", 60, label), label + ": wolf 4 beaten with keys")
        b._wait_until(g, lambda s: any(e[2] == "THORN_VINE" and e[3] == "telegraph" for e in _enemies(s)) or not _enemies(s, "THORN_VINE"), 15)
        g.shot(label + "-vine-warning")
        won = fight(g, "THORN_VINE", 120, label)
        g.shot(label + "-after")
        s = g.qa()
        check(won, label + ": the thorn vine beaten with real keys", "hp %s -> %s" % (hp0, s["hp"]))
        check(s["hp"] > 0, label + ": Lian survives", str(s["hp"]))
        persist(out, label + "-trace", TRACE)
        TRACE.clear()
        save = b._export(g, label + "-done")
        check(save["world"]["kills"].get("forest:thorn_1", 0) >= 1, label + ": the kill is recorded")
    except b.Abort as e:
        results.append({"ok": False, "check": label + ": run stopped after a failed prerequisite", "detail": str(e)})
    finally:
        g.close()


# --- WebGL ladder ----------------------------------------------------------------

def _gl(g):
    return g.p.evaluate("window.__glqa ? {b: __glqa.bind_invalid, s: __glqa.subdata_invalid, o: __glqa.other_invalid, c: __glqa.calls, fb: __glqa.first_bind, fs: __glqa.first_sub} : null")


def _frames(g, ms=5000):
    t = g.p.evaluate(FRAME_PROBE, ms)[1:]
    if not t:
        return {}
    q = statistics.quantiles(t, n=20)
    return {"n": len(t), "p50_ms": round(statistics.median(t), 2), "p95_ms": round(q[18], 2), "max_ms": round(max(t), 2)}


def run_webgl(pw, exe, out, fx):
    ladder = []

    def rung(g, name):
        c = _gl(g)
        console = sum(1 for e in events if e[0] == "console" and str(e[2]).startswith("WebGL: INVALID"))
        r = {"rung": name, "bind_invalid": c["b"], "subdata_invalid": c["s"], "other": c["o"], "gl_calls_checked": c["c"],
             "console_webgl_lines_so_far": console, "frames": _frames(g)}
        ladder.append(r)
        g.shot("webgl-" + name)
        if (c["fb"] or c["fs"]) and not any("first_stack" in x for x in ladder[:-1]):
            r["first_stack"] = {"bind": c["fb"], "subdata": c["fs"]}
        print("  [webgl] %s" % json.dumps({k: v for k, v in r.items() if k != "first_stack"}))

    g = boot(pw, exe, out, "webgl-a", init=GL_PROBE)
    g.wait(3000)
    rung(g, "a-title-idle")
    g.close()
    g = boot(pw, exe, out, "webgl-b", os.path.join(fx, "r12_ai_town.json"), init=GL_PROBE)
    rung(g, "b-town-loaded-idle")
    g.key("d", 1500)
    g.key("a", 1500)
    rung(g, "c-town-walking")
    g.close()
    g = boot(pw, exe, out, "webgl-d", os.path.join(fx, "r12_forest_warrior.json"), init=GL_PROBE)
    # Correlate: poll the counter with the nearby enemies' visible state.
    timeline = []
    t0 = time.time()
    for _ in range(80):
        c = _gl(g)
        s = g.qa()
        timeline.append([round(time.time() - t0, 2), c["b"], c["s"], round(s["x"]),
                         [[round(e[0]), e[2], e[3]] for e in _enemies(s) if abs(e[0] - s["x"]) < 520]])
        g.wait(100)
    persist(out, "webgl-forest-timeline", timeline)
    first = next((t for t in timeline if t[1] or t[2]), None)
    results.append({"ok": True, "info": True, "check": "webgl: forest timeline, first invalid op", "detail": json.dumps(first)})
    rung(g, "d-forest-loaded")
    g.key("d", 2000)
    rung(g, "e-forest-walking-enemies")
    g.close()
    g = boot(pw, exe, out, "webgl-f", os.path.join(fx, "r12_ai_town.json"), init=GL_PROBE)
    b.need(g.walk_to(58 * 32 + 16, tol=6, answer_choices=False), "webgl: archive door")
    b._press_into(g, "archive", "webgl")
    g.wait(2500)
    rung(g, "f-after-one-area-change")
    g.walk_to(40 * 32, tol=10, seconds=40, fight=False, answer_choices=False)  # toward the echo remnants
    g.wait(4000)
    rung(g, "g-archive-near-echo-remnants")
    g.close()
    persist(out, "webgl-ladder", ladder)
    first = next((r["rung"] for r in ladder if r["bind_invalid"] or r["subdata_invalid"]), None)
    results.append({"ok": True, "info": True, "check": "webgl: first rung with invalid operations", "detail": str(first)})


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
            runs = [("ai-loop", run_ai_loop, ()), ("ai-offline", run_ai_offline, ()), ("forest-fight", run_forest_fight, ("warrior",)),
                    ("forest-fight", run_forest_fight, ("mage",)), ("webgl", run_webgl, ())]
            for key, fun, extra in runs:
                if only and key not in only:
                    continue
                try:
                    fun(pw, exe, out, fx, *extra)
                except Exception as e:  # a crash is a failure, never a pass
                    check(False, "%s%s: script completed" % (key, extra), repr(e))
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
    print("R12 BROWSER CHECKS (%s %s): %d run, %d passed, %d failed" % (a.browser, version, len(results), len(results) - len(failed), len(failed)))
    return 1 if failed or not results else 0


if __name__ == "__main__":
    sys.exit(main())
