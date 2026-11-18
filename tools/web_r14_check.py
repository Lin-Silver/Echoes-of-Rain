"""Round 14 browser checks: is "saved" true? (Playwright, isolated profiles,
real keys, the read-only ?qa_observe=1 snapshot - which now also updates
while the game is paused.) A reversible fault makes the browser's IndexedDB
refuse Godot's FILE_DATA writes (IDBObjectStore.put throws while
window.__qa_idb_fail is true); Godot's own in-memory write still succeeds.

Scenarios (each records: what the player sees, what IndexedDB holds, what a
refresh loads, and that the world stays frozen while waiting):
  menu-ok        save in the pause menu, stay there until "Game saved."
  menu-fail      save fails; the player is told in the menu and can export
  menu-recover   the fault is lifted while still in the menu: recovers alone
  title          Title Screen under the fault: told; a second press leaves
                 without it; nothing abandoned is written later
  import-ab      import A (stored), then B under the fault: B for this session,
                 refresh -> A; lifting the fault stores B -> refresh -> B
  resolution     the final resolution (decisive) under the fault: the failure
                 prompt, "title without saving" -> refresh/continue has no
                 resolution; without the fault: stored once
  fresh-abandon  (R15) fresh profile, import under the fault, title twice:
                 nothing to Continue, nothing stored later or after refresh
  refresh-import-b (R15) A stored, refresh without Continue, import B under
                 the fault, abandon: A stays (same session, lifted, refresh)
  session-only   (R15) IndexedDB unavailable: saves/import/title say so
  boss-fault     (R15) the real Boss victory under the fault: prompt, failed
                 retry, lifted, stored; victory and rewards once

Usage: python -I tools/web_r14_check.py --build build/<web> --out build/<new> --browser chrome|edge
          [--only menu-ok,menu-fail,...]
Scripted automation, not a human playtest.
"""
import argparse, json, os, subprocess, sys, tempfile, time
from playwright.sync_api import sync_playwright

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import web_browser_check as w  # noqa: E402
import web_boss_check as b  # noqa: E402
import web_r13_check as r13  # noqa: E402

check, results, events = w.check, w.results, w.events
FX = os.path.join("build", "r12-evidence", "fixtures")
CORE_WON = os.path.join("build", "r9-evidence", "web-fixture-2a08635", "route_core_won.json")
TXT = {"storing": "Saving to the browser…", "ok": "Game saved.",
       "fail": "The browser did not store this save. Retrying — keep the page open, or use Export Save.",
       "title": "The browser did not store this save. Export it first, or press Title Screen again to leave without it.",
       "session": "Kept for this session only: this browser is not keeping saves (private mode or blocked storage). Use Export Save."}


def boot(pw, exe, out, label, fixture=None):
    return r13.boot(pw, exe, out, label, fixture, init=r13.IDB_FAULT)


def stored(g):
    t = r13._stored_slot(g).get("slot_1.json")
    return json.loads(t) if t else None


def summary(save):
    if save is None:
        return None
    led = save["event_ledger"]["applied_event_ids"]
    return {"area": save["player"]["area"], "coins": save["player"]["currency"],
            "chest": led.count("CHEST:forest:chest_far_bank"), "resolution": led.count("E:RESOLUTION")}


def progress_chest(g, label):
    b.need(g.walk_to(76 * 32 + 16, tol=6, fight=False, answer_choices=False), label + ": to the far-bank chest")
    g.p.keyboard.press("e")
    g.wait(1500)
    g.advance(10)


def open_menu_save(g):
    g.key("Escape")
    g.wait(300)
    g.click(w.PAUSE["save"])


def watch_status(g, want, seconds, label):
    """Polls the paused game's snapshot: status texts seen, and whether the world moved."""
    seen, first, last = [], g.qa(), None
    t0 = time.time()
    while time.time() - t0 < seconds:
        s = g.qa()
        last = s
        st = s.get("pause_status", "")
        if not seen or seen[-1] != st:
            seen.append(st)
        if st == want:
            break
        g.wait(200)
    frozen = first is not None and last is not None and abs(first["x"] - last["x"]) < 0.5 and first["hp"] == last["hp"] \
        and [round(e[0]) for e in first.get("enemies", [])] == [round(e[0]) for e in last.get("enemies", [])]
    return {"seen": seen, "paused": bool(last and last.get("paused")), "frozen": frozen, "final": last.get("pause_status") if last else None}


