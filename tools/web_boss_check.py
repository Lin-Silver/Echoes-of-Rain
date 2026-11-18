"""Instrumented keyboard automation in a real browser: C22 -> C23 (real
platform jumps and gates) -> C24, the Warden (C25-C26) for both classes,
refresh + Continue after the victory, C27 with all three resolutions
(E01/E02/E03), the ?qa_observe flag (R8-05), and an attempt at a genuine
window-focus loss with a held key.

Usage (from the project root):
    python -I tools/web_boss_check.py --build build/<web-dir> --out build/<new-evidence-dir>
        [--browser chrome|edge] [--fixtures build/r7-evidence/web-fixture]
        [--mage-fixtures build/r7-evidence/web-fixture-mage] [--focus]

* All input is real keyboard events (A/D, Space, J, E, Enter, arrows) sent to
  the page. The page is opened with ?qa_observe=1, which makes the game publish
  a READ-ONLY snapshot (positions, the Warden's attack/zones/timing, enemies,
  dialogue mode) to window.__eor_qa. The snapshot is more precise than reading
  the screen, so success here proves input, combat and persistence flows, NOT
  human readability of the warnings. No state is injected; nothing is healed.
* Starting points are real-route saves made by tests/make_route_fixture.tscn.
* --focus opens a VISIBLE (headed) browser window briefly to produce a real
  blur; without an observed blur event the focus check is reported NOT TESTED.
* New profiles under --out; never the player's real browser or saves.
This is scripted automation, not a human playtest.
"""
import argparse, json, os, subprocess, sys, tempfile, time
from playwright.sync_api import sync_playwright

sys.dont_write_bytecode = True  # no __pycache__ in tools/
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import web_browser_check as w  # noqa: E402

QA_URL = w.URL + "?qa_observe=1"
results, events = w.results, w.events
check = w.check


class QaGame(w.Game):
    def __init__(self, pw, exe, profile, out, headless=True):
        if headless:
            super().__init__(pw, exe, profile, out)
        else:
            self.out = out
            self.ctx = pw.chromium.launch_persistent_context(profile, executable_path=exe, headless=False,
                                                             viewport={"width": 960, "height": 540}, accept_downloads=True)
            self.p = self.ctx.pages[0]
            self.pending_file = None
            self.chooser_ids = []
            self.p.on("filechooser", self._on_chooser)
            self.p.on("console", lambda m: events.append(["console", m.type, m.text]))
            self.p.on("pageerror", lambda e: events.append(["pageerror", str(e)]))
        self.down = set()
        self.facing = 1
        self.hits = []

    def boot(self):
        self.p.goto(QA_URL)
        self.p.locator("#start").click(timeout=15000)
        self.p.locator("#status").wait_for(state="hidden", timeout=60000)
        self.wait(1200)

    def qa(self):
        s = self.p.evaluate("window.__eor_qa || null")
        if s and s.get("line"):
            self.last_line = s["line"]  # the last authored line seen by any helper
        return s

    def hold(self, key, on):
        if on and key not in self.down:
            self.p.keyboard.down(key)
            self.down.add(key)
            if key in ("a", "d"):
                self.facing = -1 if key == "a" else 1
        elif not on and key in self.down:
            self.p.keyboard.up(key)
            self.down.discard(key)

    def release_all(self):
        for k in list(self.down):
            self.hold(k, False)

    def advance(self, limit=60):
        """Presses Enter while a dialogue LINE is open (never on a choice)."""
        for _ in range(limit):
            s = self.qa()
            if not s or not s["busy"] or s.get("mode") == "choice":
                return
            if s.get("mode") == "input":  # an optional free-text reply: leave it
                self.p.keyboard.press("Escape")
                self.wait(400)
                continue
            self.p.keyboard.press("Enter")
            self.wait(260)

    def flag(self, key):
        s = self.qa()
        return bool(s) and key in s.get("flags", [])

    def choose(self, index, limit=40):
        """Advances lines until a choice is open, then picks option `index`."""
        for _ in range(limit):
            s = self.qa()
            if s and s.get("mode") == "choice":
                self.wait(200)
                for _ in range(index):
                    self.p.keyboard.press("ArrowDown")
                    self.wait(80)
                self.p.keyboard.press("Enter")
                self.wait(400)
                return True
            if s and s["busy"]:
                self.p.keyboard.press("Enter")
            self.wait(260)
        return False

    def use(self, x, tol=10):
        self.walk_to(x, tol)
        self.p.keyboard.press("e")
        self.wait(500)

    def save_refresh_continue(self):
        self.key("Escape")
        self.click(w.PAUSE["save"])
        self.wait(800)
        self.p.reload()
        self.p.locator("#start").click(timeout=15000)
        self.p.locator("#status").wait_for(state="hidden", timeout=60000)
        self.wait(1200)
        self.click(w.TITLE["continue"])
        self.wait(2500)

    def jump(self, ms=420):
        self.p.keyboard.down("Space")
        self.wait(ms)
        self.p.keyboard.up("Space")

    def walk_to(self, x, tol=10, seconds=60, fight=True, answer_choices=True):
        """Walks with A/D; fights enemies in the way with J; jumps when stuck.
        answer_choices=False: stop (return False) at a choice instead of answering it."""
        t0 = time.time()
        last, still = None, 0
        while time.time() - t0 < seconds:
            s = self.qa()
            if not s:
                self.wait(100)
                continue
            if s.get("line"):
                self.last_line = s["line"]
            if s["busy"]:
                self.release_all()
                if s.get("mode") == "choice" and not answer_choices:
                    return False
                if s.get("mode") == "choice":  # an incidental scene on the way: first option (recorded)
                    results.append({"ok": True, "info": True, "check": "incidental choice answered while walking (first option)",
                                    "detail": "area=%s x=%.0f last_line=%s" % (s["area"], s["x"], getattr(self, "last_line", ""))})
                    self.wait(300)
                    self.p.keyboard.press("Enter")
                    self.wait(300)
                else:
                    self.advance()
                continue
            px = s["x"]
            if abs(x - px) <= tol:
                self.release_all()
                self.wait(120)
                return True
            near = [e for e in s["enemies"] if abs(e[0] - px) < 110 and abs(e[1] - s["y"]) < 80] if fight else []
            if near:
                d = 1 if near[0][0] > px else -1
                self.hold("d", d > 0)
                self.hold("a", d < 0)
                self.wait(30)
                self.release_all()
                self.p.keyboard.press("j")
                self.wait(120)
                continue
            self.hold("d", x > px)
            self.hold("a", x < px)
            self.wait(40)
            still = still + 1 if last is not None and abs(px - last) < 1 else 0
            last = px
            if still > 15:
                self.jump(300)
                still = 0
        self.release_all()
        return False

    def fight_warden(self, seconds=420):
        """Reads the visible warnings like a player and answers with the keyboard."""
        t0 = time.time()
        jump_until = 0.0
        last_attack = 0.0
        escape, seen = None, ""
        deaths = 0
        last_hp = None
        while time.time() - t0 < seconds:
            s = self.qa()
            if not s or s["area"] != "tower_core":
                self.wait(100)
                continue
            b = s.get("boss")
            if b is None:
                self.release_all()
                return True, deaths
            if b["stage"] == "dead":
                self.release_all()
                self.wait(1500)
                return True, deaths
            if b["stage"] == "dormant":  # reloaded after a defeat: start again at the console
                self.release_all()
                deaths += 1
                self.walk_to(208, fight=False)
                self.p.keyboard.press("e")
                self.wait(2500)
                self.p.keyboard.press("Enter")
                self.wait(400)
                self.p.keyboard.press("Enter")
                self.wait(600)
                self.advance()
                continue
            now = time.time()
            if last_hp is not None and s["hp"] < last_hp:
                self.hits.append([b["phase"], b["attack"], b["stage"], round(b["t"], 2), round(s["x"]), round(s["y"]), last_hp - s["hp"]])
            last_hp = s["hp"]
            px, mage = s["x"], self.mage
            dir_, jump, threatened = 0, False, False
            if b["stage"] in ("warn", "act"):
                left = b["len"] - b["t"]
                if b["attack"] == "SWEEP":
                    threatened = True
                    jump = b["stage"] == "warn" and left <= 0.2
                elif b["attack"] in ("RIPPLE", "RIPPLE2"):
                    if abs(px - b["x"]) < 150:
                        threatened = True
                        jump = (b["stage"] == "warn" and left <= 0.18) or (
                            b["attack"] == "RIPPLE2" and b["stage"] == "act" and 0.54 <= b["t"] <= 0.66)
                else:
                    key = "%s/%s/%s/%s" % (b["attack"], b["idx"], b["wave"], b["zones"])
                    if key != seen:
                        seen, escape = key, None
                    if escape is None and danger(b, px):
                        escape = escape_x(b, px)
                    if escape is not None:
                        threatened = True
                        if abs(escape - px) > 6:
                            dir_ = 1 if escape > px else -1
            for r in b["ripples"]:
                d = r[0] - px
                if (d > 0) == (r[1] < 0) and 26 < abs(d) < 72:
                    jump, threatened = True, True
            hurtable = b["stage"] not in ("transition",) and (b["phase"] < 2 or b["exposed"])
            if not threatened:
                want = b["x"] - (190 if mage else 70)
                if abs(want - px) > 12:
                    dir_ = 1 if want > px else -1
            if jump and s["floor"] and now > jump_until:
                self.p.keyboard.down("Space")
                self.down.add("Space")
                jump_until = now + 0.36
            if "Space" in self.down and now > jump_until:
                self.hold("Space", False)
            self.hold("d", dir_ > 0)
            self.hold("a", dir_ < 0)
            if not threatened and hurtable and dir_ == 0 and now - last_attack > (0.3 if mage else 0.2):
                want_face = 1 if b["x"] > px else -1
                if self.facing != want_face:  # turn to face the Warden first
                    self.p.keyboard.press("d" if want_face > 0 else "a")
                    self.facing = want_face
                self.p.keyboard.press("j")
                last_attack = now
            self.wait(16)
        self.release_all()
        return False, deaths


