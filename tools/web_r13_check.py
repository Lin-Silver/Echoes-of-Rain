"""Round 13 browser checks on a local Web export (Playwright, isolated
profiles under the output folder, real keyboard input, the read-only
?qa_observe=1 snapshot):

* save-failure  a reversible fault in the browser's IndexedDB layer
                (IDBObjectStore.put throws for Godot's FILE_DATA store while
                window.__qa_idb_fail is true). Godot's own user:// write still
                succeeds (MEMFS); only the persistence sync fails. Records what
                the player sees, which version a refresh loads, whether a retry
                recovers, and whether the chest reward repeats.
* fights        moss shell front vs back with real keys; the rootbinder's
                warning, dodge/jump, counter and one-time reward.
* webgl         forest isolation (see run_webgl).

Usage: python -I tools/web_r13_check.py --build build/<web> --out build/<new> --browser chrome|edge
          --fixtures build/r12-evidence/fixtures [--only save-failure,fights,webgl]
Scripted automation, not a human playtest.
"""
import argparse, json, os, statistics, subprocess, sys, tempfile, time
from playwright.sync_api import sync_playwright

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import web_browser_check as w  # noqa: E402
import web_boss_check as b  # noqa: E402

check, results, events = w.check, w.results, w.events

IDB_FAULT = r"""(() => {
  window.__qa_idb_fail = false; window.__qa_idb_failed_puts = 0; window.__qa_idb_puts = 0;
  const put = IDBObjectStore.prototype.put;
  IDBObjectStore.prototype.put = function (value, key) {
    if (this.name === 'FILE_DATA') {
      window.__qa_idb_puts++;
      if (window.__qa_idb_fail) {
        window.__qa_idb_failed_puts++;
        throw new DOMException('QA-injected IndexedDB put failure', 'QuotaExceededError');
      }
    }
    return put.apply(this, arguments);
  };
})();"""


def persist(out, name, value):
    with open(os.path.join(out, name + ".json"), "w", encoding="utf-8") as f:
        json.dump(value, f, ensure_ascii=False, indent=1)


def boot(pw, exe, out, label, fixture=None, init=None, profile=None):
    g = b.QaGame.__new__(b.QaGame)
    w.Game.__init__(g, pw, exe, profile or tempfile.mkdtemp(prefix="profile-%s-" % label, dir=out), out)
    g.down, g.facing, g.hits = set(), 1, []
    if init:
        g.ctx.add_init_script(init)
    g.boot()
    if fixture:
        g.import_file(w.TITLE["import"], "save.json", open(fixture, "rb").read())
        g.wait(2500)
    return g


def _pause_save(g, shot):
    g.key("Escape")
    g.click(w.PAUSE["save"])
    g.wait(700)
    g.shot(shot)
    g.click(w.PAUSE["resume"])
    g.wait(300)


def _refresh_continue(g):
    g.p.reload()
    g.p.locator("#start").click(timeout=15000)
    g.p.locator("#status").wait_for(state="hidden", timeout=60000)
    g.wait(1200)
    g.click(w.TITLE["continue"])
    g.wait(2500)


def _stored_slot(g):
    """What IndexedDB really holds for the main slot (read-only)."""
    return g.p.evaluate("""() => new Promise(res => { const r = indexedDB.open('/userfs');
      r.onsuccess = e => { const db = e.target.result; const tx = db.transaction(['FILE_DATA'], 'readonly');
        const st = tx.objectStore('FILE_DATA'); const out = {}; const c = st.openCursor();
        c.onsuccess = ev => { const cur = ev.target.result; if (!cur) { db.close(); res(out); return; }
          const k = String(cur.key); if (k.endsWith('/saves/slot_1.json') || k.endsWith('/saves/slot_1.bak.json')) {
            const t = new TextDecoder().decode(cur.value.contents); out[k.split('/').pop()] = t; }
          cur.continue(); }; };
      r.onerror = () => res({error: 'open failed'}); })""")