def refresh_continue(g):
    r13._refresh_continue(g)
    return b._export(g, "after-refresh-%d" % int(time.time() * 1000))


def run_menu_ok(pw, exe, out, label="menu-ok"):
    g = boot(pw, exe, out, label, os.path.join(FX, "r12_forest_warrior.json"))
    try:
        progress_chest(g, label)
        open_menu_save(g)
        v = watch_status(g, TXT["ok"], 10, label)
        g.shot(label + "-menu")
        r13.persist(out, label + "-status", v)
        check(v["final"] == TXT["ok"], label + ": the menu reaches 'Game saved.'", str(v["seen"]))
        check(v["paused"] and v["frozen"], label + ": world paused and frozen while waiting")
        st = summary(stored(g))
        check(st and st["chest"] == 1, label + ": IndexedDB holds the new progress", str(st))
        g.click(w.PAUSE["resume"])
        after = summary(refresh_continue(g))
        check(after["chest"] == 1, label + ": refresh loads it (chest once)", str(after))
    except b.Abort as e:
        results.append({"ok": False, "check": label + ": stopped", "detail": str(e)})
    finally:
        g.close()


def run_menu_fail(pw, exe, out, label="menu-fail"):
    g = boot(pw, exe, out, label, os.path.join(FX, "r12_forest_warrior.json"))
    try:
        g.p.evaluate("window.__qa_idb_fail = true")
        progress_chest(g, label)
        open_menu_save(g)
        v = watch_status(g, TXT["fail"], 14, label)
        g.shot(label + "-menu")
        r13.persist(out, label + "-status", v)
        check(v["final"] == TXT["fail"], label + ": the menu says the browser did not store it", str(v["seen"]))
        check(TXT["ok"] not in v["seen"], label + ": never 'Game saved.'", str(v["seen"]))
        check(v["paused"] and v["frozen"], label + ": world paused and frozen while waiting")
        exp, name = g.export(label + "-exported")
        check(summary(exp)["chest"] == 1, label + ": Export Save still works and holds the progress", name)
        st = summary(stored(g))
        check(st and st["chest"] == 0, label + ": IndexedDB still holds the old version", str(st))
        g.click(w.PAUSE["resume"])
        after = summary(refresh_continue(g))
        check(after["chest"] == 0, label + ": a refresh loads the stored (old) version, as the player was told", str(after))
    except b.Abort as e:
        results.append({"ok": False, "check": label + ": stopped", "detail": str(e)})
    finally:
        g.close()


def run_menu_recover(pw, exe, out, label="menu-recover"):
    g = boot(pw, exe, out, label, os.path.join(FX, "r12_forest_warrior.json"))
    try:
        g.p.evaluate("window.__qa_idb_fail = true")
        progress_chest(g, label)
        g.key("Escape")
        g.wait(300)
        coins = g.export(label + "-session")[0]["player"]["currency"]  # the menu stays open
        g.click(w.PAUSE["save"])
        v1 = watch_status(g, TXT["fail"], 14, label)
        check(v1["final"] == TXT["fail"], label + ": failure shown in the menu first", str(v1["seen"]))
        g.p.evaluate("window.__qa_idb_fail = false")
        v2 = watch_status(g, TXT["ok"], 14, label)
        g.shot(label + "-menu")
        r13.persist(out, label + "-status", {"before": v1, "after": v2})
        check(v2["final"] == TXT["ok"], label + ": still in the menu, it recovers to 'Game saved.' by itself", str(v2["seen"]))
        check(v2["paused"] and v2["frozen"], label + ": world stayed paused")
        st = summary(stored(g))
        check(st and st["chest"] == 1, label + ": IndexedDB now holds the progress", str(st))
        g.click(w.PAUSE["resume"])
        after = summary(refresh_continue(g))
        check(after["chest"] == 1 and after["coins"] == coins, label + ": refresh: chest once, coins once", str(after))
    except b.Abort as e:
        results.append({"ok": False, "check": label + ": stopped", "detail": str(e)})
    finally:
        g.close()


