# Round 7 Progress Record (2026-11-15)

Basis: `docs/qa/Round_6_Independent_QA.md` and `docs/prompts/Claude_Code_Next_Prompt_Round_7.md`.

Commits on the existing branch (no new branch, nothing pushed or published):
- `27b3f58` — C25–C26 Warden, victory, travel.
- `fe49a6b` — R7-01/R7-02, rewards and save safety, travel nodes, crystal timing, browser tools.
- This record.

Everything below is **scripted automation**. No human playtest happened.

## Status by task

| Task | Status | Notes |
|---|---|---|
| R7-01 lamp vs records | Fixed, tested | The lamp flashes in real seconds on record B's beats: 5/6/7/9/10 s, repeating every 20 s (12 s main beat; the 5 s setting has no pattern). A replay kills the running tween. `test_receiver_lamp_matches_the_timing_records`. |
| R7-02 HUD wording | Fixed | Now reads "A-Che is rescued and heading to the watch room to rest". |
| C25 core entrance | Implemented, bot- and keyboard-tested | Core chamber with the final checkpoint. The console offers "fight / review journal / leave"; dialogue can never cancel the fight. Full introduction the first time (class-specific C25-05); the retry shows a short line and the title card. The Warden is dormant during the scene. The exit is sealed during the fight. |
| C26 three phases | Implemented, bot- and keyboard-tested | **P1** sweep (jump/dodge; parryable), slam at Lian's position (parryable), ground ripples. **P2** two numbered crystal waves, echo slams replaying where Lian stood 1 s earlier (three), double ripple, optional evidence-based hint caption. **P3** faster cycle (warnings ≥ 0.5 s); damage only while the core is exposed after each cycle. HP stops at each threshold; the control resistance cannot be frozen. Warnings are readable by shape and blinking, not colour alone. |
| Victory | Implemented, tested | Requires HP 0 in P3. One commit sets `boss_victory` (`boss_defeated` + `fast_travel_unlocked` + flags), `WARDEN_6`, 200 coins, 3 echo shards and the journal note. Repeated callbacks commit nothing. It must save before the victory scene; on a failed write the player can retry or return to the title, which discards the unsaved win. |
| Mid-fight reload policy | Implemented | The fight is not saved. Death or refresh means the chamber reloads at `CP_TOWER_CORE` with the Warden reset; only the normal death coin drop persists (recoverable). Permanent progress is unaffected. |
| Fixed-node travel | Implemented, tested | Pillars at the town gate, forest entrance, mine camp and tower forecourt. A pillar registers only when physically reached; **respawn checkpoints no longer register travel nodes**. Travel works only from a registered pillar to another registered whitelisted node, after the Boss. |
| C27, endings, epilogue | **NOT IMPLEMENTED** | The console says so after the victory. |
| Window focus loss | **NOT TESTED** | Headed Chrome with focus emulation off, a tab switch and a second browser window produced no blur/visibility event, so the result is not claimed. |
| ≥60 min mainline | **NOT MEASURED** | |

Tuning values (900 HP, thirds, damages, warning times, 200 coins / 3 shards) are implementation parameters, not user-confirmed numbers.

## Commands and results (final source `fe49a6b`)

| Command | Result | Log |
|---|---|---|
| Full native suite (`--fixed-fps 60`) | 112 run, 109 passed, 0 failed, 3 skipped (HTTP trio), 0 errors | `build/r7-evidence/logs/test_log_godot_full.txt` |
| HTTP E2E (real time, local mock gateway) | 3/3 | `…/test_log_godot_ai_e2e_realtime.txt` |
| `check_runner_selfcheck.py` | 4/4 | `…/check_runner_selfcheck.txt` |
| gateway `node --test` | 14/14 | `…/test_log_gateway.txt` |
| `check_contracts.py` (+ real core, forecourt and browser-victory saves) | all passed | `…/check_contracts*.txt` |
| `check_test_isolation.py` | all runs exit 0; official slot untouched | `…/check_test_isolation.txt` |
| `web_browser_check.py` Chrome / Edge | 52/52 each | `build/r7-evidence/web-fe49a6b/{chrome,edge}/results.json` |
| `web_boss_check.py` Chrome (+focus) / Edge | 17/17 each (focus NOT TESTED) | `build/r7-evidence/web-boss-fe49a6b/{chrome,edge}/` |
| Visual capture | 55 real screenshots (47–55: core, C25, one per phase, travel) | `build/r7-evidence/visual_core/` |

Native Boss proof:
- All six two-route bot orders win the fight with 0 deaths, then travel from the forecourt pillar to the town gate. This includes Warrior with low trust, AI off and the tracker off, and Mage with Gu refusing.
- `test_round7_boss.gd` beats the Warden with each class using only the C04 starter kit.
- The same file covers: phases cannot be skipped, P3 core gating, defeat → retry from the final checkpoint (short intro), victory save failure → retry and duplicate callback, captions instead of control-locking scenes, arena covering the whole floor, checkpoints not being travel nodes, and travel rules.
- The winning runs use normal inputs and damage. Rule tests that set state are labelled as such.

## Browser play (build `fe49a6b`)

Starting points are real-route saves from `make_route_fixture.tscn` at `fe49a6b`: Warrior and Mage, forest and archive routes.

- **C22→C23→C24 by keyboard** from the pre-decoding tower save (Chrome and Edge): records read, receiver tuned, echoes fought, breaker, lower gate, two real platform jumps (y 352, then 256), upper gate, door, rescue once.
- **Warden by keyboard**, both classes, both browsers, no defeats:
  - Warrior: 57 s in each browser.
  - Mage: 240 s in Chrome, 196 s in Edge.
  - The console was used by keyboard; refresh + Continue afterwards shows the Warden stays defeated and the victory persisted.
- **Main suite** additionally covers: C25 by keyboard, the exit sealed mid-fight, a real defeat (standing still) → final checkpoint with nothing granted, the short retry introduction, and keyboard travel forecourt → town gate.
- The browser scripts read a **read-only, opt-in observation hook** (`?qa_observe=1` publishes positions, visible warnings and enemies to `window.__eor_qa`). It accepts no input and is off without the URL parameter. All actions are real key events.

## Not tested / limits

- Human play, timed mainline, ModelScope, real model provider: NOT TESTED.
- Window focus loss: NOT TESTED (see above).
- Ling's reception is still tested by setting her location directly, not through a real AI plan.
- The bot and browser fighters react to the same visible warnings a player sees, at machine reaction speed. Fight length for a human is unknown.

## Design proposals needing review

- All `-X-` lines in `c25_c26_core.json` (console, retry, sealed exit, P2 hints, travel, save failure).
- The attack set and the phase-3 exposure rule.
- The wave-1 / wave-2 crystal reading (filled vs outlined, then wave 2 shown solid after wave 1).
- Victory reward size.
- Travel pillar placement (x6 in town/forest/mine) and node names.
- Respawn checkpoints were separated from travel nodes; old saves may still list checkpoint-derived ids, which are ignored unless they are real nodes.

## Art requests (placeholders in use)

Warden·Echo sprite with three phase states (shielding, arms, exposed core); arm sweep / slam / ripple / crystal-pillar effects; core chamber and console; travel node pillar; boss bar frame.
