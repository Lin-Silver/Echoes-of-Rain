# Round 8 Progress Record (2026-11-15)

Basis: `docs/qa/Round_7_Independent_QA.md` and `docs/prompts/Claude_Code_Next_Prompt_Round_8.md`.

Commits on the existing branch (no new branch, nothing pushed or published):
- `a36e813` — R8 fixes, keyboard-choice fix, C27 and E01–E03.
- This record.

Everything below is automation. The browser runs are **instrumented keyboard automation**: real key events, but the script reads a read-only state snapshot that is more precise than the screen. They do not prove human readability of the warnings or the difficulty.

## Status by task

| Task | Status | Notes |
|---|---|---|
| R8-01 Warden effects never expired | Fixed, regression-tested | The aura and armour break age on the Warden's own clock. `test_r8_01_warden_effects_expire`: a reaction works while the aura is fresh; none after 7 s; the armour break is gone. |
| R8-02 stale reaction on refused hits | Fixed, tested | A refused hit (transition, shielded P3) reports `last_reaction = ""`. Resonance unchanged; valid reactions still grant it. |
| R8-03 captions overwritten / faded early | Fixed, tested | Fight captions queue; each stays for its time; an old fade never hides a newer caption. The three P2 lines are all shown; the player keeps control throughout. |
| R8-04 mid-fight save reloads mid-arena | Fixed, tested | Loading into the core chamber before the victory places Lian at the final checkpoint (manual mid-fight saves included). A victory save keeps its position. The Warden resets as before. |
| R8-05 `?qa_observe=0` enabled the hook | Fixed, browser-tested | Only exactly `?qa_observe=1` enables it. Chrome and Edge: none → off, `=0` → off, `=1` → on. |
| **New: keyboard focus on consecutive choices** | Fixed, checked | Found while testing C27 by keyboard. When a key press opened the next choice, focus could go to a button of the previous choice that was about to be deleted, leaving keyboard players unable to select (a race: failed in 1 of 3 real-speed runs on the old code). Old buttons are now detached immediately and the new first button is focused by reference. `tools/check_keyboard_choices.py`: 5/5 real-speed runs pass. Pre-existing in all two-step choices (e.g. S04). |
| C27 console | Implemented, tested | First visit: A-Che's prewritten note (an authored record; A-Che stays in the watch room) and C27-01..03. The plan menu shows availability and the known missing conditions; each plan shows its cost before "adopt / back". Leave at any time; change plan before finishing (work done is safely reset). Dialogue, trust and AI cannot choose or complete a plan. |
| Plan conditions (proposals) | Implemented | **ISOLATE:** always, after the saved victory. **STABILIZE:** any two verified route classes + the maintenance log. **PRESERVE:** all three route classes + log + A-Che's calibration card, which you ask him for in person in the watch room (no trust gate, no class key, no random drop, no AI needed). Missing text lists only routes the player already has, and the card's known location. Players can leave, finish a third route (travel is open) and return. |
| E01 STABILIZE | Implemented, tested | Set line A to notch 2 and line B to notch 3. A wrong notch springs back (safe; retry). Outcome `BELL_RHYTHM_RESTORED`. |
| E02 ISOLATE | Implemented, tested | Pull the relay bridge, then lock the isolation bolt; the bolt is blocked while the bridge is in. Outcome `LOCAL_NODE_ISOLATED`; the chamber and interior lamps go dark; fixed-node travel stays. |
| E03 PRESERVE | Implemented, tested | Calibrate line A (notch 1) and line B (notch 3), then lock the record rings outer → middle → inner. A wrong ring resets only the rings. Outcome `RECORDS_PRESERVED`, `SAFETY_VALVE_MONITORED`; a crystal cluster appears in the chamber. |
| Resolution commit | Implemented, tested | One fixed event, `E:RESOLUTION`, carries `RESOLUTION_7`, `RESOLUTION_<PLAN>`, the outcome flags and the journal note, and clears the plan and progress flags. It is committed only after the plan's last step, so a second plan can never resolve. The save must succeed before the ending scene (retry, or title without saving). The chamber then reloads to show the outcome. Partial progress persists across save and refresh. |
| NPC ending lines | Implemented, tested | **In-core:** E0x-01/02 (and E03-06) — caption plus Lian only. **Deferred, in person, once, after Lian reports:** A-Che (watch room), Qi (library), Ling (wherever she really is), Li (forest), Gu (only if he disclosed earlier, `GU_CONFESSION`). Each is stored as a memory sourced to Lian's report; NPCs not met know nothing. |
| C28–C32 | **NOT IMPLEMENTED** | The game says so after the resolution. No milestones set. |
| WebGL warnings | Investigated, **cause not established** | See below. |
| Window focus loss | **NOT TESTED** | The headed Chrome attempt again produced no blur/visibility event. |
| ≥60 min mainline | **NOT MEASURED** | |

## Commands and results (source `a36e813`)

