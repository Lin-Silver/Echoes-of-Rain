# Round 9 Progress Record (2026-11-15)

Basis: `docs/qa/Round_8_Independent_QA.md` and `docs/prompts/Claude_Code_Next_Prompt_Round_9.md`.

Commits on the existing branch (no new branch, nothing pushed or published):
- `250c6c7` — R9-01..R9-03.
- `2a08635` — C28–C32 epilogue.
- `c98ec37` — QA snapshot flags and browser epilogue checks.
- `376b86e` — browser ending checks answer the new pendant prompt.
- This record.

Everything below is automation. Browser runs are **instrumented keyboard automation**: real key events, with a read-only state snapshot that is more precise than the screen. That is not a human readability, difficulty or play-time result.

## R9 fixes

| Finding | Status | Evidence |
|---|---|---|
| R9-01 final step stranded by autosave | **Fixed.** The last step of each plan (STABILIZE's second line in either order, ISOLATE's bolt, PRESERVE's inner ring) is committed inside the single `E:RESOLUTION` transaction, so no save can hold "every step done, no resolution". Saves written that way by `a36e813` resume on a station or console revisit. | `test_round9_regressions.gd`: E01 final line in both orders, E02 bolt, E03 ring; a save taken during the final acknowledgement never holds all steps without the resolution; reload of that save → redo → one resolution, no reward; the two real stuck saves from the QA (`save_last_step_*_a36e813.json`) resume once from a station or the console. **Release browser (Chrome and Edge):** refresh at the final acknowledgement after a 3.5 s wait → Continue → bolt undone, nothing resolved → redo → one resolution. |
| R9-02 keyboard wrapper ignored exit codes/errors | **Fixed.** Requires child exit 0, the marker, and no `ERROR:`/`SCRIPT ERROR`; warnings allowed. | `python -I tools/check_keyboard_choices.py --self-check`: 6/6 (late non-zero exit, late ERROR, late SCRIPT ERROR and no marker all fail; success and warnings pass). Real check 5/5. |
| R9-03 queued autosave behind the failure prompt | **Fixed.** Decisive saves (victory, resolution) call `SaveManager.hold_autosaves()`: the queue is dropped and blocked until the save succeeds or the player abandons. | With production autosave ON: delayed retry (prompt held 3 s, disk unchanged until retry); immediate and delayed (3 s) "title without saving" (disk and reload keep the last good save); Boss victory boundary held 3 s. With the hold disabled, these tests fail (checked). Browser failed-write recovery: **NOT TESTED**. |

## C28–C32 status

| Scene | Status | Notes |
|---|---|---|
| C28 return and reunion | Implemented, tested | A-Che rests through two area changes, then walks one persisted leg per **real** area change or travel (watch room → forecourt → tower road → square). Loading a save neither advances nor restarts it. He walks in from the hatch or the tower road; no teleport. Ling waiting at the forecourt walks home with him; in town she goes to the square. In town Lian can attend (C28 scene) or leave them be. If Lian is away they wait two area changes, then meet without her, with a public notice. Both remember it; Qi and others do not. AI plans cannot move A-Che while he walks home. |
| C29 pendant | Implemented, tested | The record crystal in the core after any resolution: touch for the full scene, or don't for the short near-field echo, which still includes C29-04. There is a forecourt fallback. `PENDANT_8` is set once, after the scene, so an interrupted scene replays. The voice is an unnamed subtitle (`SPK_BLURRED_VOICE`): no character name, no voice/TTS. No NPC learns of it. The journal records an unverified lead only. No chapter two. |
| C30 last record | Implemented, tested | Qi at the library, after the reunion and the pendant (also if the reunion was skipped). A pending E0x reaction plays first. Yan, Li and Gu speak later in person: the mine/forest lines only if those routes were done (otherwise "not fixed" variants), Gu's line only after his disclosure (otherwise "still sorting drawings"). The public record line follows the actual resolution. |
| C31 promise | Implemented, tested | At the town-gate bridge once Ling has handed A-Che's records to Qi and walked there; C31 won't start while she isn't there. Fixed core lines, then the paths: **P** (invite; Ling willing and duties done), **R** (invite; refused), **I** (no invite; Ling proposes; Lian accepts or declines), **N** (neither). Tender lines are optional and offered only with shared context (trust ≥ 75 and the library night) and never after a refusal. Refusal leaves trust unchanged. Thresholds are proposals: willing at trust ≥ 55 with the library night, or ≥ 70; proposes at ≥ 70; tender at ≥ 75. |
| Companion | Implemented, tested | `COMPANION_JOINED` only after both agree and her duties are done. She stands beside Lian in every area, follows at Lian's pace, crosses exits and fixed-node travel, and survives save/export/import. Her state location follows Lian. AI plans cannot pull her away. |
| C32 free exploration | Implemented, tested | The final journal page, `FREE_EXPLORE_10`, full control. Travel and the unplayed routes stay available. The resolution is unchanged by later evidence. No enterable chapter two, no class switching. |

## Commands and results (game source `c98ec37`)

| Command | Result | Log |
|---|---|---|
| Full native suite (`--fixed-fps 60`, at `2a08635`) | 153 run, 150 passed, 0 failed, 3 skipped (HTTP trio), 0 errors | `build/r9-evidence/logs/test_log_godot_full.txt` |
| HTTP E2E (real time, local mock gateway) | 3/3 | `…/test_log_godot_ai_e2e_realtime.txt` |
| Keyboard choice check / wrapper self-check | 5/5 / 6/6 | `…/check_keyboard_choices.txt`, `…/check_keyboard_selfcheck.txt` |
| Runner self-check | 4/4 | `…/check_runner_selfcheck.txt` |
| gateway `node --test` | 14/14 | `…/test_log_gateway.txt` |
| `check_contracts.py` (+ five browser epilogue saves) | all passed | `…/check_contracts*.txt` |
| `check_test_isolation.py` | all runs exit 0; official slot untouched | `…/check_test_isolation.txt` |
| `web_browser_check.py` Chrome / Edge | 52/52 each | `build/r9-evidence/web-final/{chrome,edge}/` |
| `web_boss_check.py` full run Chrome / Edge | Epilogue sections all passed. Then the **tool** stopped at the Round 8 endings section, which didn't yet answer the new pendant prompt: 22/23 each. | `build/r9-evidence/web-boss-final/{chrome,edge}/` |
| After the tool fix, `--skip-epilogue` Chrome (+focus attempt) / Edge | 26/26 each (focus NOT TESTED) | `build/r9-evidence/web-boss-final-rest/{chrome,edge}/` |
| Visual capture | 73 real screenshots (63–74: pendant, A-Che on the forecourt, reunion, C30, C31, C32, final journal) | `build/r9-evidence/visual_epilogue/` |

**Six two-route bot orders** run end to end from real play through the Warden, a resolution, A-Che's walk home, the reunion, C30, C31 and C32. Ling's trust in these runs is 0–43, so the paths reached are R and N only:

| Run | Reunion | C31 path |
|---|---|---|
| 1 | attended | R |
| 2 | skipped | N |
| 3 | attended | R |
| 4 | attended | N |
| 5 (low trust, AI off) | skipped | R |
| 6 | attended | R |

**Epilogue rule tests** (`test_round9_epilogue.gd`, 18) cover:
- The journey's reload safety.
- Attended, skipped and offscreen reunions; Ling escorting him from the forecourt.
- Both pendant choices and the forecourt fallback.
- C30 order and variants, and C30 refused before its prerequisites.
- C31 P (with tender lines), R, I accept, I decline and N; C31 needing Ling at the gate.
- The companion across areas, travel and import, and the AI guards.
- C32 with a later third route.
- All three real Round 8 ending saves continuing into the epilogue.

## Browser coverage (build from `c98ec37`)

- **Solo run (real-route victory save):**
  1. ISOLATE by keyboard, then the pendant without touching it.
  2. Walk out and travel to town; refresh + Continue mid-journey changes nothing.
  3. Archive round trip, then the reunion attended.
  4. C30 at the library, then C31 invite → **R**, then C32.
  5. Travel from the town gate afterwards.
- **Companion run:** from a fixture whose trust is raised by the **labelled** event `FIXTURE:RULE_SETUP_COMPANION`. The same flow with C31 → **P**. Ling stays beside Lian across the archive round trip, refresh + Continue and travel.
- **Old save:** the Round 8 E01 ending save imports and continues into the epilogue.
- **R8-05:** observation only with `?qa_observe=1`. Plus the earlier C23 jumps, both-class Boss and E01/E02/E03 keyboard runs.

## WebGL

Final counts:

| Suite | Chrome | Edge |
|---|---|---|
| Main | 256 (cap 1) | 256 (cap 1) |
| Boss / endings full run | 512 (cap 2) | 512 (cap 2) |
| Rest run | 1202 (cap 3) | 1150 (cap 3) |

- 0 page errors anywhere. The only console errors (4 per main run) are the CORS/offline negative tests.
- Renderer in triage: ANGLE / NVIDIA RTX 5060 Laptop / D3D11.
- The cause is still **not established**: scenes run alone show 0, and the bursts follow earlier browser contexts in one session (`build/r8-evidence/webgl-triage/`). Not fixed, not proven harmless; performance not measured.

## Open / NOT TESTED

- **Not run:** human timed playthrough (~60 min target), true window focus loss, ModelScope, a real model provider, and browser failed-write recovery.
- **Not covered:**
  - Companion acceptance from a natural route: real routes reach trust ≤ 43, so P and I-accept are exercised only through rule tests and the labelled fixture.
  - Ling at the forecourt via a real AI plan.
- **Proposals needing review:** all `-X-` lines in `c28_c32_epilogue.json`, the willingness thresholds, the two-change rest and the one-leg-per-area-change journey, the reunion waiting two changes, and the reunion and gate placements.
- **Not marked complete:** T15/T16/T20 and the Demo. Still open: S04 free text and the off-town fallback, NPC-memory/action closure, remaining enemies/skills, art/audio, performance, and release checks. Publication remains a separate decision for you.

## Art requests (placeholders in use)

A-Che walking (travel pose); reunion staging in the square; record crystal close-up and the incomplete record-room image (no identifiable face); town-gate stone bridge and warm lamp; Ling as a following companion; final journal page.