def _chest_state(text):
    if not text:
        return None
    s = json.loads(text)
    return {"chest": "CHEST:forest:chest_far_bank" in s["event_ledger"]["applied_event_ids"],
            "coins": s["player"]["currency"], "record": s["player"]["inventory"].get("REC_W_P01", 0)}


def run_save_failure(pw, exe, out, fx, label="save-failure"):
    g = boot(pw, exe, out, label, os.path.join(fx, "r12_forest_warrior.json"), init=IDB_FAULT)
    try:
        _pause_save(g, label + "-01-baseline-saved")
        g.wait(1500)
        base = _chest_state(_stored_slot(g).get("slot_1.json"))
        b.need(base is not None and not base["chest"], label + ": a recoverable stored save before the fault (chest unopened)", str(base))
        g.p.evaluate("window.__qa_idb_fail = true")
        b.need(g.walk_to(76 * 32 + 16, tol=6, fight=False, answer_choices=False), label + ": to the far-bank chest")
        g.p.keyboard.press("e")
        g.wait(1500)
        g.advance(10)
        mem = b._export(g, label + "-02-in-memory-after-chest")  # what the running game holds
        check(mem["event_ledger"]["applied_event_ids"].count("CHEST:forest:chest_far_bank") == 1, label + ": chest opened in the running game")
        _pause_save(g, label + "-03-save-with-fault")
        g.wait(6000)
        g.shot(label + "-04-six-seconds-later")
        s = g.qa()
        stored = _chest_state(_stored_slot(g).get("slot_1.json"))
        seen = {"persist": s.get("persist"), "failed_puts": g.p.evaluate("window.__qa_idb_failed_puts"),
                "console": [e[2] for e in events if e[0] == "console" and "IDB" in str(e[2])][-3:], "stored": stored}
        persist(out, label + "-what-the-player-sees", seen)
        check(seen["failed_puts"] > 0, label + ": the fault hit the IndexedDB layer (failed puts %s)" % seen["failed_puts"])
        check(stored is not None and not stored["chest"], label + ": IndexedDB still holds the old version", str(stored))
        check(s.get("persist") == "failed", label + ": the player is told the browser did not store the save", str(s.get("persist")))
        # Recovery: the fault is lifted without reloading; the game must store it again.
        g.p.evaluate("window.__qa_idb_fail = false")
        g.wait(8000)
        g.shot(label + "-05-after-fault-lifted")
        s = g.qa()
        stored = _chest_state(_stored_slot(g).get("slot_1.json"))
        check(s.get("persist") == "ok" and stored is not None and stored["chest"],
              label + ": after the fault is lifted the save is stored (retry)", "persist=%s stored=%s" % (s.get("persist"), stored))
        _refresh_continue(g)
        after = b._export(g, label + "-06-after-refresh")
        led = after["event_ledger"]["applied_event_ids"]
        check(led.count("CHEST:forest:chest_far_bank") == 1, label + ": refresh loads the stored version: chest once")
        check(after["player"]["currency"] == mem["player"]["currency"] and after["player"]["inventory"].get("REC_W_P01", 0) == 1,
              label + ": coins and record once (no repeat, no loss)", "coins %s vs %s" % (after["player"]["currency"], mem["player"]["currency"]))
        b.need(g.walk_to(76 * 32 + 16, tol=6, fight=False, answer_choices=False), label + ": back at the chest")
        g.p.keyboard.press("e")
        g.wait(1200)
        g.advance(10)
        again = b._export(g, label + "-07-chest-again")
        check(again["player"]["currency"] == after["player"]["currency"], label + ": the opened chest gives nothing twice")
    except b.Abort as e:
        results.append({"ok": False, "check": label + ": run stopped after a failed prerequisite", "detail": str(e)})
    finally:
        g.close()


