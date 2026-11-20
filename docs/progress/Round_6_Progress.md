# Round 6 Progress Record (2026-11-15)

Basis: independent review `docs/qa/Round_5_Independent_QA.md` (baseline `4a47b27`). Commits on the existing branch (no new branch, nothing pushed or published):
`df48b7a` (R6-01, R6-02 fixes), `46d23ec` (C22–C24 tower interior).
Everything below is **scripted automation** (Godot bot; Playwright driving the real Chrome/Edge binaries headless). No human playtest happened this round.

## Status by task

| Task | Status | Notes |
|---|---|---|
| R6-01 NPC inventory consumed before validation | Fixed, regression-tested | `fill_defaults` only adds missing keys; the `ITEM_ORE_COMMON` rename now runs after `validate_structure`. `[]`, string counts (`"7"`, `"not-a-number"`), negative and fractional counts are rejected (`bad_npc_<id>`), with no engine error and no half-migrated state. The legal legacy save still migrates. Native: `test_round6_regressions.gd`. Web: the bad-inventory file (valid hash) is rejected through the game's file picker, and memory plus the IndexedDB main slot and backup hashes are unchanged. |
| R6-02 runner discarded setup errors | Fixed, self-checked | Errors logged at startup, during the `GameState` reset, or while a suite is created or freed now count as failures; nothing is cleared unread. `tools/check_runner_selfcheck.py` runs a suite whose `NEW_GAME` callback logs an error and requires a non-zero exit (PASS). |
| C22 watch room / E_T | Implemented, bot-tested, Web-tested | Two timing records plus a hand-cranked receiver; the player tunes to the 20 s second layer implied by the records (12 s and 5 s are wrong and can be retried). The rhythm is shown by the receiver lamp and a caption (■■■ □ ■■), so hearing is not required. E_T is committed once, unlocks the stair grate and adds an F/M/S-specific line for each verified route. It does **not** confirm that A-Che is alive (NAR-04). |
| C23 maintenance bay | Implemented, bot-tested, Web-tested (C24 entry) | Knocking and a voice behind the door; the speaker shows as an unknown voice, not yet A-Che. The player cuts the auxiliary load, then opens the lower gate and the upper gate (on the platforms). A gate pulled first only triggers a safety reset: no harm, no evidence lost, unlimited retries. Both classes complete it; all six two-route orders reach it. |
| C24 rescue | Implemented, bot-tested, Web-tested | Only after the door has actually opened. Commits `RESCUE_5`, `ARCHE_ALIVE_CONFIRMED` and `TOWER_MAINTENANCE_LOG` once. A-Che learns three facts (alive, three log plans, Warden misidentifies) but not the tower's wider purpose. His body appears at the bay and walks to the watch room; he is not teleported to town. Travel stays locked. |
| Ling's reception | Implemented, rule-tested | Plays only if Ling's own state places her at the forecourt and she is actually nearby. She gets a sourced `reported_claim`, not a fact. No scene and no claim when she is in town. It does not replace C26/C28. |
| Core door (C25+) | **NOT IMPLEMENTED** | Says so in the game. Boss, endings and epilogue are not built. |
| S04 free input, S04 off-town fallback, writer review of `-X-` lines, window focus loss | Backlog (unchanged) | As the review recommends. |
| ≥60 min mainline | **NOT MEASURED** | Bot frame counts are not play time. |

## Commands and results (final source `46d23ec`)

| Command | Result | Log |
|---|---|---|
| `godot --headless --fixed-fps 60 --path game res://tests/test_runner.tscn` | 101 run, 98 passed, 0 failed, 3 skipped (the HTTP trio), 0 engine/script errors, exit 0 | `build/r6-evidence/logs/test_log_godot_full.txt` |
| same, `EOR_GATEWAY_E2E=1 -- --filter=test_ai_integration` (real time) | 3/3 | `build/r6-evidence/logs/test_log_godot_ai_e2e_realtime.txt` |
| `python -I tools/check_runner_selfcheck.py` | 4/4 checks; runner exit 1 as required | `build/r6-evidence/logs/check_runner_selfcheck.txt` |
| `node --test test/` (gateway) | 14/14 | `build/r6-evidence/logs/test_log_gateway.txt` |
| `python -I tools/check_contracts.py` (+ `--save` on two real interior saves) | all passed | `build/r6-evidence/logs/check_contracts*.txt` |
| `python -I tools/check_test_isolation.py` | full, filtered, HTTP and visual runs exit 0; official slot, backup and settings unchanged | `build/r6-evidence/logs/check_test_isolation.txt` |
| `python -I tools/web_browser_check.py --build build/r6-web-46d23ec --out build/r6-evidence/web-46d23ec --browser chrome` / `edge` | 43/43 each | `build/r6-evidence/web-46d23ec/{chrome,edge}/results.json` |
| `godot --path game res://tests/visual_archive.tscn -- --out=...` | 47 real screenshots (shots 30–47 cover the hatch and C22–C24) | `build/r6-evidence/visual_tower/` |