def run_title(pw, exe, out, label="title"):
    g = boot(pw, exe, out, label, os.path.join(FX, "r12_forest_warrior.json"))
    try:
        g.p.evaluate("window.__qa_idb_fail = true")
        progress_chest(g, label)
        g.key("Escape")
        g.wait(300)
        g.click(w.PAUSE["title"])
        v = watch_status(g, TXT["title"], 14, label)
        g.shot(label + "-refused")
        check(v["final"] == TXT["title"] and v["paused"], label + ": first Title press: told, still in the paused menu", str(v["seen"]))
        g.click(w.PAUSE["title"])  # leave without it
        g.wait(2500)
        g.p.evaluate("window.__qa_idb_fail = false")
        g.wait(8000)  # any retry would have fired by now
        st = summary(stored(g))
        check(st and st["chest"] == 0, label + ": nothing abandoned was written later", str(st))
        g.click(w.TITLE["continue"])
        g.wait(2500)
        cont = summary(b._export(g, label + "-continued"))
        check(cont["chest"] == 0, label + ": Continue loads the last stored version (not the abandoned one)", str(cont))
    except b.Abort as e:
        results.append({"ok": False, "check": label + ": stopped", "detail": str(e)})
    finally:
        g.close()


def _wait_persist(g, want, seconds):
    t0 = time.time()
    while time.time() - t0 < seconds:
        s = g.qa()
        if s and s.get("persist") == want:
            return True
        g.wait(250)
    return False


def run_import_ab(pw, exe, out, label="import-ab"):
    a_fx, b_fx = os.path.join(FX, "r12_forest_warrior.json"), os.path.join(FX, "r12_ai_town.json")
    for lift in (False, True):
        lab = label + ("-lifted" if lift else "-refresh")
        g = boot(pw, exe, out, lab, a_fx)   # A imported at the title, fault off
        try:
            b.need(_wait_persist(g, "ok", 12), lab + ": A stored")
            check(summary(stored(g))["area"] == "forest", lab + ": IndexedDB holds A (forest)")
            g.p.evaluate("window.__qa_idb_fail = true")
            g.key("Escape")
            g.import_file(w.PAUSE["import"], "B.json", open(b_fx, "rb").read())
            g.wait(2500)
            s = g.qa()
            check(s and s["area"] == "town", lab + ": B loaded for this session (town)", str(s and s["area"]))
            b.need(_wait_persist(g, "failed", 14), lab + ": the import is reported not stored")
            g.shot(lab + "-not-stored")
            check(summary(stored(g))["area"] == "forest", lab + ": IndexedDB still holds A")
            if lift:
                g.p.evaluate("window.__qa_idb_fail = false")
                check(_wait_persist(g, "ok", 14), lab + ": lifting the fault stores B")
                check(summary(stored(g))["area"] == "town", lab + ": IndexedDB now holds B")
            after = summary(refresh_continue(g))
            want = "town" if lift else "forest"
            check(after["area"] == want, lab + ": refresh loads %s" % ("B" if lift else "A (what was stored)"), str(after))
        except b.Abort as e:
            results.append({"ok": False, "check": lab + ": stopped", "detail": str(e)})
        finally:
            g.close()


def run_resolution(pw, exe, out, label="resolution"):
    for fault in (True, False):
        lab = label + ("-fault" if fault else "-ok")
        g = boot(pw, exe, out, lab, CORE_WON)
        try:
            b._start_plan(g, 1)      # ISOLATE
            g.use(688)               # relay bridge
            g.advance()
            if fault:
                g.p.evaluate("window.__qa_idb_fail = true")
            g.walk_to(592)
            g.p.keyboard.press("e")  # the final step: E:RESOLUTION, then the decisive save
            if fault:
                ok = b._wait_until(g, lambda s: s.get("line") == "SAVE-X-FAILED" or s.get("mode") == "choice", 30)
                g.shot(lab + "-prompt")
                check(ok and getattr(g, "last_line", "") == "SAVE-X-FAILED", lab + ": the failure prompt appears", getattr(g, "last_line", ""))
                g.choose(1)          # title without saving
                g.wait(3000)
                g.p.evaluate("window.__qa_idb_fail = false")
                g.wait(8000)
                st = summary(stored(g))
                check(st and st["resolution"] == 0, lab + ": nothing of the result was written later", str(st))
                g.click(w.TITLE["continue"])
                g.wait(2500)
                cont = summary(b._export(g, lab + "-continued"))
                check(cont["resolution"] == 0, lab + ": Continue has no resolution (the slot kept its last good state)", str(cont))
            else:
                g.wait(800)
                g.advance(80)
                b._wait_until(g, lambda s: "RESOLUTION_7" in s.get("flags", []), 30)
                g.wait(4000)
                st = summary(stored(g))
                check(st and st["resolution"] == 1, lab + ": the resolution is stored once", str(st))
        except b.Abort as e:
            results.append({"ok": False, "check": lab + ": stopped", "detail": str(e)})
        finally:
            g.close()