def danger(b, x):
    for z in b["zones"]:
        if int(z[2]) == b["wave"] and z[0] - 12 <= x <= z[1] + 12:
            return True
    return False


def escape_x(b, px):
    best, best_d = px, 1e9
    x = b["left"] + 20
    while x < b["right"] - 20:
        if not danger(b, x) and not danger(b, x - 14) and not danger(b, x + 14) and abs(x - b["x"]) > 60 and abs(x - px) < best_d:
            best, best_d = x, abs(x - px)
        x += 8
    return best


def run_c23(pw, exe, profile, out, fixtures):
    """From the real-route tower entry save: C22, C23 with real jumps/gates, C24."""
    g = QaGame(pw, exe, profile, out)
    g.boot()
    g.import_file(w.TITLE["import"], "tower.json", open(os.path.join(fixtures, "route_tower_inner_entry.json"), "rb").read())
    g.wait(2500)
    g.key("d", 150)
    g.wait(600)
    g.advance()
    for x in (240, 336):
        g.walk_to(x)
        g.p.keyboard.press("e")
        g.wait(1500)
        g.advance()
    g.walk_to(496)
    g.p.keyboard.press("e")
    g.wait(3500)
    g.p.keyboard.press("Enter")
    g.wait(400)
    g.p.keyboard.press("ArrowDown")
    g.p.keyboard.press("Enter")
    g.wait(600)
    g.advance()
    g.walk_to(1472)                      # through the grate, past the echoes, C23 scene
    g.advance()
    for x in (1520, 1680):               # breaker, lower gate
        g.walk_to(x)
        g.p.keyboard.press("e")
        g.wait(1500)
        g.advance()
    g.walk_to(1776, tol=6)
    g.jump()
    g.wait(500)
    s1 = g.qa()
    check(abs(s1["y"] - 352) < 6, "keyboard: first platform reached", "y=%s" % s1["y"])
    g.walk_to(1904, tol=6)
    g.jump()
    g.wait(500)
    s2 = g.qa()
    check(abs(s2["y"] - 256) < 6, "keyboard: upper platform reached", "y=%s" % s2["y"])
    g.walk_to(2000)
    g.shot("40-c23-upper-gate-keyboard")
    g.p.keyboard.press("e")
    g.wait(1500)
    g.advance()
    g.key("Escape")
    s3, _ = g.export("save-40-door-open")
    check(s3["world"]["flags"].get("RESCUE_DOOR_OPEN") is True and not s3["world"]["flags"].get("RESCUE_5"),
          "C23 by keyboard: door open, not yet rescued")
    g.click(w.PAUSE["resume"])
    g.walk_to(2112)
    g.walk_to(2304)                      # through the door: C24
    g.advance(90)
    g.shot("41-c24-keyboard")
    g.key("Escape")
    s4, _ = g.export("save-41-rescued")
    f = s4["world"]["flags"]
    check(f.get("RESCUE_5") is True and s4["event_ledger"]["applied_event_ids"].count("C24:RESCUE") == 1,
          "C22->C23->C24 by keyboard from the pre-decoding save: rescued once")
    check(s4["world"]["fast_travel_unlocked"] is False, "travel locked after the rescue")
    g.close()


