"""R25 quest log, played in a real browser (Chrome, headless, a NEW profile).

Usage (from the project root, the Web build already served on 127.0.0.1:8060):
    python -I tools/web_r25_quest_check.py --save build/<save>.json --out build/<new-dir>
        [--click-entry X,Y --click-track X,Y]

The save is imported from the title screen (a town save after the mine
evidence, Lian near the smithy). Then, by keyboard: walk to A-Che's cabinet and
take the tool roll (a side quest is taken on), O opens the quest log, select it,
Enter tracks it, O closes; the trail, Yan's marker and the HUD line must follow
it; walk to Yan and hand it over; the guide must fall back to the main quest on
its own. With --click-entry/--click-track (canvas pixels) the mouse picks a
quest and presses Track. State is read from the opt-in observer
(?qa_observe=1, window.__eor_qa); screenshots go to --out.
This is scripted automation, not a human playtest.
"""
import argparse, json, os, sys, time
from playwright.sync_api import sync_playwright

EXE = "C:/Program Files/Google/Chrome/Application/chrome.exe"
URL = "http://127.0.0.1:8060/?qa_observe=1"
IMPORT_Y = 352
results = []


def check(ok, name, detail=""):
    results.append({"ok": bool(ok), "name": name, "detail": str(detail)})
    print(("PASS " if ok else "FAIL ") + name + ("  [%s]" % (detail,) if detail else ""), flush=True)