# --- Round 15: abandoning before the first stored version -------------------

def _refresh_title(g):
    """Reload the page and stop at the title (no Continue)."""
    g.p.reload()
    g.p.locator("#start").click(timeout=15000)
    g.p.locator("#status").wait_for(state="hidden", timeout=60000)
    g.wait(1200)


def _continue_loads(g, label):
    """Clicks Continue on the title; returns the area it loaded, or None when
    nothing loaded (Continue disabled / no slot). The read-only snapshot is
    cleared first so a stale one from the previous world cannot answer."""
    g.p.evaluate("window.__eor_qa = null")
    g.click(w.TITLE["continue"])
    g.wait(3000)
    s = g.qa()
    return s.get("area") if s else None


def _abandon_from_pause(g, label):
    g.key("Escape")
    g.wait(300)
    g.click(w.PAUSE["title"])
    v = watch_status(g, TXT["title"], 14, label)
    g.shot(label + "-refused")
    check(v["final"] == TXT["title"] and v["paused"], label + ": first Title press: told, still in the paused menu", str(v["seen"]))
    g.click(w.PAUSE["title"])  # leave without it
    g.wait(2500)


def run_fresh_abandon(pw, exe, out, label="fresh-abandon"):
    """QA build/independent-r14-review/fresh.py: a fresh profile (no slot),
    import under the fault, title twice. Nothing may be continued, exported,
    stored later, or loaded after a refresh."""
    g = boot(pw, exe, out, label)
    try:
        check(stored(g) is None, label + ": a fresh profile has no stored slot")
        g.p.evaluate("window.__qa_idb_fail = true")
        g.import_file(w.TITLE["import"], "save.json", open(os.path.join(FX, "r12_forest_warrior.json"), "rb").read())
        g.wait(2500)
        s = g.qa()
        b.need(s and s.get("area") == "forest", label + ": the import is played this session", str(s and s.get("area")))
        _abandon_from_pause(g, label)
        check(stored(g) is None, label + ": after abandoning, IndexedDB is still empty")
        area = _continue_loads(g, label)
        g.shot(label + "-continue")
        check(area is None, label + ": Continue in the same session loads nothing", str(area))
        g.p.evaluate("window.__qa_idb_fail = false")
        g.wait(12000)  # any retry or queued write would have fired by now
        check(stored(g) is None, label + ": after lifting the fault nothing was written", str(summary(stored(g))))
        _refresh_title(g)
        area = _continue_loads(g, label)
        check(area is None, label + ": after a refresh Continue loads nothing", str(area))
    except b.Abort as e:
        results.append({"ok": False, "check": label + ": stopped", "detail": str(e)})
    finally:
        g.close()


def run_refresh_import_b(pw, exe, out, label="refresh-import-b"):
    """A stored; refresh WITHOUT Continue; import B under the fault; abandon:
    A must stay the slot (same session, after lifting, after refresh)."""
    a_fx, b_fx = os.path.join(FX, "r12_forest_warrior.json"), os.path.join(FX, "r12_ai_town.json")
    g = boot(pw, exe, out, label, a_fx)
    try:
        b.need(_wait_persist(g, "ok", 12), label + ": A stored")
        _refresh_title(g)
        g.p.evaluate("window.__qa_idb_fail = true")
        g.import_file(w.TITLE["import"], "B.json", open(b_fx, "rb").read())
        g.wait(2500)
        s = g.qa()
        b.need(s and s.get("area") == "town", label + ": B is played this session", str(s and s.get("area")))
        _abandon_from_pause(g, label)
        check((summary(stored(g)) or {}).get("area") == "forest", label + ": IndexedDB still holds A", str(summary(stored(g))))
        area = _continue_loads(g, label)
        check(area == "forest", label + ": Continue in the same session loads A", str(area))
        g.p.evaluate("window.__qa_idb_fail = false")
        g.wait(12000)
        check((summary(stored(g)) or {}).get("area") == "forest", label + ": after lifting the fault IndexedDB still holds A", str(summary(stored(g))))
        _refresh_title(g)
        area = _continue_loads(g, label)
        check(area == "forest", label + ": after a refresh Continue loads A", str(area))
    except b.Abort as e:
        results.append({"ok": False, "check": label + ": stopped", "detail": str(e)})
    finally:
        g.close()