def run_boss(pw, exe, profile, out, fixtures, label):
    """C25 at the console and the whole Warden fight by keyboard."""
    g = QaGame(pw, exe, profile, out)
    g.boot()
    g.import_file(w.TITLE["import"], "core.json", open(os.path.join(fixtures, "route_core_before_console.json"), "rb").read())
    g.wait(2500)
    g.key("Escape")
    s0, _ = g.export("save-50-%s-before" % label)
    g.click(w.PAUSE["resume"])
    g.mage = s0["player"]["class_id"] == "MAGE"
    coins0 = s0["player"]["currency"]
    g.walk_to(208, fight=False)
    g.p.keyboard.press("e")
    g.wait(2500)
    g.p.keyboard.press("Enter")
    g.wait(400)
    g.p.keyboard.press("Enter")
    g.wait(600)
    g.advance()
    g.shot("50-%s-fight-start" % label)
    t0 = time.time()
    won, deaths = g.fight_warden()
    secs = time.time() - t0
    g.shot("51-%s-after-fight" % label)
    g.advance()
    g.wait(800)
    g.key("Escape")
    s1, _ = g.export("save-51-%s-victory" % label)
    wd = s1["world"]
    check(won and wd["boss_defeated"] is True and wd["fast_travel_unlocked"] is True,
          "%s (%s) defeats the Warden by keyboard in the browser" % (label, s0["player"]["class_id"]),
          "%.0f s real time, %d defeat(s) retried" % (secs, deaths))
    check(s1["event_ledger"]["applied_event_ids"].count("C26:WARDEN_DEFEATED") == 1, "%s: one victory event" % label)
    check(won and s1["player"]["currency"] >= coins0 + 200 - coins0 // 2, "%s: victory coins granted" % label,
          "%s -> %s (a defeat may drop some coins first)" % (coins0, s1["player"]["currency"]))
    with open(os.path.join(out, "hits-%s.json" % label), "w", encoding="utf-8") as f:
        json.dump(g.hits, f)
    # Refresh + Continue: the victory was persisted before anything advanced.
    g.p.reload()
    g.p.locator("#start").click(timeout=15000)
    g.p.locator("#status").wait_for(state="hidden", timeout=60000)
    g.wait(1200)
    g.click(w.TITLE["continue"])
    g.wait(2500)
    s = g.qa()
    check(s is not None and s["area"] == "tower_core" and "boss" not in s, "%s: after refresh the Warden stays defeated" % label)
    g.key("Escape")
    s2, _ = g.export("save-52-%s-reloaded" % label)
    check(s2["world"]["boss_defeated"] is True and s2["world"]["fast_travel_unlocked"] is True, "%s: victory persisted" % label)
    g.close()


def run_flag(pw, exe, profile, out, fixtures):
    """R8-05: the observation hook is on only for ?qa_observe=1 exactly."""
    data = open(os.path.join(fixtures, "route_forest_archive_warrior.json"), "rb").read()
    seen = {}
    for label, query in [("none", ""), ("zero", "?qa_observe=0"), ("one", "?qa_observe=1")]:
        g = QaGame(pw, exe, tempfile.mkdtemp(prefix="profile-flag-%s-" % label, dir=out), out)
        g.p.goto(w.URL + query)
        g.p.locator("#start").click(timeout=15000)
        g.p.locator("#status").wait_for(state="hidden", timeout=60000)
        g.wait(1200)
        g.import_file(w.TITLE["import"], "route.json", data)
        g.wait(2000)
        seen[label] = g.qa() is not None
        g.close()
    check(not seen["none"] and not seen["zero"] and seen["one"], "R8-05: observation only with ?qa_observe=1", str(seen))


def _start_plan(g, index):
    g.walk_to(208, fight=False)
    g.p.keyboard.press("e")
    g.wait(600)
    g.choose(index)          # intro lines (first visit) -> plan menu
    g.choose(0)              # cost -> "adopt"
    g.advance()              # procedure note


