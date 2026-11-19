"""Scripted real-browser audio check of an exported Web build (Chrome or Edge).

Usage (from the project root):
    python -X utf8 -I tools/web_audio_check.py --build build/<web-dir> --out build/<new-evidence-dir> [--browser chrome|edge]

What it measures, in a NEW browser profile under --out (the player's real
browser profile and saves are never touched):
* the browser's autoplay rule is the strict one (sound only after the user
  acts on the page): no audio context runs before the first click;
* after the click: the game's audio context is "running" and its clock moves;
* a real signal reaches the speakers: every node the game connects to the
  output is also tapped by an AnalyserNode, and its RMS level is read
  (headless browsers still render audio; nothing is played aloud);
* the title theme, then (after importing a saved game standing in the town)
  the town track and its two rain layers, and footsteps on stone, as the game reports them in the read-only ?qa_observe=1 snapshot;
* the Settings mute switch, reached by keyboard, silences the output, and
  switching it back restores it;
* no page errors.
This is scripted automation; whether it SOUNDS right is a human check.
"""
import argparse, json, os, subprocess, sys, tempfile, time
sys.dont_write_bytecode = True  # no __pycache__ in the repository
from playwright.sync_api import sync_playwright

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from web_browser_check import EXES, TITLE, PAUSE, Game, check, results, events  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TOWN_SAVE = os.path.join(ROOT, "game", "tests", "fixtures", "save_forest_milestone_4f0e540.json")  # area: town
URL = "http://127.0.0.1:8060/?qa_observe=1"
SILENT = 1e-4

TAP = """(() => {
  const Orig = window.AudioContext || window.webkitAudioContext;
  window.__aq = {ctxs: [], created: []};
  if (!Orig) return;
  const Patched = function (...args) {
    const c = new Orig(...args);
    window.__aq.ctxs.push(c);
    window.__aq.created.push({t: Math.round(performance.now()), state: c.state,
      activated: navigator.userActivation ? navigator.userActivation.hasBeenActive : null});
    c.__an = c.createAnalyser();
    c.__an.fftSize = 2048;
    return c;
  };
  Patched.prototype = Orig.prototype;
  window.AudioContext = Patched;
  window.webkitAudioContext = Patched;
  const connect = AudioNode.prototype.connect;
  AudioNode.prototype.connect = function (dest, ...rest) {
    const r = connect.call(this, dest, ...rest);
    try {
      if (dest instanceof AudioDestinationNode && this.context.__an && this !== this.context.__an)
        connect.call(this, this.context.__an);
    } catch (e) {}
    return r;
  };
  window.__audio_state = () => window.__aq.ctxs.map(c => ({state: c.state, time: c.currentTime}));
  window.__audio_rms = () => {
    let m = 0;
    for (const c of window.__aq.ctxs) {
      const b = new Float32Array(c.__an.fftSize);
      c.__an.getFloatTimeDomainData(b);
      let s = 0;
      for (const v of b) s += v * v;
      m = Math.max(m, Math.sqrt(s / b.length));
    }
    return m;
  };
})();"""


class AudioGame(Game):
    def __init__(self, pw, exe, profile, out):
        # Strict autoplay (what a first visit gets): sound only after a user gesture.
        self.out = out
        self.ctx = pw.chromium.launch_persistent_context(
            profile, executable_path=exe, headless=True, viewport={"width": 960, "height": 540},
            accept_downloads=True, args=["--autoplay-policy=document-user-activation-required"])
        self.p = self.ctx.pages[0]
        self.ctx.add_init_script(TAP)
        self.pending_file = None
        self.chooser_ids = []
        self.p.on("filechooser", self._on_chooser)
        self.p.on("console", lambda m: events.append(["console", m.type, m.text]))
        self.p.on("pageerror", lambda e: events.append(["pageerror", str(e)]))

    def rms(self, samples=12, gap=120):
        best = 0.0
        for _ in range(samples):
            best = max(best, float(self.p.evaluate("window.__audio_rms ? window.__audio_rms() : 0")))
            self.wait(gap)
        return best

    def qa(self):
        return self.p.evaluate("window.__eor_qa || null")