def run_refresh_during_fault(pw, exe, out, fx, label="save-failure-refresh"):
    """The player refreshes while the browser still cannot store: what loads."""
    g = boot(pw, exe, out, label, os.path.join(fx, "r12_forest_warrior.json"), init=IDB_FAULT)
    try:
        _pause_save(g, label + "-01-baseline")
        g.wait(1500)
        g.p.evaluate("window.__qa_idb_fail = true")
        b.need(g.walk_to(76 * 32 + 16, tol=6, fight=False, answer_choices=False), label + ": to the chest")
        g.p.keyboard.press("e")
        g.wait(1500)
        g.advance(10)
        _pause_save(g, label + "-02-save-with-fault")
        g.wait(6000)
        told = g.qa().get("persist")
        _refresh_continue(g)
        loaded = b._export(g, label + "-03-after-refresh")
        st = _chest_state(json.dumps(loaded))
        persist(out, label + "-result", {"told_before_refresh": told, "loaded": st})
        check(not st["chest"], label + ": refresh during the fault loads the last stored version (chest unopened)", str(st))
        check(told == "failed", label + ": the player was told before refreshing", str(told))
        b.need(g.walk_to(76 * 32 + 16, tol=6, fight=False, answer_choices=False), label + ": to the chest again")
        g.p.keyboard.press("e")
        g.wait(1500)
        g.advance(10)
        _pause_save(g, label + "-04-saved-ok")
        g.wait(3000)
        _refresh_continue(g)
        fin = b._export(g, label + "-05-final")
        check(fin["event_ledger"]["applied_event_ids"].count("CHEST:forest:chest_far_bank") == 1 and fin["player"]["inventory"].get("REC_W_P01", 0) == 1,
              label + ": in the stored timeline the reward is given once")
    except b.Abort as e:
        results.append({"ok": False, "check": label + ": run stopped after a failed prerequisite", "detail": str(e)})
    finally:
        g.close()


# --- Fights with real keys -------------------------------------------------------

import web_r12_check as r12  # noqa: E402


def _foe(s, kind):
    f = [e for e in s.get("enemies", []) if len(e) >= 6 and e[2] == kind]
    return min(f, key=lambda e: abs(e[0] - s["x"])) if f else None


def _hit_once(g, kind, cls):
    """One attack press; the HP the enemy lost to it (read-only snapshot)."""
    before = _foe(g.qa(), kind)
    g.p.keyboard.press("j")
    g.wait(600 if cls == "mage" else 190)
    after = _foe(g.qa(), kind)
    if before is None or after is None:
        return None
    return before[5] - after[5]


def run_shell_sides(pw, exe, out, fx, cls):
    label = "shell-%s" % cls
    g = boot(pw, exe, out, label, os.path.join(fx, "r12_forest_%s.json" % cls))
    rec = {"front": [], "back": []}
    try:
        b.need(_foe(g.qa(), "MOSS_SHELL") is not None, label + ": the moss shell is in the forest")
        reach = 150 if cls == "mage" else 38
        t0 = time.time()
        while time.time() - t0 < 180 and (len(rec["front"]) < 2 or len(rec["back"]) < 2):
            s = g.qa()
            e = _foe(s, "MOSS_SHELL")
            if e is None:
                break
            dx = e[0] - s["x"]
            face = "d" if dx > 0 else "a"
            front = (1 if -dx > 0 else -1) == e[4]  # its armoured side points at Lian
            g.release_all()
            if e[3] == "attack" and abs(dx) < 110:
                g.p.keyboard.press("k")  # dodge through the roll
                g.wait(250)
                continue
            if cls == "warrior" and e[3] == "telegraph" and front and abs(dx) > reach and len(rec["front"]) < 2:
                # Its warning: run straight in (key held) and swing at the armoured front.
                g.hold(face, True)
                for _ in range(40):
                    s = g.qa()
                    e = _foe(s, "MOSS_SHELL")
                    if e is None or e[3] != "telegraph" or abs(e[0] - s["x"]) <= reach:
                        break
                g.release_all()
                if e is None or e[3] != "telegraph":
                    continue
                dx = e[0] - s["x"]
            elif abs(dx) > reach + 10:
                g.hold(face, True)
                g.wait(60)
                g.release_all()
                continue
            g.hold(face, True)  # turn to it
            g.wait(16)
            g.release_all()
            side = "front" if front else "back"
            # Only unambiguous moments: its front while it walks at her, its back
            # while it recovers from a roll; a sample whose side changed before
            # the hit registered is discarded.
            clear = (front and e[3] in ("idle", "chase", "telegraph")) or (not front and e[3] == "recover")
            if not front and not rec["front"]:
                clear = False  # take the front sample first: back hits could kill it before that
            if len(rec[side]) < 2 and clear and abs(dx) >= 12:
                d = _hit_once(g, "MOSS_SHELL", cls)
                e2 = _foe(g.qa(), "MOSS_SHELL")
                s2 = g.qa()
                same = e2 is not None and ((1 if s2["x"] - e2[0] > 0 else -1) == e2[4]) == front
                if d is not None and d > 0 and same:
                    rec[side].append(d)
                    g.shot("%s-%s-hit" % (label, side))
            else:
                g.wait(120)  # wait for it to roll past and show its back
        persist(out, label + "-damage", rec)
        f = statistics.mean(rec["front"]) if rec["front"] else 0
        bk = statistics.mean(rec["back"]) if rec["back"] else 0
        check(bool(rec["front"]) and bool(rec["back"]), label + ": hits landed on both sides with real keys", json.dumps(rec))
        check(bk >= 3 * max(f, 1), label + ": the back takes far more than the armoured front (front %.1f, back %.1f)" % (f, bk))
        won = r12.fight(g, "MOSS_SHELL", 90, label)
        check(won or _foe(g.qa(), "MOSS_SHELL") is None, label + ": the shell beaten")
    except b.Abort as e:
        results.append({"ok": False, "check": label + ": run stopped after a failed prerequisite", "detail": str(e)})
    finally:
        g.close()