Six two-route orders, all under real bot control from a new save through C22–C24 and back to town, followed by save → reload → identical state (`test_playthrough.gd`):
- M→F: Warrior, mistunes the receiver first.
- F→M: Mage, pulls a gate in the wrong order first.
- F→S: Warrior.
- S→F: Mage, both mistakes.
- M→S: Warrior, low trust, AI off, quest tracker off, no Qi, Gu refuses, wrong gate order.
- S→M: Mage, Gu accused.

Rule tests (`test_round6_content.gd`):
- A real forecourt save exported by the d6b262d Web build continues into the new interior.
- Breaker and gate progress, and the open door, survive save/reload.
- Wrong-order resets keep evidence.
- No rescue before the door opens; no C23 without E_T; the grate blocks the stairs.
- Ling's reception only when she is really present.
- Interior saves validate.

Real-time HTTP E2E: the existing local mock gateway on 127.0.0.1:8787 (`gateway/src/dev_server.mjs`, mock provider, no keys) was restarted this round so it runs the current gateway source. The only gateway change was adding text for three new claims to `knowledge.js`.

The test runner's hang guard was raised from 1800 to 3600 seconds of game time. The six route runs now go through the interior (about 3.6–4.5 game-minutes each). Raising the guard did not relax any assertion.

## Web build

- Source `46d23ec`. Templates are the same verified project-internal install as Round 5; nothing was installed globally. `index.pck` SHA-256 `a65e3728…`, `index.wasm` `fc74679e…` (same engine). The full list is in `build/r6-evidence/web-46d23ec/BUILD_INFO.txt`.
- New browser checks:
  - Main slot and backup hashes in IndexedDB stay unchanged after all four rejected imports, including the R6-01 bad inventory.
  - A real-route save inside the tower is imported.
  - C22 is decoded with the keyboard: walk, read both records, tune the receiver.
  - Save → page refresh → Continue inside the tower restores the identical state.
  - C24 plays through a bay door opened by a bot route; the rescue is committed once, A-Che moves to the watch room, travel stays locked.
  - No Godot script errors.
- Route fixtures come from `res://tests/make_route_fixture.tscn` in `build/r6-evidence/web-fixture/`. A regeneration from the committed source (`web-fixture-46d23ec/`) is identical apart from timestamps and hash.

## Not tested / limits

- Human real-time play and the timed ≥60 min mainline: NOT TESTED.
- C23 by keyboard in the browser (the platform jumps): NOT TESTED. The browser starts C24 from a save where the bot already opened the door; C23 itself is bot-tested natively.
- Window blur / focus loss, ModelScope hosting, a real model provider: NOT TESTED (mock only).
- Ling's reception is tested by setting her location directly. No test drives her there through a real AI plan.
- `tools/export_web.bat` still expects global templates (unchanged from Round 5).

## Design proposals needing review

- All `-X-` lines in `c22_c24_tower.json`. The puzzle values (12 s main beat, 20 s second layer with three-pause-two) and the layout (watch room, stair grate, two gates, one on platforms) are engineering proposals.
- The behind-door voice uses `SPK_UNKNOWN_VOICE` until the door opens. The script labels it A-Che; this keeps "alive" unconfirmed until C24.
- A-Che's safe place after the rescue is the watch room inside the tower. The script only says "a reachable safe area".

## Art requests (placeholders in use, ART-TMP-001)

A-Che sprite/portrait (worn repairer clothes, battered log book); tower watch room (desk, timing records, hand-cranked receiver with indicator lamp); stair grate; maintenance bay (auxiliary-load breaker with backflow meter, two gate levers, round safety door, platforms); copper core door with protective script; interior palette deep blue-black / cold cyan.
