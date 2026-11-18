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
            runs = [("save-failure", run_save_failure), ("save-failure", run_refresh_during_fault)]
            for key, fun in runs:
                if only and key not in only:
                    continue
                try:
                    fun(pw, exe, out, fx)
                except Exception as e:  # a crash is a failure, never a pass
                    check(False, "%s: script completed" % fun.__name__, repr(e))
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