def run_endings(pw, exe, profile_root, out, fx_w, fx_m, fx_3):
    # E01 STABILIZE (Mage), with one wrong notch first.
    g = QaGame(pw, exe, tempfile.mkdtemp(prefix="profile-e01-", dir=profile_root), out)
    g.boot()
    g.import_file(w.TITLE["import"], "won.json", open(os.path.join(fx_m, "route_core_won.json"), "rb").read())
    g.wait(2500)
    _start_plan(g, 0)
    g.use(336)
    g.choose(0)              # notch 1: wrong for STABILIZE
    g.advance()
    g.use(336)
    g.choose(1)              # notch 2
    g.advance()
    g.use(464)
    g.choose(2)              # line B notch 3 -> resolution
    g.wait(800)
    g.advance(80)
    g.wait(3000)
    g.choose(1)              # Round 9: the chamber reloads into the C29 pendant prompt (do not touch)
    g.advance(40)
    g.shot("60-e01-keyboard")
    g.key("Escape")
    s, _ = g.export("save-60-e01")
    f = s["world"]["flags"]
    check(f.get("RESOLUTION_STABILIZE") is True and f.get("BELL_RHYTHM_RESTORED") is True and s["world"]["fast_travel_unlocked"] is True,
          "E01 STABILIZE by keyboard (wrong notch reset, then lines A/B)")
    check(s["event_ledger"]["applied_event_ids"].count("E:RESOLUTION") == 1, "E01: one resolution event")
    g.close()
    # E02 ISOLATE (Warrior): partial progress survives refresh; then travel out.
    g = QaGame(pw, exe, tempfile.mkdtemp(prefix="profile-e02-", dir=profile_root), out)
    g.boot()
    g.import_file(w.TITLE["import"], "won.json", open(os.path.join(fx_w, "route_core_won.json"), "rb").read())
    g.wait(2500)
    _start_plan(g, 1)
    g.use(592)               # bolt first: blocked
    g.advance()
    g.use(688)               # relay bridge
    g.advance()
    g.save_refresh_continue()
    g.key("Escape")
    mid, _ = g.export("save-61-e02-mid")
    check(mid["world"]["flags"].get("PLAN_ISOLATE") is True and mid["world"]["flags"].get("BRIDGE_REMOVED") is True
          and not mid["world"]["flags"].get("RESOLUTION_7"), "E02: plan and pulled bridge survive refresh + Continue")
    g.click(w.PAUSE["resume"])
    g.use(592)               # bolt -> resolution
    g.wait(800)
    g.advance(80)
    g.wait(3000)
    g.choose(1)              # Round 9: the chamber reloads into the C29 pendant prompt (do not touch)
    g.advance(40)
    g.shot("62-e02-keyboard")
    g.key("Escape")
    s, _ = g.export("save-62-e02")
    f = s["world"]["flags"]
    check(f.get("RESOLUTION_ISOLATE") is True and f.get("LOCAL_NODE_ISOLATED") is True and s["world"]["fast_travel_unlocked"] is True,
          "E02 ISOLATE by keyboard; travel stays unlocked")
    g.click(w.PAUSE["resume"])
    g.use(48)                # back to the bay
    g.wait(2500)
    g.walk_to(48, seconds=120)
    g.p.keyboard.press("e")  # out through the hatch
    g.wait(2500)
    g.use(272)               # forecourt pillar
    g.choose(0)              # town gate
    g.wait(3500)
    g.key("Escape")
    t, _ = g.export("save-63-e02-travel")
    check(t["player"]["area"] == "town", "after E02: fixed-node travel forecourt -> town gate", t["player"]["area"])
    g.close()
    # E03 PRESERVE (three routes): fetch A-Che's card on foot, lines, ring with one reset.
    g = QaGame(pw, exe, tempfile.mkdtemp(prefix="profile-e03-", dir=profile_root), out)
    g.boot()
    g.import_file(w.TITLE["import"], "won3.json", open(os.path.join(fx_3, "route_core_won.json"), "rb").read())
    g.wait(2500)
    g.walk_to(208, fight=False)
    g.p.keyboard.press("e")
    g.wait(600)
    g.choose(2)              # PRESERVE without the card: explains what is missing
    g.choose(3)              # leave
    g.advance()
    g.use(48)                # to the bay
    g.wait(2500)
    g.walk_to(600, seconds=120)
    g.p.keyboard.press("a")  # face A-Che (watch room, x560)
    g.wait(100)
    g.p.keyboard.press("e")
    g.wait(800)
    g.advance()
    g.key("Escape")
    card, _ = g.export("save-64-card")
    check(card["world"]["flags"].get("CALIBRATION_SUPPORT") is True, "E03: calibration card from A-Che in person")
    g.click(w.PAUSE["resume"])
    g.walk_to(2480, seconds=120)
    g.p.keyboard.press("e")  # core door
    g.wait(2500)
    _start_plan(g, 2)
    g.use(336)
    g.choose(0)              # line A notch 1
    g.advance()
    g.use(464)
    g.choose(2)              # line B notch 3
    g.advance()
    g.use(816)               # record ring
    g.choose(0)              # outer
    g.choose(0)              # outer again: wrong -> safe reset
    g.advance()
    g.use(816)
    g.choose(0)
    g.choose(1)
    g.choose(2)              # outer, middle, inner -> resolution
    g.wait(800)
    g.advance(80)
    g.wait(3000)
    g.choose(1)              # Round 9: the chamber reloads into the C29 pendant prompt (do not touch)
    g.advance(40)
    g.shot("65-e03-keyboard")
    g.key("Escape")
    s, _ = g.export("save-65-e03")
    f = s["world"]["flags"]
    check(f.get("RESOLUTION_PRESERVE") is True and f.get("RECORDS_PRESERVED") is True and f.get("RING_RESET_SEEN") is True,
          "E03 PRESERVE by keyboard (ring safe reset, then outer -> inner)")
    check(s["world"]["fast_travel_unlocked"] is True, "E03: travel stays unlocked")
    g.close()


def _export(g, name):
    g.key("Escape")
    s, _ = g.export(name)
    g.click(w.PAUSE["resume"])
    return s


def _flags(s):
    return s["world"]["flags"]