def run(pw, exe, out):
    g = AudioGame(pw, exe, tempfile.mkdtemp(prefix="profile-", dir=out), out)
    g.p.goto(URL)
    g.wait(2500)
    st = g.p.evaluate("window.__audio_state()")
    check(not any(s["state"] == "running" for s in st), "no running audio before the first click", json.dumps(st))
    g.p.locator("#start").click(timeout=15000)
    g.p.locator("#status").wait_for(state="hidden", timeout=60000)
    g.wait(4000)
    st = g.p.evaluate("window.__audio_state()")
    created = g.p.evaluate("window.__aq.created")
    check(any(s["state"] == "running" and s["time"] > 1.0 for s in st), "after the click the game's audio runs", json.dumps(st))
    check(all(c["activated"] for c in created), "audio context created only after user activation", json.dumps(created))
    level = g.rms()
    check(level > SILENT, "title theme reaches the output (RMS %.5f)" % level)
    g.shot("01-title-with-music")
    # A save standing in the town: town track + heavy rain and rain on water.
    with open(TOWN_SAVE, "rb") as f:
        g.import_file(TITLE["import"], "town.json", f.read())
    g.wait(4000)
    q = g.qa()
    audio = (q or {}).get("audio", {})
    check(q is not None and q.get("area") == "town", "town save loaded", json.dumps(q)[:300] if q else "no snapshot")
    check(audio.get("music") == "town" and audio.get("music_playing"), "town track playing", json.dumps(audio))
    check(sorted(audio.get("ambience", [])) == ["rain_heavy", "rain_water"], "town rain layers", json.dumps(audio))
    level = g.rms()
    check(level > SILENT, "town sound reaches the output (RMS %.5f)" % level)
    # Footsteps: walk right for a second.
    g.key("d", hold_ms=1200)
    g.wait(200)
    hist = (g.qa() or {}).get("audio", {}).get("history", [])
    check("step_stone" in hist, "footsteps on the stone street", json.dumps(hist))
    g.shot("02-town")
    # Mute through the real Settings panel: Esc -> Settings; focus starts on Back;
    # Up x3 reaches "Mute all sound" (Back <- gateway <- AI <- Mute).
    g.key("Escape")
    g.click(PAUSE["settings"])
    g.wait(600)
    for _ in range(3):
        g.key("ArrowUp")
    g.shot("03-settings-mute-focused")
    g.key("Enter")
    g.wait(1500)
    muted = g.rms()
    g.shot("04-muted")
    check(muted <= SILENT, "Mute all sound silences the output (RMS %.6f)" % muted)
    g.key("Enter")
    g.wait(1500)
    level = g.rms()
    check(level > SILENT, "unmuting brings it back (RMS %.5f)" % level)
    errors = [e for e in events if e[0] == "pageerror"]
    check(not errors, "no page errors", json.dumps(errors)[:400])
    g.ctx.close()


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
    time.sleep(1.5)
    try:
        with sync_playwright() as pw:
            run(pw, EXES[a.browser], out)
    except Exception as e:  # a crash is a failure, never a pass
        check(False, "script completed", repr(e))
    finally:
        srv.terminate()
    with open(os.path.join(out, "results.json"), "w", encoding="utf-8") as f:
        json.dump({"browser": a.browser, "build": a.build, "results": results, "events": events}, f,
                  ensure_ascii=False, indent=1)
    failed = [r for r in results if not r["ok"]]
    print("AUDIO BROWSER CHECKS: %d run, %d passed, %d failed" % (len(results), len(results) - len(failed), len(failed)))
    return 1 if failed or not results else 0


if __name__ == "__main__":
    sys.exit(main())