def main():
    sys.stdout.reconfigure(encoding="utf-8")  # -I ignores PYTHONIOENCODING
    ap = argparse.ArgumentParser()
    ap.add_argument("--save", required=True)
    ap.add_argument("--out", required=True)
    ap.add_argument("--click-entry")
    ap.add_argument("--click-track")
    ap.add_argument("--zh", action="store_true", help="switch the game to Chinese in Settings first")
    a = ap.parse_args()
    os.makedirs(a.out, exist_ok=True)
    payload = open(a.save, "rb").read()
    with sync_playwright() as pw:
        ctx = pw.chromium.launch_persistent_context(os.path.join(a.out, "profile"), executable_path=EXE, headless=True,
                                                    viewport={"width": 960, "height": 540})
        p = ctx.pages[0]
        errors = []
        p.on("pageerror", lambda e: errors.append(str(e)))
        p.on("console", lambda m: errors.append(m.text) if m.type == "error" else None)
        p.on("filechooser", lambda fc: fc.set_files({"name": "qa_save.json", "mimeType": "application/json", "buffer": payload}))

        def qa():
            return p.evaluate("window.__eor_qa || null")

        def wait(ms):
            p.wait_for_timeout(ms)

        def shot(name):
            p.screenshot(path=os.path.join(a.out, name + ".png"))

        def until(cond, ms=8000):
            t = time.time()
            while time.time() - t < ms / 1000.0:
                q = qa()
                if q and cond(q):
                    return q
                wait(100)
            return qa()

        def walk_to(x, tol=14):
            q = qa()
            key = "d" if x > q["x"] else "a"
            p.keyboard.down(key)
            t = time.time()
            while time.time() - t < 15:
                q = qa()
                if (key == "d" and q["x"] >= x - tol) or (key == "a" and q["x"] <= x + tol):
                    break
                wait(30)
            p.keyboard.up(key)
            wait(400)
            return qa()

        def finish_scene(max_s=20):
            """Enter through lines (the first choice on a choice) until control is back."""
            t = time.time()
            calm = 0
            while time.time() - t < max_s:
                q = qa()
                if q["control"] and not q["paused"]:
                    calm += 1
                    if calm >= 6:
                        return True
                else:
                    calm = 0
                    p.keyboard.press("Enter")
                wait(250)
            return False

        p.goto(URL)
        p.locator("#start").click(timeout=15000)
        p.locator("#status").wait_for(state="hidden", timeout=90000)
        wait(2500)
        if a.zh:  # Settings (title, y 404), language row, Chinese; Esc back (as web_browser_check.py)
            for x, y in ((480, 404), (600, 100), (480, 148)):
                p.mouse.click(x, y)
                wait(400)
            p.keyboard.press("Escape")
            wait(600)
        p.mouse.click(480, IMPORT_Y)
        q = until(lambda q: q.get("area") == "town", 30000)
        check(q and q.get("area") == "town", "save imported: in town", q and q.get("area"))
        wait(1500)
        q = qa()
        check(q["tracked"] == "main", "nothing chosen: the main quest is tracked", q["tracked"])
        main_guide = q["guide"]
        main_hud = q["hud_quest"]
        check(main_guide and main_guide[0] < q["x"], "main quest: the trail leads west, to the archive door", (q["x"], main_guide))
        shot("01_town_main")

        # The tool roll in A-Che's cabinet: an errand is taken on.
        walk_to(73 * 32 + 16)
        p.keyboard.press("e")
        wait(600)
        ok = finish_scene()
        q = qa()
        check(ok and "N03_KIT" in q["flags"], "the cabinet: the tool roll is taken", [f for f in q["flags"] if f.startswith("N03")])
        check(q["tracked"] == "main", "taking an errand does not switch the guide by itself", q["tracked"])

        # O opens the log; down to the errand; Enter tracks it; O closes.
        p.keyboard.press("o")
        q = until(lambda q: q["quest_log"], 3000)
        check(q["quest_log"] and q["paused"], "O opens the quest log and pauses", (q["quest_log"], q["paused"]))
        shot("02_log_opened")
        # main, forest, archive, the errand (the mine is already done) -> three downs
        for _ in range(3):
            p.keyboard.press("ArrowDown")
            wait(250)
        shot("03_log_errand_selected")
        p.keyboard.press("Enter")
        wait(500)
        q = qa()
        check(q["tracked"] == "side_n03", "Enter tracks the errand", q["tracked"])
        shot("04_log_errand_tracked")
        p.keyboard.press("o")
        q = until(lambda q: not q["quest_log"] and not q["paused"], 3000)
        check(not q["quest_log"] and not q["paused"], "O closes it and play goes on")
        wait(600)
        q = qa()
        yan_x = q["npcs"].get("NPC_YAN")
        check(q["guide"] and yan_x is not None and abs(q["guide"][0] - yan_x) < 2, "the trail now leads to Yan", (q["guide"], yan_x))
        check(q["hud_quest"] != main_hud and ("岩" in q["hud_quest"] or "Yan" in q["hud_quest"]), "the HUD line follows the errand", q["hud_quest"])
        shot("05_town_tracking_yan")

        # Hand it over from a step short of Yan, where the smithy door is the
        # nearer thing to use: the tracked person must still be the one E reaches
        # (before the fix E opened the forge here).
        walk_to(q["guide"][0] - 30, tol=4)
        p.keyboard.press("e")
        wait(600)
        ok = finish_scene()
        q = qa()
        check("N03_DONE" in q["flags"], "Yan has the tool roll", [f for f in q["flags"] if f.startswith("N03")])
        check(q["tracked"] == "main", "done: the guide follows the main quest again", q["tracked"])
        check(q["hud_quest"] == main_hud, "and the HUD line is the main quest's", q["hud_quest"])
        check(q["guide"] and q["guide"][0] < q["x"], "the trail leads back to the archive door", (q["x"], q["guide"]))
        shot("06_town_back_to_main")

        p.keyboard.press("o")
        q = until(lambda q: q["quest_log"], 3000)
        wait(300)
        shot("07_log_errand_completed")
        if a.click_entry and a.click_track:
            ex, ey = map(int, a.click_entry.split(","))
            tx, ty = map(int, a.click_track.split(","))
            p.mouse.click(ex, ey)
            wait(400)
            shot("08_log_clicked_entry")
            q = qa()
            check(q["tracked"] == "main", "a click on a quest only shows it", q["tracked"])
            p.mouse.click(tx, ty)
            wait(400)
            q = qa()
            check(q["tracked"] == "site_forest", "the Track button tracks it", q["tracked"])
            shot("09_log_clicked_track")
            p.keyboard.press("Escape")
            q = until(lambda q: not q["quest_log"], 3000)
            wait(600)
            q = qa()
            check(q["guide"] and q["guide"][0] > q["x"], "the trail turns east, to the east gate", (q["x"], q["guide"]))
            shot("10_town_tracking_forest")
        else:
            p.keyboard.press("Escape")
        # The AI gateway is not running here (AI offline is expected): only other errors count.
        errors = [e for e in errors if "ERR_CONNECTION_REFUSED" not in e and "Failed to fetch" not in e]
        check(not errors, "no page errors", errors[:5])
        ctx.close()
    json.dump(results, open(os.path.join(a.out, "results.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    bad = [r for r in results if not r["ok"]]
    print("%d checks, %d failed" % (len(results), len(bad)))
    sys.exit(1 if bad else 0)


if __name__ == "__main__":
    main()