def run_rootbinder(pw, exe, out, fx, cls):
    label = "rootbinder-%s" % cls
    g = boot(pw, exe, out, label, os.path.join(fx, "r12_forest_%s.json" % cls))
    log = []
    try:
        for kind in ("RAIN_WOLF", "THORN_VINE"):  # the way to the clearing
            if _foe(g.qa(), kind) is not None:
                r12.fight(g, kind, 120, label)
        g.walk_to(119 * 32, tol=10, seconds=90, fight=False, answer_choices=False)
        s = g.qa()
        e = _foe(s, "FOREST_ROOTBINDER")
        b.need(e is not None and e[3] == "idle", label + ": the elite waits in its clearing", str(e))
        g.shot(label + "-01-clearing")
        hp0 = s["hp"]
        t_tel, seen_modes, evaded, hit_in_window = None, set(), 0, 0
        last_state, hp_at_tel = "", hp0
        t0 = time.time()
        mage = cls == "mage"
        while time.time() - t0 < 240:
            s = g.qa()
            e = _foe(s, "FOREST_ROOTBINDER")
            if e is None:
                break
            dx = e[0] - s["x"]
            face = "d" if dx > 0 else "a"
            back = "a" if face == "d" else "d"
            st = e[3]
            if st != last_state:
                if st == "telegraph":
                    t_tel, hp_at_tel = time.time(), s["hp"]
                    if e[4] and e[4] not in seen_modes:
                        g.shot(label + "-02-warning-" + e[4])
                    seen_modes.add(e[4])
                    log.append(["warn", e[4], round(dx)])
                if last_state == "attack" and st == "recover":
                    ok = s["hp"] >= hp_at_tel
                    evaded += 1 if ok else 0
                    log.append(["after-attack", "evaded" if ok else "hit", s["hp"]])
                last_state = st
            g.release_all()
            if st == "telegraph" and t_tel is not None:
                el = time.time() - t_tel
                if e[4] == "sweep":
                    if mage:
                        g.hold(back, True)
                        g.wait(120)
                        g.release_all()
                    elif el >= 0.78:
                        g.jump(320)
                elif e[4] == "grasp" and el >= 0.72:
                    g.hold(face, True)
                    g.wait(16)
                    g.release_all()
                    g.p.keyboard.press("k")
                    g.wait(250)
                continue
            if st in ("recover", "stagger"):
                if not mage and abs(dx) < 30:
                    g.hold(back, True)  # inside its body the sword misses: step out to striking distance
                    g.wait(110)
                    g.release_all()
                elif abs(dx) > (180 if mage else 60):
                    g.hold(face, True)
                    g.wait(60)
                    g.release_all()
                else:
                    before = e[5]
                    g.hold(face, True)
                    g.wait(16)
                    g.release_all()
                    g.p.keyboard.press("j")
                    g.wait(140)
                    a2 = _foe(g.qa(), "FOREST_ROOTBINDER")
                    if a2 is None or a2[5] < before:
                        hit_in_window += 1
                continue
            want = 200 if mage else 48
            if not mage and abs(dx) < 30:
                g.hold(back, True)
                g.wait(110)
                g.release_all()
            elif abs(dx) > want + 12:
                g.hold(face, True)
                g.wait(70)
                g.release_all()
            elif mage:
                g.hold(face, True)
                g.wait(16)
                g.release_all()
                g.p.keyboard.press("j")
                g.wait(120)
            else:
                g.wait(40)
        g.release_all()
        s = g.qa()
        persist(out, label + "-log", log)
        g.shot(label + "-03-after")
        check(_foe(s, "FOREST_ROOTBINDER") is None, label + ": the elite beaten with real keys", "hp %s -> %s" % (hp0, s["hp"]))
        check(len([m for m in seen_modes if m]) >= 1, label + ": its warnings were seen", str(sorted(m for m in seen_modes if m)))
        check(evaded >= 1, label + ": at least one warned attack evaded (%d)" % evaded)
        check(hit_in_window >= 1, label + ": hits landed in its counter window (%d)" % hit_in_window)
        check(s["hp"] > 0, label + ": Lian survives", str(s["hp"]))
        done = b._export(g, label + "-04-defeated")
        led = done["event_ledger"]["applied_event_ids"]
        check(done["world"]["flags"].get("F_ROOTBINDER_CLEARED") is True and led.count("LOOT:forest:rootbinder:1") == 1,
              label + ": cleared flag and one reward roll")
        g.save_refresh_continue()
        s = g.qa()
        again = b._export(g, label + "-05-reloaded")
        check(_foe(s, "FOREST_ROOTBINDER") is None and again["event_ledger"]["applied_event_ids"].count("LOOT:forest:rootbinder:1") == 1,
              label + ": after save + refresh it is gone and the reward was not repeated")
    except b.Abort as e:
        results.append({"ok": False, "check": label + ": run stopped after a failed prerequisite", "detail": str(e)})
    finally:
        g.close()