def run_last_step(pw, exe, profile_root, out, fx):
    """R9-01 in the release build: refresh while the final step's acknowledgement
    is open (after a queued autosave had time to fire), Continue, finish."""
    g = QaGame(pw, exe, tempfile.mkdtemp(prefix="profile-last-", dir=profile_root), out)
    g.boot()
    g.import_file(w.TITLE["import"], "won.json", open(os.path.join(fx, "route_core_won.json"), "rb").read())
    g.wait(2500)
    _start_plan(g, 1)        # ISOLATE
    g.use(688)               # relay bridge
    g.advance()
    g.walk_to(592)
    g.p.keyboard.press("e")  # bolt: its acknowledgement line opens
    g.wait(500)
    s = g.qa()
    on_ack = bool(s and s["busy"] and s.get("mode") == "line")
    g.wait(3500)             # any queued autosave fires now
    g.shot("80-last-step-ack")
    g.p.reload()
    g.p.locator("#start").click(timeout=15000)
    g.p.locator("#status").wait_for(state="hidden", timeout=60000)
    g.wait(1200)
    g.click(w.TITLE["continue"])
    g.wait(2500)
    mid = _export(g, "save-80-after-refresh")
    f = _flags(mid)
    check(on_ack and f.get("PLAN_ISOLATE") is True and f.get("BRIDGE_REMOVED") is True and not f.get("BOLT_LOCKED")
          and not f.get("RESOLUTION_7"), "R9-01: refresh at the final acknowledgement leaves the last step undone (no stranded state)")
    g.use(592)               # redo the bolt
    g.wait(800)
    g.advance(80)
    g.wait(3000)
    g.choose(1)              # the chamber reloads into C29: do not touch
    g.advance(40)
    done = _export(g, "save-81-resolved")
    check(_flags(done).get("RESOLUTION_ISOLATE") is True and done["event_ledger"]["applied_event_ids"].count("E:RESOLUTION") == 1,
          "R9-01: the redone step resolves exactly once")
    g.close()


class Abort(Exception):
    """A prerequisite failed: later checks of this run would be meaningless."""


def need(ok, label, detail=""):
    check(ok, label, detail)
    if not ok:
        raise Abort(label)


def _area(g):
    s = g.qa()
    return s["area"] if s else ""


def _wait_until(g, cond, seconds, step=250):
    """Polls the read-only snapshot; advances plain lines meanwhile (never a choice)."""
    t0 = time.time()
    while time.time() - t0 < seconds:
        s = g.qa()
        if s and s.get("line"):
            g.last_line = s["line"]
        if s and cond(s):
            return True
        if s and s["busy"] and s.get("mode") == "line":
            g.p.keyboard.press("Enter")
        g.wait(step)
    s = g.qa()
    return bool(s and cond(s))


def _walking(s, npc):
    return any(f.startswith("EN_ROUTE:%s:" % npc) for f in s.get("flags", []))


def _press_into(g, area, label):
    """E at a door; if a nearby NPC took the key instead (a talk), finish it and retry."""
    for _ in range(3):
        g.p.keyboard.press("e")
        if _wait_until(g, lambda s: s["area"] == area, 6):
            return True
        g.advance(40)
    return False


def _travel(g, x, index, label):
    """E at a travel pillar, then pick `index` only in the travel menu itself
    (its question is TRAVEL-X-ASK). A talk with an NPC standing close by that
    took the key instead is finished, and the pillar used again."""
    for attempt in range(3):
        need(g.walk_to(x, tol=4, seconds=60, answer_choices=False), "%s: to the travel pillar" % label)
        g.last_line = ""
        pre = g.qa() or {}
        g.p.keyboard.press("e")
        g.wait(500)              # let the key reach the game before reading its answer
        _wait_until(g, lambda s: s.get("mode") == "choice", 6)
        s = g.qa()
        opened = bool(s and s.get("mode") == "choice" and g.last_line == "TRAVEL-X-ASK")
        if attempt == 0:  # R11-03: the FIRST press is what counts; a retry is never a first-press pass
            # R14: where that press went (target at the press frame, control lock, outcome).
            seen = {"before": {k: pre.get(k) for k in ("pframe", "target", "control", "busy", "mode", "x")},
                    "press": (s or {}).get("interact"), "line": g.last_line}
            results.append({"ok": True, "info": True, "check": "%s: first pillar press record" % label, "detail": json.dumps(seen, ensure_ascii=False)})
            check(opened, "%s: first E at the pillar opens travel" % label, g.last_line + " " + json.dumps(seen, ensure_ascii=False))
        if opened:
            return g.choose(index)
        results.append({"ok": True, "info": True, "check": "%s: the pillar key reached something else first" % label, "detail": g.last_line})
        for _ in range(20):      # finish that conversation (first option on any choice)
            s = g.qa()
            if not s or not s["busy"]:
                break
            g.p.keyboard.press("Escape" if s.get("mode") == "input" else "Enter")
            g.wait(300)
    return False


def _archive_round_trip(g, label, choice_on_return=False):
    """Into the archive and back: both area changes are asserted. With
    choice_on_return the run stops at the open choice (the caller answers)."""
    need(g.walk_to(58 * 32 + 16, tol=6, seconds=90), "%s: walk to the archive door" % label)  # to_archive is at tile 58
    need(_press_into(g, "archive", label), "%s: entered the archive" % label, _area(g))
    g.advance()
    need(g.walk_to(48, seconds=90, answer_choices=False), "%s: walk back to the archive exit" % label)
    g.p.keyboard.press("e")
    need(_wait_until(g, lambda s: s["area"] == "town", 15), "%s: back in town" % label, _area(g))
    g.wait(800)
    if not choice_on_return:
        g.advance(80)


def _companion_near(g):
    s = g.qa()
    x = s.get("npcs", {}).get("NPC_LING") if s else None
    return x is not None and abs(x - s["x"]) < 160


def run_epilogue(pw, exe, profile_root, out, fixture, label, resolve, tell_ling=False, c31_picks=(0,), expect_path=None, interrupt_c32=False):
    """C28-C32 by keyboard from a real-route save. Every prerequisite is asserted
    and a failed one ends this run (recorded), never silently continues."""
    g = QaGame(pw, exe, tempfile.mkdtemp(prefix="profile-epi-%s-" % label, dir=profile_root), out)
    path = ""
    try:
        path = _epilogue_steps(g, label, fixture, resolve, tell_ling, c31_picks, expect_path, interrupt_c32)
    except Abort as e:
        results.append({"ok": False, "check": "%s: run stopped after a failed prerequisite" % label, "detail": str(e)})
    g.close()
    return path


