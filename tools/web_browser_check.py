"""Scripted real-browser check of an exported Web build (Chrome or Edge).

Usage (from the project root):
    python -I tools/web_browser_check.py --build build/<web-dir> --out build/<new-evidence-dir> [--browser chrome|edge]

* Serves the build itself on http://127.0.0.1:8060 (an origin the dev gateway allows).
* Every run uses a NEW browser profile under --out; nothing touches the player's
  real browser profile or saves.
* Drives the real game with mouse/keyboard, saves screenshots, downloaded save
  exports and a JSON event log under --out. Exit code 0 only if every check passed.
Requires Python Playwright (pip) and an installed Chrome/Edge; no browser download.

This is scripted automation, not a human playtest.
"""
import argparse, json, os, subprocess, sys, tempfile, time, urllib.request
from playwright.sync_api import sync_playwright

EXES = {
    "chrome": "C:/Program Files/Google/Chrome/Application/chrome.exe",
    "edge": "C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe",
}
URL = "http://127.0.0.1:8060/"
GATEWAY = "http://127.0.0.1:8787"
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FIXTURE = os.path.join(ROOT, "game", "tests", "fixtures", "save_forest_milestone_4f0e540.json")
# Produced by a real scripted route: godot ... res://tests/make_route_fixture.tscn -- --out=<this file>
ROUTE_FIXTURE = os.path.join(ROOT, "build", "r5-evidence", "web-fixture", "route_forest_archive_warrior.json")
# Title screen buttons (y) and pause-menu buttons (y) at 960x540.
TITLE = {"new": 252, "continue": 302, "import": 352, "settings": 404}
PAUSE = {"resume": 192, "save": 244, "export": 296, "import": 348, "settings": 400, "title": 452}

results, events = [], []


def check(ok, name, detail=""):
    results.append({"ok": bool(ok), "check": name, "detail": detail})
    print(("PASS " if ok else "FAIL ") + name + (("  -- " + detail) if detail and not ok else ""))
    return ok


class Game:
    def __init__(self, pw, exe, profile, out, block_gateway=False):
        self.out = out
        self.ctx = pw.chromium.launch_persistent_context(
            profile, executable_path=exe, headless=True,
            viewport={"width": 960, "height": 540}, accept_downloads=True)
        if block_gateway:
            # Simulates an unreachable gateway at the network layer (connection refused).
            self.ctx.route(GATEWAY + "/**", lambda r: r.abort("connectionrefused"))
        self.p = self.ctx.pages[0]
        # Diagnostics only: logs whether the page holds user activation when the game opens its picker.
        self.ctx.add_init_script("""(() => { const c = HTMLInputElement.prototype.click;
            HTMLInputElement.prototype.click = function () {
                console.info('[qa] file input click id=' + this.id + ' activation=' +
                    (navigator.userActivation ? navigator.userActivation.isActive : 'n/a'));
                return c.apply(this, arguments); }; })();""")
        # Persistent chooser interception (a per-call waiter races the game's input.click()).
        self.pending_file = None
        self.chooser_ids = []
        self.p.on("filechooser", self._on_chooser)
        self.p.on("console", lambda m: events.append(["console", m.type, m.text]))
        self.p.on("pageerror", lambda e: events.append(["pageerror", str(e)]))
        self.p.on("requestfailed", lambda r: events.append(["requestfailed", r.url, r.failure]))
        self.p.on("response", lambda r: events.append(["http", r.status, r.url]))

    def boot(self):
        self.p.goto(URL)
        self.p.locator("#start").click(timeout=15000)
        self.p.locator("#status").wait_for(state="hidden", timeout=60000)
        self.wait(1200)

    def wait(self, ms):
        self.p.wait_for_timeout(ms)

    def click(self, y, x=480):
        self.p.mouse.click(x, y)
        self.wait(400)

    def key(self, k, hold_ms=0):
        if hold_ms:
            self.p.keyboard.down(k)
            self.wait(hold_ms)
            self.p.keyboard.up(k)
        else:
            self.p.keyboard.press(k)
        self.wait(300)

    def shot(self, name):
        self.p.screenshot(path=os.path.join(self.out, name + ".png"))

    def export(self, name):
        """Pause menu must be open. Returns the downloaded save as a dict."""
        with self.p.expect_download(timeout=8000) as dl:
            self.click(PAUSE["export"])
        d = dl.value
        path = os.path.join(self.out, name + ".json")
        d.save_as(path)
        with open(path, encoding="utf-8") as f:
            return json.load(f), d.suggested_filename

    def _on_chooser(self, chooser):
        self.chooser_ids.append(chooser.element.get_attribute("id"))
        if self.pending_file is not None:
            chooser.set_files(self.pending_file)
            self.pending_file = None

    def import_file(self, y, name, payload):
        n = len(self.chooser_ids)
        self.pending_file = {"name": name, "mimeType": "application/json", "buffer": payload}
        self.click(y)
        for _ in range(40):
            if len(self.chooser_ids) > n and self.pending_file is None:
                break
            self.wait(200)
        if len(self.chooser_ids) == n:
            raise RuntimeError("file chooser did not open for " + name)
        self.wait(1500)
        return self.chooser_ids[-1]

    def close(self):
        self.ctx.close()