# --- Forest WebGL isolation ------------------------------------------------------

VARIANTS = ["", "phantom", "wolves", "new_enemies", "enemies", "decor", "background", "rain", "phantom,enemies,decor,background,rain"]


def _console_webgl():
    return sum(1 for e in events if e[0] == "console" and str(e[2]).startswith("WebGL: INVALID"))


def run_webgl_wolf_states(pw, exe, out, fx):
    """Wolf on screen but idle (out of its 240 px reach) vs the same wolf
    chasing and attacking: enter the forest from town (real keys)."""
    g = boot(pw, exe, out, "webgl-wolf-states", os.path.join(fx, "r12_ai_town.json"), init=r12.GL_PROBE)
    rows = []
    try:
        b.need(g.walk_to(2 * 32 + 16, tol=6, fight=False, answer_choices=False), "wolf-states: forest road")
        b.need(b._press_into(g, "forest", "wolf-states"), "wolf-states: into the forest")
        g.wait(1500)

        def mark(stage):
            s = g.qa()
            c = r12._gl(g)
            wolves = [[round(e[0]), e[3]] for e in s.get("enemies", []) if len(e) >= 4 and e[2] == "RAIN_WOLF" and abs(e[0] - s["x"]) < 520]
            rows.append({"stage": stage, "x": round(s["x"]), "bind": c["b"], "subdata": c["s"], "wolves_on_screen": wolves})
            print("  [webgl-wolf] " + json.dumps(rows[-1]))

        def go(x):
            for _ in range(30):  # walk in steps; any arrival scene (Li at the sign) is read through
                g.advance(20)
                s0 = g.qa()
                if s0 and s0.get("mode") == "choice":
                    g.choose(0)  # F00: respect the patrol paths
                    continue
                if g.walk_to(x, tol=12, seconds=8, fight=False, answer_choices=False):
                    return True
            return False

        mark("entered")
        wolf_x = min((e[0] for e in g.qa().get("enemies", []) if len(e) >= 4 and e[2] == "RAIN_WOLF"), default=752)
        go(wolf_x - 330)
        g.advance(20)
        mark("arrived, wolf 1 on screen out of reach")
        g.wait(6000)
        mark("6 s idle, wolf patrolling out of reach")
        g.shot("webgl-wolf-idle")
        go(wolf_x - 170)
        g.wait(3000)
        mark("3 s after stepping into its reach (chase / attack)")
        g.shot("webgl-wolf-engaged")
        persist(out, "webgl-wolf-states", rows)
        results.append({"ok": True, "info": True, "check": "webgl wolf states", "detail": json.dumps([[r["stage"], r["bind"]] for r in rows])})
    except b.Abort as e:
        results.append({"ok": False, "check": "wolf-states: run stopped after a failed prerequisite", "detail": str(e)})
    finally:
        g.close()