def _epilogue_steps(g, label, fixture, resolve, tell_ling, c31_picks, expect_path, interrupt_c32):
    g.boot()
    g.import_file(w.TITLE["import"], "save.json", open(fixture, "rb").read())
    g.wait(2500)
    if resolve:
        _start_plan(g, 1)        # ISOLATE
        g.use(688)
        g.advance()
        g.use(592)
        g.wait(800)
        g.advance(80)
        g.wait(3000)
        g.choose(1)              # C29: do not touch the crystal (near-field echo)
        g.advance(40)
    p = _export(g, "save-82-%s-pendant" % label)
    need(_flags(p).get("PENDANT_8") is True, "%s: C29 pendant once after the resolution" % label)
    g.use(48)                    # to the bay
    need(_wait_until(g, lambda s: s["area"] == "tower_inner", 15), "%s: into the bay" % label, _area(g))
    need(g.walk_to(48, seconds=120, answer_choices=False), "%s: to the hatch" % label)
    g.p.keyboard.press("e")      # out through the hatch
    need(_wait_until(g, lambda s: s["area"] == "tower", 15), "%s: out on the forecourt" % label, _area(g))
    g.advance(40)
    need(g.walk_to(272, answer_choices=False), "%s: to the forecourt pillar" % label)
    g.p.keyboard.press("e")
    need(g.choose(0), "%s: travel menu" % label)  # town gate
    need(_wait_until(g, lambda s: s["area"] == "town", 15), "%s: travelled to the town gate" % label, _area(g))
    g.wait(1500)
    g.advance(40)
    a = _export(g, "save-83-%s-journey" % label)
    che = a["npcs"]["NPC_CHE"]["location_id"]
    check(che == "TOWN_BELL_TOWER_ROAD", "%s: A-Che walking home, now on the tower road" % label, che)
    g.save_refresh_continue()
    b = _export(g, "save-84-%s-journey-reloaded" % label)
    check(b["npcs"]["NPC_CHE"]["location_id"] == che and b["event_ledger"]["applied_event_ids"] == a["event_ledger"]["applied_event_ids"],
          "%s: refresh + Continue neither advances nor restarts the journey" % label)
    if tell_ling:
        for _ in range(3):       # her body may move while an incidental scene plays: re-read it
            s = g.qa()
            lx = s.get("npcs", {}).get("NPC_LING") if s else None
            need(lx is not None, "%s: Ling is in town" % label)
            need(g.walk_to(lx, tol=4, seconds=90), "%s: walk to Ling" % label)
            g.p.keyboard.press("e")
            g.wait(600)
            g.advance(40)
            if g.flag("LING_KNOWS_CHE_ALIVE"):
                break
        need(g.flag("LING_KNOWS_CHE_ALIVE") and g.flag("LING_PROMISE_KEPT"), "%s: told Ling in person (the C02 promise kept)" % label)
    _archive_round_trip(g, label, choice_on_return=True)   # A-Che's last leg starts as Lian returns
    ok = _wait_until(g, lambda s: s.get("mode") == "choice" or "EV_CHE_REUNION" in s.get("flags", []), 60)
    s = g.qa()
    che_x, ling_x = s.get("npcs", {}).get("NPC_CHE"), s.get("npcs", {}).get("NPC_LING")
    need(ok and s.get("mode") == "choice" and not _walking(s, "NPC_CHE") and not _walking(s, "NPC_LING"),
         "%s: the reunion prompt waits until both have really arrived" % label, "che=%s ling=%s" % (che_x, ling_x))
    check(che_x is not None and ling_x is not None and abs(che_x - ling_x) < 160, "%s: both stand in the square at the prompt" % label,
          "che=%s ling=%s" % (che_x, ling_x))
    g.choose(0)                  # attend
    g.advance(80)
    c = _export(g, "save-85-%s-reunion" % label)
    need(_flags(c).get("EV_CHE_REUNION") is True and _flags(c).get("C28_ATTENDED") is True, "%s: C28 reunion attended by keyboard" % label)
    # Ling takes the records to Qi in real time (no area change needed).
    need(_wait_until(g, lambda s: "LING_RECORDS_HANDED" in s.get("flags", []), 60), "%s: Ling handed the records to Qi after arriving" % label)
    for _ in range(4):
        if g.flag("C30_DONE"):
            break
        g.walk_to(55 * 32 + 16, tol=6, seconds=60)   # the library door (Qi's library)
        g.p.keyboard.press("e")
        g.wait(800)
        g.advance(40)
        s = g.qa()
        if s and not s["busy"] and not g.flag("C30_DONE"):
            g.p.keyboard.press("Escape")             # close a menu opened by mistake, if any
            g.wait(300)
            if g.qa() is not None:
                g.p.keyboard.press("Escape")
                g.wait(300)
    need(g.flag("C30_DONE"), "%s: C30 last public record" % label)
    need(_wait_until(g, lambda s: not _walking(s, "NPC_LING") and abs((s.get("npcs", {}).get("NPC_LING") or -999) - (4 * 32 + 16)) < 120, 90),
         "%s: Ling has really arrived at the town gate" % label, str(g.qa().get("npcs")))
    need(not g.flag("PROMISE_9"), "%s: C31 not started before Lian comes" % label)
    for _ in range(4):           # walk to the bridge; only C31's own question stops the walk
        g.last_line = ""
        reached = g.walk_to(208, seconds=90, answer_choices=False)
        s = g.qa()
        if s and s.get("mode") == "choice" and g.last_line != "C31-X-ASK":
            results.append({"ok": True, "info": True, "check": "incidental choice answered on the way to the bridge", "detail": g.last_line})
            g.p.keyboard.press("Enter")
            g.wait(400)
            continue
        if reached or (s and s.get("mode") == "choice"):
            break
    need(_wait_until(g, lambda s: s.get("mode") == "choice", 30) and g.last_line == "C31-X-ASK", "%s: C31 asks at the bridge" % label, g.last_line)
    picks = list(c31_picks)
    interrupted = False
    for _ in range(60):          # answer C31's choices with the planned picks; lines with Enter
        s = g.qa()
        if not s or not s["busy"]:
            break
        if interrupt_c32 and not interrupted and s.get("line") == "C32-01":
            interrupted = True
            g.wait(3500)         # the production autosave fires during C32-01
            g.shot("86-%s-c32-interrupted" % label)
            g.p.reload()
            g.p.locator("#start").click(timeout=15000)
            g.p.locator("#status").wait_for(state="hidden", timeout=60000)
            g.wait(1200)
            g.click(w.TITLE["continue"])
            g.wait(1500)
            s2 = g.qa()
            check(s2 is not None and s2.get("line") in ("C32-01", "C31-X-COMPANION") and "PROMISE_9" in s2.get("flags", [])
                  and "FREE_EXPLORE_10" not in s2.get("flags", []),
                  "R10-01 %s: after refresh + Continue the pending C32 resumes by itself" % label, str(s2 and s2.get("line")))
            continue
        if s.get("mode") == "choice":
            g.choose(picks.pop(0) if picks else 1)
        else:
            g.p.keyboard.press("Enter")
            g.wait(300)
    g.wait(1500)
    g.shot("87-%s-c32" % label)
    d = _export(g, "save-87-%s-promise" % label)
    f = _flags(d)
    path = next((k for k in ["P", "R", "I_ACCEPT", "I_DECLINE", "N"] if f.get("PROMISE_PATH_" + k)), "")
    ledger = d["event_ledger"]["applied_event_ids"]
    need(f.get("C30_DONE") is True and f.get("PROMISE_9") is True and f.get("FREE_EXPLORE_10") is True and path != ""
         and ledger.count("C31:PROMISE") == 1 and ledger.count("C32:FREE") == 1,
         "%s: C31 by keyboard (path %s) then C32 free exploration, each once" % (label, path))
    if interrupt_c32:
        check(interrupted, "R10-01 %s: the refresh happened at C32-01" % label)
    if expect_path:
        check(path == expect_path, "%s: C31 path %s as these choices earn" % (label, expect_path), path)
    check(not any(e.startswith("FIXTURE:") for e in ledger) or label == "companion-rule",
          "%s: no rule-setup event in this save" % label)
    print("  [web epilogue %s] path=%s trust_ling=%s companion=%s" % (label, path, d["npcs"]["NPC_LING"]["trust_hidden"], f.get("COMPANION_JOINED")))
    if f.get("COMPANION_JOINED"):
        check(_companion_near(g), "%s: the companion stands beside Lian" % label)
        _archive_round_trip(g, label)
        check(_companion_near(g), "%s: she came to the archive and back" % label)
        g.save_refresh_continue()
        g.wait(800)
        check(_companion_near(g), "%s: after refresh + Continue she is beside Lian" % label)
    need(_travel(g, 208, 0, label), "%s: travel menu after the epilogue" % label)   # town gate pillar: travel on
    need(_wait_until(g, lambda s: s["area"] != "town", 15), "%s: post-epilogue travel works" % label, _area(g))
    t = _export(g, "save-88-%s-explore" % label)
    check(_flags(t).get("FREE_EXPLORE_10") is True and t["world"]["fast_travel_unlocked"] is True, "%s: travelled with the chapter complete" % label, t["player"]["area"])
    if f.get("COMPANION_JOINED"):
        check(_companion_near(g), "%s: she travelled too" % label)
    return path