| Command | Result | Log |
|---|---|---|
| Full native suite (`--fixed-fps 60`) | 126 run, 123 passed, 0 failed, 3 skipped (HTTP trio), 0 errors | `build/r8-evidence/logs/test_log_godot_full.txt` |
| HTTP E2E (real time, local mock gateway) | 3/3 | `…/test_log_godot_ai_e2e_realtime.txt` |
| `check_keyboard_choices.py` | 5/5 real-speed runs | `…/check_keyboard_choices.txt` |
| `check_runner_selfcheck.py` | 4/4 | `…/check_runner_selfcheck.txt` |
| gateway `node --test` | 14/14 | `…/test_log_gateway.txt` |
| `check_contracts.py` (+ three browser ending saves) | all passed | `…/check_contracts*.txt` |
| `check_test_isolation.py` | all runs exit 0; official slot untouched | `…/check_test_isolation.txt` |
| `web_browser_check.py` Chrome / Edge | 52/52 each | `build/r8-evidence/web-a36e813/{chrome,edge}/results.json` |
| `web_boss_check.py` Chrome (+focus attempt) / Edge | 26/26 each (focus NOT TESTED) | `build/r8-evidence/web-boss-a36e813/{chrome,edge}/` |
| Visual capture | 62 real screenshots (56–62: C27 note, menu, cost, wrong notch, E01, after) | `build/r8-evidence/visual_endings/` |

Native proof:
- **Six two-route bot orders:** each fights the Warden and resolves from real play — Warrior routes STABILIZE (the low-trust, AI-off, tracker-off, Gu-refusing route ISOLATEs), Mage routes ISOLATE. Each then tells A-Che in person and travels to town.
- **`test_round8_endings.gd`** covers:
  - Availability rules and missing-condition text; an unavailable choice commits nothing.
  - STABILIZE with a wrong notch; ISOLATE with the wrong order and dark lamps.
  - PRESERVE: the card asked for in person, a ring reset with the line calibration kept.
  - Back and change-plan resets; only one resolution (the spent event id).
  - Partial progress across reload; save failure then retry.
  - In-person reactions; Gu's disclosure condition.
  - Travel after every ending.
- Rule tests set up state through labelled commits. The route runs do not inject any.

## Browser (build `a36e813`, Chrome and Edge)

Starting points are real-route saves from `make_route_fixture.tscn` at `a36e813`: Warrior F+S, Mage F+S, and Warrior F+S+M (three routes for PRESERVE). All play is by keyboard.
- **E01 (Mage):** a wrong notch, then lines A and B; one resolution.
- **E02 (Warrior):** bolt blocked, bridge pulled; save → refresh → Continue keeps the plan and progress; the bolt finishes. Then the Warrior walks out through the bay and hatch and travels forecourt → town gate.
- **E03 (Warrior, three routes):**
  - PRESERVE refused without the card.
  - Walk to the watch room and ask A-Che for the card.
  - Back to the core; calibrate both lines; a wrong ring resets.
  - Outer → middle → inner finishes it.
- Travel stays unlocked after each ending.
- **Boss (re-tested after the R8 fixes), no defeats:**

| Class | Chrome | Edge |
|---|---|---|
| Warrior | 56 s | 57 s |
| Mage | 230 s | 220 s |

- **C22→C24 by keyboard** with real platform jumps: passes in both browsers.
- **Not tested in the browser:** recovery from a failed save write (no practical way to inject it; covered natively).

## WebGL `bindBuffer` / `bufferSubData` warnings

Final counts:
- Main suite: 256 in each browser, Chrome's per-context cap.
- Boss/endings suite: 1148 in Chrome, 1146 in Edge, across several contexts.

Triage (`build/r8-evidence/webgl-triage/SUMMARY.md` and scripts):
- 0 warnings on the title, the rainy town, the archive, the pause menu, the export download and the core, run alone, headless and headed. Both use the real GPU: ANGLE, NVIDIA RTX 5060 Laptop, D3D11.
- 0 warnings when the route section runs alone.
- The capped burst appears only when that section is the fourth browser launch of one automation session.

This points to the automation/GPU environment rather than a specific scene, but the root cause is **not established**. No fix was made, no visual artifact was seen in the screenshots, and performance impact was not measured.

## Not tested / limits

- Human timed play, true focus loss, ModelScope, a real model provider: NOT TESTED.
- Ling's in-person reaction is tested only with Ling where the setup places her; reaching the forecourt through a real AI plan is still untested.
- The bot and browser times are machine play, not human difficulty or length.

## Design proposals needing review

- The plan thresholds above.
- The calibration card as PRESERVE's on-site support.
- Line notches and the ring order.
- All `-X-` lines in `c27_endings.json`.
- Deferred in-person NPC reactions (instead of moving NPCs into the core).
- The outcome visuals (dark lamps, crystal cluster).

## Art requests (placeholders in use)

Core control console and A-Che's note; protection line levers with notches; relay bridge; isolation bolt; record isolation ring (three layers); crystal cluster (E03); dark-lamp state (E02); bell-normal state (E01).