NO_IDB = r"""(() => { try { Object.defineProperty(window, 'indexedDB', {configurable: true, get() { return undefined; }}); } catch (e) {} })();"""


def run_session_only(pw, exe, out, label="session-only"):
    """IndexedDB unavailable: the platform reports user:// is not kept. A
    manual save, an import and the title must say "this session only"."""
    g = r13.boot(pw, exe, out, label, None, init=NO_IDB)
    try:
        g.shot(label + "-title")
        g.import_file(w.TITLE["import"], "save.json", open(os.path.join(FX, "r12_forest_warrior.json"), "rb").read())
        g.wait(2500)
        s = g.qa()
        b.need(s and s.get("area") == "forest", label + ": the import is played this session", str(s and s.get("area")))
        check(s.get("persist") == "session", label + ": persistence state is 'session'", str(s.get("persist")))
        open_menu_save(g)
        v = watch_status(g, TXT["session"], 8, label)
        g.shot(label + "-menu")
        check(v["final"] == TXT["session"], label + ": a manual save says 'this session only', never 'Game saved.'", str(v["seen"]))
        check(TXT["ok"] not in v["seen"], label + ": 'Game saved.' never shown", str(v["seen"]))
        g.click(w.PAUSE["title"])
        v = watch_status(g, TXT["title"], 8, label)
        check(v["final"] == TXT["title"], label + ": Title warns before leaving", str(v["seen"]))
    except b.Abort as e:
        results.append({"ok": False, "check": label + ": stopped", "detail": str(e)})
    finally:
        g.close()


BOSS_FX = os.path.join("build", "r9-evidence", "web-fixture-2a08635", "route_core_before_console.json")


def _boss_summary(save):
    if save is None:
        return None
    led = save["event_ledger"]["applied_event_ids"]
    return {"victory": led.count("C26:WARDEN_DEFEATED"), "coins": save["player"]["currency"],
            "shards": save["player"].get("inventory", {}).get("MAT_ECHO_SHARD", 0), "boss": save["world"]["boss_defeated"]}


def _wait_line(g, line_id, seconds):
    t0 = time.time()
    while time.time() - t0 < seconds:
        s = g.qa()
        if s and s.get("line") == line_id:
            return True
        g.wait(200)
    return False