def core(s):
    """The parts of a save that must not change when an import is rejected."""
    return json.dumps({"player": s["player"], "world": s["world"], "npcs": s["npcs"]}, sort_keys=True)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--build", required=True)
    ap.add_argument("--out", required=True)
    ap.add_argument("--browser", default="chrome", choices=sorted(EXES))
    a = ap.parse_args()
    out = os.path.abspath(os.path.join(a.out, a.browser))
    os.makedirs(out, exist_ok=False)
    srv = subprocess.Popen([sys.executable, "-m", "http.server", "8060", "--bind", "127.0.0.1",
                            "--directory", os.path.abspath(a.build)],
                           stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    alt = subprocess.Popen([sys.executable, "-m", "http.server", "8061", "--bind", "127.0.0.1",
                            "--directory", os.path.abspath(a.build)],
                           stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    time.sleep(1.5)
    profile = tempfile.mkdtemp(prefix="profile-", dir=out)
    try:
        with sync_playwright() as pw:
            run(pw, EXES[a.browser], profile, out)
            if os.path.exists(ROUTE_FIXTURE):
                run_route(pw, EXES[a.browser], tempfile.mkdtemp(prefix="profile-route-", dir=out), out)
            else:
                check(False, "route fixture present (run tests/make_route_fixture.tscn first)", ROUTE_FIXTURE)
    except Exception as e:  # a crash is a failure, never a pass
        check(False, "script completed", repr(e))
    finally:
        srv.terminate()
        alt.terminate()
    with open(os.path.join(out, "results.json"), "w", encoding="utf-8") as f:
        json.dump({"browser": a.browser, "build": a.build, "results": results, "events": events}, f,
                  ensure_ascii=False, indent=1)
    failed = [r for r in results if not r["ok"]]
    print("BROWSER CHECKS: %d run, %d passed, %d failed" % (len(results), len(results) - len(failed), len(failed)))
    return 1 if failed or not results else 0


def run_route(pw, exe, profile, out):
    """Real-route save (forest + archive, made by tests/make_route_fixture) -> archive -> tower forecourt."""
    with open(ROUTE_FIXTURE, "rb") as f:
        payload = f.read()
    g = Game(pw, exe, profile, out)
    g.boot()
    g.import_file(TITLE["import"], "route.json", payload)
    g.wait(2500)
    g.key("Escape")
    town, _ = g.export("save-10-route-town")
    check(town["player"]["area"] == "town" and sorted(town["world"]["evidence_ids"]) == ["E_F", "E_S"],
          "route save imported (town, E_F + E_S)")
    g.click(PAUSE["resume"])
    g.key("e")                      # archive door
    for _ in range(4):
        g.key("Enter")
    g.wait(2500)
    g.shot("12-archive-web")
    g.key("Escape")
    arc, _ = g.export("save-11-archive")
    check(arc["player"]["area"] == "archive", "entered the archive in the browser", arc["player"]["area"])
    check(arc["npcs"]["NPC_QI"]["location_id"] == "ARCHIVE_READING_ROOM", "Qi came down with Lian (legit presence)")
    # Back to the route save at the archive door, then east to the tower road.
    g.import_file(PAUSE["import"], "route.json", payload)
    g.wait(2500)
    g.p.keyboard.down("d")          # run east, jumping the training dummy and the two kerbs
    for _ in range(24):
        g.p.keyboard.down("Space")
        g.wait(160)
        g.p.keyboard.up("Space")
        g.wait(240)
    g.p.keyboard.up("d")
    g.wait(400)
    g.key("a", 280)
    g.shot("12b-tower-road-web")
    g.key("Escape")
    east, _ = g.export("save-12-east")
    check(east["player"]["position"][0] > 3330, "reached the tower road", str(east["player"]["position"]))
    g.click(PAUSE["resume"])
    g.key("e")                      # tower road
    g.wait(2500)
    g.key("d", 400)                 # into the forecourt: C21 plays
    for _ in range(8):
        g.key("Enter")
        g.wait(150)
    g.shot("13-tower-forecourt-web")
    g.key("Escape")
    tw, _ = g.export("save-13-tower")
    check(tw["player"]["area"] == "tower", "reached the tower forecourt in the browser", tw["player"]["area"])
    check(tw["world"]["flags"].get("TOWER_FORECOURT_REACHED") is True, "C21 committed in the browser")
    check(tw["world"]["fast_travel_unlocked"] is False, "travel still locked")
    g.close()


def run(pw, exe, profile, out):
    g = Game(pw, exe, profile, out)
    g.boot()
    g.shot("01-title-en")
    check(True, "launcher downloaded WASM/PCK and started the engine")
    # Settings: switch to Chinese with the mouse, close with Esc (keyboard).
    g.click(TITLE["settings"])
    g.click(100, 600)
    g.click(148)
    g.shot("02-settings-zh")
    g.key("Escape")
    g.shot("03-title-zh")
    # New Game via keyboard focus: Esc returned focus to Settings; move up to New Game.
    for _ in range(3):
        g.key("ArrowUp")
    g.key("Enter")
    g.wait(2500)
    g.shot("04-new-game-dream-zh")
    g.key("Escape")  # ignored while the dream prompt is open
    g.key("Enter")   # advance the (already typed) prompt line to the choice (focus: Begin)
    g.wait(300)
    g.shot("04b-dream-choice-zh")
    g.key("ArrowDown")
    g.key("Enter")   # Skip the prologue
    g.wait(2500)
    g.key("Escape")
    first, fname = g.export("save-01-new")
    check(fname == "echoes_of_rain_save.json", "export downloads echoes_of_rain_save.json", fname)
    check(first["player"]["area"] == "town", "C00 skipped by keyboard: new game continues in town", first["player"]["area"])
    check(first["world"]["flags"].get("DREAM_0") is True and first["world"]["milestones"].count("DREAM_0") == 1,
          "DREAM_0 committed exactly once")
    g.shot("05-pause-zh")
    # Esc twice: closes the pause menu; movement then works.
    g.key("Escape")
    g.shot("06-after-second-esc")
    g.key("d", 700)
    g.key("Escape")
    moved, _ = g.export("save-02-moved")
    dx = moved["player"]["position"][0] - first["player"]["position"][0]
    check(dx > 20, "second Esc resumed play and keyboard moved the player", "dx=%s" % dx)
    # Manual save, reload page, Continue.
    g.click(PAUSE["save"])
    g.wait(800)
    g.p.reload()
    g.p.locator("#start").click(timeout=15000)
    g.p.locator("#status").wait_for(state="hidden", timeout=60000)
    g.wait(1200)
    g.shot("07-title-after-refresh")
    g.click(TITLE["continue"])
    g.wait(2000)
    g.key("Escape")
    cont, _ = g.export("save-03-continued")
    check(abs(cont["player"]["position"][0] - moved["player"]["position"][0]) < 6,
          "refresh + Continue restores the saved position")
    # Rejected imports must not change the running game or the stored slot.
    bad = {
        "bad-v0-trust.json": b'{"save_version":0,"trust":[]}',
        "not-json.json": b"{ definitely not json",
        "tampered-hash.json": json.dumps(dict(cont, revision=cont.get("revision", 0) + 5)).encode(),
    }
    for name, payload in bad.items():
        g.import_file(PAUSE["import"], name, payload)
        g.shot("08-import-rejected-" + name.split(".")[0])
        after, _ = g.export("save-04-after-" + name.split(".")[0])
        check(core(after) == core(cont), "rejected import %s left the game unchanged" % name)
    g.click(PAUSE["resume"])
    # Valid legacy import (file picker) migrates and replaces the game.
    g.key("Escape")
    g.shot("09-before-legacy-import")
    picker_id = g.import_file(PAUSE["import"], "legacy.json", open(FIXTURE, "rb").read())
    check(picker_id == "eor-import-input", "import uses the game's own file input", str(picker_id))
    g.wait(2000)
    g.shot("09-legacy-imported")
    g.key("Escape")
    leg, _ = g.export("save-05-legacy")
    check(leg["player"]["class_id"] == "WARRIOR" and leg["world"]["evidence"]["E_F"]["status"] == "verified",
          "legacy save imported and migrated (class, verified E_F)")
    check("MAT_ORE_COMMON" in leg["npcs"]["NPC_YAN"]["inventory"]
          and "ITEM_ORE_COMMON" not in leg["npcs"]["NPC_YAN"]["inventory"], "legacy ore id migrated")
    g.click(PAUSE["save"])
    g.wait(800)
    # CORS: allowed origin vs another local origin.
    allowed = g.p.evaluate("""async (u) => { try { const r = await fetch(u + '/v1/status');
        return 'status ' + r.status; } catch (e) { return 'blocked ' + e; } }""", GATEWAY)
    check(allowed.startswith("status 200"), "gateway reachable from allowed origin 127.0.0.1:8060", allowed)
    g.close()
    # Reopen the same profile: IndexedDB save persists.
    g = Game(pw, exe, profile, out)
    g.boot()
    g.click(TITLE["continue"])
    g.wait(2000)
    g.key("Escape")
    re, _ = g.export("save-06-reopened")
    check(core(re) == core(leg), "browser reopen + Continue loads the imported save")
    g.shot("10-reopened")
    g.p.goto("http://127.0.0.1:8061/")
    blocked = g.p.evaluate("""async (u) => { try { const r = await fetch(u + '/v1/status');
        return 'status ' + r.status; } catch (e) { return 'blocked ' + e; } }""", GATEWAY)
    check(blocked.startswith("blocked"), "gateway refuses a non-allowed origin (127.0.0.1:8061) via CORS", blocked)
    g.close()
    # Gateway unreachable: game still starts, saves and shows offline status.
    g = Game(pw, exe, profile, out, block_gateway=True)
    g.boot()
    g.click(TITLE["continue"])
    g.wait(3000)
    g.shot("11-gateway-unreachable")
    g.key("d", 400)
    g.key("Escape")
    g.click(PAUSE["save"])
    off, _ = g.export("save-07-gateway-down")
    check(off["player"]["class_id"] == "WARRIOR", "game runs and exports with the gateway unreachable")
    refused = [e for e in events if e[0] == "requestfailed" and str(e[1]).startswith(GATEWAY)]
    check(len(refused) > 0, "gateway requests were actually refused in this run", str(len(refused)))
    pageerrors = [e for e in events if e[0] == "pageerror"]
    check(not pageerrors, "no uncaught page errors", str(pageerrors[:3]))
    script_err = [e for e in events if e[0] == "console" and ("SCRIPT ERROR" in e[2] or "USER SCRIPT ERROR" in e[2])]
    check(not script_err, "no Godot script errors in the browser console", str(script_err[:3]))
    g.close()


if __name__ == "__main__":
    sys.exit(main())