def run_old_ending_import(pw, exe, profile_root, out, fixture_path):
    """A Round 8 ending save (exported by the a36e813 build) continues."""
    g = QaGame(pw, exe, tempfile.mkdtemp(prefix="profile-old-end-", dir=profile_root), out)
    g.boot()
    g.import_file(w.TITLE["import"], "old.json", open(fixture_path, "rb").read())
    g.wait(2500)
    g.advance(40)
    g.use(48)
    g.wait(3000)
    s = _export(g, "save-89-old-ending-continued")
    check(_flags(s).get("RESOLUTION_STABILIZE") is True and _flags(s).get("CHE_RESTED_1") is True and s["player"]["area"] == "tower_inner",
          "Round 8 E01 save imported and continues into the epilogue")
    g.close()


def run_focus(pw, exe, profile, out, fixtures):
    """Headed: hold D, switch to another tab (real blur), come back; no stuck key."""
    g = QaGame(pw, exe, profile, out, headless=False)
    g.ctx.add_init_script("""(() => { window.__qa_focus = [];
        addEventListener('blur', () => __qa_focus.push('blur'));
        addEventListener('focus', () => __qa_focus.push('focus'));
        document.addEventListener('visibilitychange', () => __qa_focus.push('vis:' + document.visibilityState)); })();""")
    # Playwright emulates focus by default (every page stays "focused"); turn
    # that off so switching tabs produces the browser's real blur events.
    g.ctx.new_cdp_session(g.p).send("Emulation.setFocusEmulationEnabled", {"enabled": False})
    g.boot()
    g.import_file(w.TITLE["import"], "route.json", open(os.path.join(fixtures, "route_forest_archive_warrior.json"), "rb").read())
    g.wait(2500)
    g.p.bring_to_front()
    g.p.mouse.click(480, 300)  # a real click gives the canvas focus
    g.wait(300)
    x0 = g.qa()["x"]
    g.p.keyboard.down("a")
    g.wait(500)
    # A second, separate browser window takes the OS focus (a real switch).
    other_browser = pw.chromium.launch(executable_path=exe, headless=False)
    other = other_browser.new_page()
    other.goto("about:blank")
    other.bring_to_front()
    g.wait(1500)
    other_browser.close()
    g.p.bring_to_front()
    g.p.mouse.click(480, 300)
    g.wait(800)
    focus_log = g.p.evaluate("window.__qa_focus")
    blur_seen = "blur" in focus_log or "vis:hidden" in focus_log
    x1 = g.qa()["x"]
    g.wait(1200)
    x2 = g.qa()["x"]
    g.p.keyboard.up("a")
    results.append({"ok": True, "info": True, "check": "focus: page events observed", "detail": str(focus_log)})
    if blur_seen:
        check(x1 < x0 - 20, "held A moved Lian before the switch", "%s -> %s" % (x0, x1))
        check(abs(x2 - x1) < 4, "after a real focus loss the held key does not keep Lian walking", "%s -> %s" % (x1, x2))
    else:
        results.append({"ok": True, "not_tested": True, "check": "focus loss with a held key (no real blur/visibility event could be produced)",
                        "detail": "headed Chrome, focus emulation off, tab switch + second browser window; events: " + str(focus_log)})
    g.close()


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--build", required=True)
    ap.add_argument("--out", required=True)
    ap.add_argument("--browser", default="chrome", choices=sorted(w.EXES))
    ap.add_argument("--fixtures", default=os.path.join("build", "r7-evidence", "web-fixture"))
    ap.add_argument("--mage-fixtures", default=os.path.join("build", "r7-evidence", "web-fixture-mage"))
    ap.add_argument("--three-fixtures", default=os.path.join("build", "r8-evidence", "web-fixture-three"))
    ap.add_argument("--endings-only", action="store_true")
    ap.add_argument("--epilogue-only", action="store_true")
    ap.add_argument("--skip-epilogue", action="store_true")
    ap.add_argument("--companion-fixture", default=os.path.join("build", "r9-evidence", "web-fixture-companion", "route_companion.json"))
    ap.add_argument("--natural-fixture", default=os.path.join("build", "r10-evidence", "web-fixture-natural", "route_natural.json"))
    ap.add_argument("--epilogue-labels", default="", help="comma list: only these epilogue runs (solo,natural,natural-proposal,companion-rule)")
    ap.add_argument("--boss-only", choices=["warrior", "mage", "both"], help="rerun only the Warden fight(s)")
    ap.add_argument("--focus", action="store_true")
    ap.add_argument("--focus-only", action="store_true", help="run only the headed focus-loss check")
    a = ap.parse_args()
    out = os.path.abspath(os.path.join(a.out, a.browser))
    os.makedirs(out, exist_ok=False)
    srv = subprocess.Popen([sys.executable, "-m", "http.server", "8060", "--bind", "127.0.0.1",
                            "--directory", os.path.abspath(a.build)], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    time.sleep(1.5)
    exe = w.EXES[a.browser]
    try:
        with sync_playwright() as pw:
            if a.boss_only:
                if a.boss_only in ("warrior", "both"):
                    run_boss(pw, exe, tempfile.mkdtemp(prefix="profile-boss-w-", dir=out), out, os.path.abspath(a.fixtures), "warrior")
                if a.boss_only in ("mage", "both"):
                    run_boss(pw, exe, tempfile.mkdtemp(prefix="profile-boss-m-", dir=out), out, os.path.abspath(a.mage_fixtures), "mage")
                a.focus_only = True  # nothing else in this run
            if not a.focus_only and not a.skip_epilogue:
                run_last_step(pw, exe, out, out, os.path.abspath(a.fixtures))
                only = [x for x in a.epilogue_labels.split(",") if x]
                runs = [("solo", os.path.join(os.path.abspath(a.fixtures), "route_core_won.json"), True, dict(c31_picks=(0,), expect_path="R", interrupt_c32=True)),
                        ("natural", os.path.abspath(a.natural_fixture), False, dict(tell_ling=True, c31_picks=(0, 1), expect_path="P", interrupt_c32=True)),
                        ("natural-proposal", os.path.abspath(a.natural_fixture), False, dict(tell_ling=True, c31_picks=(1, 0, 1), expect_path="I_ACCEPT")),
                        ("companion-rule", os.path.abspath(a.companion_fixture), False, dict(c31_picks=(0, 1), expect_path="P"))]
                for label, fx, resolve, kw in runs:
                    if not only or label in only:
                        run_epilogue(pw, exe, out, out, fx, label, resolve, **kw)
                run_old_ending_import(pw, exe, out, out, os.path.join(os.getcwd(), "game", "tests", "fixtures", "save_ending_e01_a36e813.json"))
            if not a.focus_only and not a.epilogue_only:
                run_flag(pw, exe, out, out, os.path.abspath(a.fixtures))
                run_endings(pw, exe, out, out, os.path.abspath(a.fixtures), os.path.abspath(a.mage_fixtures), os.path.abspath(a.three_fixtures))
            if not a.focus_only and not a.endings_only and not a.epilogue_only:
                run_c23(pw, exe, tempfile.mkdtemp(prefix="profile-c23-", dir=out), out, os.path.abspath(a.fixtures))
                run_boss(pw, exe, tempfile.mkdtemp(prefix="profile-boss-w-", dir=out), out, os.path.abspath(a.fixtures), "warrior")
                run_boss(pw, exe, tempfile.mkdtemp(prefix="profile-boss-m-", dir=out), out, os.path.abspath(a.mage_fixtures), "mage")
            if (a.focus or a.focus_only) and not a.boss_only:
                run_focus(pw, exe, tempfile.mkdtemp(prefix="profile-focus-", dir=out), out, os.path.abspath(a.fixtures))
    except Exception as e:  # a crash is a failure, never a pass
        check(False, "script completed", repr(e))
    finally:
        srv.terminate()
    pageerrors = [e for e in events if e[0] == "pageerror"]
    check(not pageerrors, "no uncaught page errors", str(pageerrors[:3]))
    script_err = [e for e in events if e[0] == "console" and ("SCRIPT ERROR" in e[2] or "USER SCRIPT ERROR" in e[2])]
    check(not script_err, "no Godot script errors", str(script_err[:3]))
    with open(os.path.join(out, "results.json"), "w", encoding="utf-8") as f:
        json.dump({"browser": a.browser, "build": a.build, "results": results, "events": events}, f, ensure_ascii=False, indent=1)
    failed = [r for r in results if not r["ok"]]
    nt = [r for r in results if r.get("not_tested") or r.get("info")]
    for r in results:
        tag = "NOT TESTED " if r.get("not_tested") else ("INFO " if r.get("info") else ("PASS " if r["ok"] else "FAIL "))
        print(tag + r["check"] + (("  [" + r["detail"] + "]") if r.get("detail") else ""))
    print("BOSS BROWSER CHECKS: %d run, %d passed, %d failed, %d not tested/info"
          % (len(results) - len(nt), len(results) - len(failed) - len(nt), len(failed), len(nt)))
    return 1 if failed or not results else 0


if __name__ == "__main__":
    sys.exit(main())