def run_boss_fault(pw, exe, out, label="boss-fault"):
    """R15: the real Boss victory entry under the storage fault. The fight is
    played by keyboard; the victory's decisive save fails (prompt), a retry
    under the fault fails again, the fault is lifted, a retry stores it: the
    victory and its rewards exist exactly once (session, IndexedDB, refresh)."""
    g = boot(pw, exe, out, label, BOSS_FX)
    try:
        b.need(_wait_persist(g, "ok", 12), label + ": the pre-fight save is stored")
        before = _boss_summary(stored(g))
        g.mage = False
        g.walk_to(208, fight=False)
        g.p.keyboard.press("e")
        g.wait(2500)
        g.p.keyboard.press("Enter")
        g.wait(400)
        g.p.keyboard.press("Enter")
        g.wait(600)
        g.advance()
        g.p.evaluate("window.__qa_idb_fail = true")
        won, deaths = g.fight_warden()
        b.need(won, label + ": the Warden is defeated by keyboard", "%d defeat(s)" % deaths)
        b.need(_wait_line(g, "SAVE-X-FAILED", 40), label + ": the victory's save failed and the player is told", getattr(g, "last_line", ""))
        g.shot(label + "-prompt-1")
        st = _boss_summary(stored(g))
        check(st and st["victory"] == 0, label + ": IndexedDB has no victory yet", str(st))
        b.need(g.choose(0), label + ": Retry (fault still on)")
        b.need(_wait_line(g, "SAVE-X-FAILED", 40), label + ": the retry fails again and the prompt returns")
        g.shot(label + "-prompt-2")
        g.p.evaluate("window.__qa_idb_fail = false")
        b.need(g.choose(0), label + ": Retry after lifting the fault")
        t0 = time.time()
        while time.time() - t0 < 20 and ((_boss_summary(stored(g)) or {}).get("victory") != 1):
            g.wait(500)
        st = _boss_summary(stored(g))
        check(st and st["victory"] == 1 and st["boss"] is True, label + ": IndexedDB holds the victory once", str(st))
        check(st and st["shards"] - before["shards"] == 3, label + ": shards once (+3) against the stored pre-fight save", "%s -> %s" % (before, st))
        if deaths == 0:  # a defeat can cost coins before the win; then only the shards are exact
            check(st and st["coins"] - before["coins"] == 200, label + ": coins once (+200) against the stored pre-fight save", "%s -> %s" % (before, st))
        else:
            results.append({"ok": True, "info": True, "check": label + ": coins not compared (a defeat came first)", "detail": "%s -> %s" % (before, st)})
        g.advance(40)
        g.wait(1500)
        r13._refresh_continue(g)
        again = _boss_summary(b._export(g, label + "-after-refresh"))
        check(again == st, label + ": after a refresh: the same, once", "%s vs %s" % (again, st))
    except b.Abort as e:
        results.append({"ok": False, "check": label + ": stopped", "detail": str(e)})
    finally:
        g.close()


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--build", required=True)
    ap.add_argument("--out", required=True)
    ap.add_argument("--browser", default="chrome", choices=sorted(w.EXES))
    ap.add_argument("--only", default="")
    a = ap.parse_args()
    out = os.path.abspath(os.path.join(a.out, a.browser))
    os.makedirs(out, exist_ok=False)
    srv = subprocess.Popen([sys.executable, "-m", "http.server", "8060", "--bind", "127.0.0.1", "--directory", os.path.abspath(a.build)],
                           stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    time.sleep(1.5)
    exe = w.EXES[a.browser]
    only = [x for x in a.only.split(",") if x]
    version = ""
    try:
        with sync_playwright() as pw:
            probe = pw.chromium.launch(executable_path=exe, headless=True)
            version = probe.version
            probe.close()
            for key, fun in (("menu-ok", run_menu_ok), ("menu-fail", run_menu_fail), ("menu-recover", run_menu_recover),
                             ("title", run_title), ("import-ab", run_import_ab), ("resolution", run_resolution),
                             ("fresh-abandon", run_fresh_abandon), ("refresh-import-b", run_refresh_import_b), ("session-only", run_session_only),
                             ("boss-fault", run_boss_fault)):
                if only and key not in only:
                    continue
                try:
                    fun(pw, exe, out)
                except Exception as e:  # a crash is a failure, never a pass
                    check(False, key + ": script completed", repr(e))
    finally:
        srv.terminate()
    pageerrors = [e for e in events if e[0] == "pageerror"]
    check(not pageerrors, "no uncaught page errors", str(pageerrors[:3]))
    script_err = [e for e in events if e[0] == "console" and ("SCRIPT ERROR" in e[2] or "USER SCRIPT ERROR" in e[2])]
    check(not script_err, "no Godot script errors", str(script_err[:3]))
    r13.persist(out, "results", {"browser": a.browser, "version": version, "build": a.build, "results": results, "events": events})
    failed = [r for r in results if not r["ok"]]
    for r in results:
        print(("INFO " if r.get("info") else ("PASS " if r["ok"] else "FAIL ")) + r["check"] + (("  [" + r["detail"] + "]") if r.get("detail") else ""))
    print("R14 SAVE CHECKS (%s %s): %d run, %d passed, %d failed" % (a.browser, version, len(results), len(results) - len(failed), len(failed)))
    return 1 if failed or not results else 0


if __name__ == "__main__":
    sys.exit(main())