def run_webgl(pw, exe, out, fx):
    """Same save, same position, same timing per variant; the probe counts are
    uncapped, the no-probe control reads only the (capped) console."""
    rows = []
    for probe in (False, True):
        for iso in (VARIANTS if probe else ["", "phantom,enemies,decor,background,rain"]):
            name = ("probe" if probe else "no-probe") + ":" + (iso or "baseline")
            b.QA_URL = w.URL + "?qa_observe=1" + ("&qa_isolate=" + iso if iso else "")
            c0 = _console_webgl()
            g = boot(pw, exe, out, "webgl-" + name.replace(":", "-").replace(",", "+"), os.path.join(fx, "r12_forest_warrior.json"),
                     init=r12.GL_PROBE if probe else None)
            stages = {}

            def mark(stage):
                c = r12._gl(g) if probe else None
                stages[stage] = {"bind": c["b"] if c else None, "subdata": c["s"] if c else None, "console": _console_webgl() - c0}

            mark("loaded")
            g.wait(6000)
            mark("idle_6s")
            g.key("d", 2500)
            mark("walk_2_5s")
            fr = r12._frames(g, 4000)
            row = {"variant": name, "stages": stages, "page_raf": fr, "engine_fps": g.qa().get("fps")}
            if probe:
                c = r12._gl(g)
                row["first_stack"] = (c["fb"] or {}).get("stack", "")[:400] if c and c["fb"] else ""
            rows.append(row)
            g.shot("webgl-" + name.replace(":", "-").replace(",", "+"))
            print("  [webgl] " + json.dumps({k: v for k, v in row.items() if k != "first_stack"}))
            g.close()
    b.QA_URL = w.URL + "?qa_observe=1"
    persist(out, "webgl-isolation", rows)
    results.append({"ok": True, "info": True, "check": "webgl isolation rows", "detail": str(len(rows))})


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
            runs = [("save-failure", run_save_failure, ()), ("save-failure", run_refresh_during_fault, ()),
                    ("fights", run_shell_sides, ("warrior",)), ("fights", run_shell_sides, ("mage",)),
                    ("fights", run_rootbinder, ("warrior",)), ("fights", run_rootbinder, ("mage",)),
                    ("webgl", run_webgl, ()), ("webgl-wolf", run_webgl_wolf_states, ())]
            for key, fun, extra in runs:
                if only and key not in only:
                    continue
                try:
                    fun(pw, exe, out, fx, *extra)
                except Exception as e:  # a crash is a failure, never a pass
                    check(False, "%s%s: script completed" % (fun.__name__, extra), repr(e))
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
    print("R13 BROWSER CHECKS (%s %s): %d run, %d passed, %d failed" % (a.browser, version, len(results), len(results) - len(failed), len(failed)))
    return 1 if failed or not results else 0


if __name__ == "__main__":
    sys.exit(main())
