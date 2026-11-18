# Round 13 Progress Record (2026-11-18)

Basis: the user's Round 13 request (baseline `main@ee88538` accepted for Round 12) and the independent QA probe `build/independent-r12-review/probe.log`.

## Commits

All on the existing `main`: no branch or worktree, nothing pushed or published, no paid model, no attribution lines. The user's ledger, the independent QA files, the old prompts and the real save are untouched and not in any commit.

| Commit | Content |
|---|---|
| `3afaaab` | Skill desk empty-slot fix; nine skills per save; Web saves verified against the browser's store (IndexedDB); Round 13 browser tool |
| `697dc19` | Opt-in forest isolation switch for the WebGL bisect; enemy HP and engine FPS in the read-only snapshot; browser fights |
| `4bf9ee0`, `2fecfba` | Browser tool only |
| (this record) | |

Web builds (each in its own folder; WASM unchanged at `fc74679e…`):

| Folder | Source | PCK SHA-256 | Used for |
|---|---|---|---|
| `build/r13-web-3afaaab` | `3afaaab` | `37eab545f8e8023a1a050bf35ee2f70269b7f950a4564e2d1d7a143f872f1eb0` | save-failure runs after the fix |
| `build/r13-web-697dc19` | `697dc19` | `0ab53ed4b41e067e55a2c2a0f8e1202f0a5f1f19d83351f824624221f340a6dd` | fights, WebGL isolation, the final pass (JS `33c94cb3…`, HTML `b1f37e52…`) |
| `build/r12-web-bee8208` | `bee8208` (Round 12) | `37b8c554…` | save-failure runs **before** the fix (same input) |

## How to read the evidence

- **Native:** Godot test runner, isolated APPDATA `build/r13-appdata`.
- **Browser:** Playwright with real key events, isolated profiles under each output folder, and the opt-in read-only `?qa_observe=1` snapshot. **Scripted automation, not a human playtest.**
- **Natural route:** real bot play from the Round 9 real-route saves (no rule-setup event). **Rule setup:** labelled commits for one rule.
- **Mock gateway:** provider `mock`, not a model.
- Evidence lives in `build/r13-evidence/`.

## 1. Skill desk: the empty-slot mis-move is fixed

**QA input:** loadout `[M_A01, M_A03]`, M_A05 learned; slot 3, then the offered "Put Flame Bolt in slot 3" gave `[M_A03, M_A01]`. Keys 1 and 2 silently swapped.

**Pre-fix, through the real menu buttons:** `logs/skill_desk_before_fix.txt`, 2 of 4 tests failing.
- The empty slot offered all three actives, including the two equipped ones.
- A forced equipped pick gave `[M_A03, M_A01]`.
- At the start of the game (two learned, both equipped) slot 3 was open with nothing valid to put in it.

**Fix** (`game/scenes/ui/game_menus.gd`, minimal, slots stay continuous):
- **Empty slot:** it opens only if some learned active is not yet equipped, and it offers only those. An equipped skill picked for an empty slot changes nothing; the guard sits in `_set_slot` itself.
- **Filled slots:** unchanged — same skill = no change, an equipped skill = the two filled slots swap, a new skill = only that slot is replaced.

**After:** `test_round13_skill_desk.gd` 4/4, all through the menu buttons:
- the QA case (equipped skills not offered; nothing moves);
- start of game: two learned, so slot 3 is closed and slots 1–2 still swap;
- after learning a third skill: (a) into the empty slot 3 → `[M_A01, M_A03, M_A05]`; (b) replacing slot 1 → `[M_A05, M_A03]`, and the same pick again changes nothing;
- save/reload, then keys 1–3 (real key events) cast exactly slots 1–3.

The Round 12 desk tests still pass. Rounds 10–13 together: 85 run, 83 passed, 0 failed, 2 skipped (network); `logs/skill_desk_after_fix.txt`.

## 2. Nine skills in one save per class

`test_round13_nine_skills.gd`, both classes, from the same natural-route saves (`save_route_forest_archive_{warrior,mage}_2a08635.json`: new game → forest + archive → C20; no rule-setup event).

**From normal play (real bot movement, real chests, the real menu):**
1. The four Round 12 chests: town eaves, archive gallery, forest far bank, tower scaffold.
2. **The mine.** Into the mine through the town exit, the public tool cabinet, over the open lift shaft, down the side shaft, the guard console (tools), the existing inspection chest (**W_A04 / M_A02**), back up and out. The mine's E_M investigation itself is not done on this run; the chest needs none.
3. The library desk: learn every record through the menu, then put the mine skill in slot 3.

**Results:**
- The save holds exactly the class's nine skills: **six actives, one ultimate, two passives** (asserted per kind).
- **Warrior:** after save and reload, loadout `[W_A01, W_A02, W_A04]`, nine skills, W_P02 HP. W_A04 is still refused without a parry. In the forest, a real perfect parry against a rain wolf, then key 3, fired the W_A04 counter.
- **Mage:** after save and reload, loadout `[M_A01, M_A03, M_A02]`, nine skills, M_P01. Key 3 cast M_A02, and the fire burst landed on the training dummy.

**Scripted parts:**
- the player's inputs (bot walking and jumping);
- the parry timing in the warrior test (block while the wolf's pounce is in reach), driven through the scripted-input path;
- key 3 itself is a real key event.

There is no rule setup in this test.

**Kept as regressions:** the Round 12 eight-skill route (`test_round12_t07_natural.gd`, forest + archive, no mine) still passes 2/2 after its helpers moved to `tests/t07_route_case.gd`. The per-skill rule test (`test_round12_t07_rules.gd`) is unchanged and is labelled rule setup.

## 3. Browser save failure and recovery

### Layers

On the Web, Godot writes `user://` in memory (Emscripten MEMFS). The engine then syncs it to IndexedDB asynchronously: database `/userfs`, store `FILE_DATA`, key = absolute path. If that sync fails, Godot only prints `Failed to save IDB file system: …` to the console. **The game was never told.**

### Fault injection

The fault is reversible and lives only in the test profile. An init script makes `IDBObjectStore.prototype.put` throw a `QuotaExceededError` for the `FILE_DATA` store while `window.__qa_idb_fail` is true. **It hits the IndexedDB persistence layer.** Godot's own file write still succeeds, which the in-memory export confirms.

The Godot file-write layer cannot be reached from the browser without adding a game-side hook. It is covered natively: the existing `SaveManager.fail_next` write/rename failure tests (`test_state_and_save.gd`, 8/8) leave the previous save and backup intact, and the game reports `SAVE_FAILED`.

### Before the fix (Round 12 build `bee8208`, Chrome, same input)

Run: `web-save-failure-before-fix`, 12/18.
1. A recoverable stored save was made (chest unopened, 122 coins).
2. Fault on. Open the forest far-bank chest (+15 coins, Sword Mastery record), then pause → Save.
3. **The pause menu said "Game saved."** (screenshot `save-failure-03-save-with-fault.png`), while 6 IndexedDB puts failed.
4. Fault off: **nothing retried**; IndexedDB still held the old version.
5. Refresh → Continue loaded the old version: **the chest, the record and 15 coins were lost although the UI had reported success.**

This is the "reports success but loses progress on refresh" chain, so it was fixed first.

### The fix

`SaveManager`, HUD, pause menu, plus a new UI line set (en/zh):
- After each Web save, the game reads its own slot back from IndexedDB (read only) and compares the **SHA-256 of the stored bytes** with what it wrote, polling for up to about 5 s.
- **Mismatch:** `persist_state = "failed"`, the player sees *"The browser did not store this save. Retrying — keep the page open, or use Export Save."*, and the save is rewritten every 5 s.
- **Once it matches:** *"The save is now stored in the browser."*
- The pause menu shows "Saving to the browser…" until the check succeeds, never "Game saved." first.
- Native builds skip the check, and so does a browser without persistent storage (private mode keeps its existing warning).
- The state machine is tested natively with a probe (`test_round13_persist.gd`, 2/2): checking → failed (told) → retry after 5 s of game time → ok (told).

### After the fix (build `3afaaab`, same input)

Runs: `web-save-failure-after-fix`, **Chrome 18/18, Edge 18/18**.
- With the fault on, the player is told the browser did not store the save (screenshot `save-failure-04-six-seconds-later.png`), and IndexedDB still holds the old version (verified by reading it).
- When the fault is lifted without reloading, the automatic retry stores the new version.
- Refresh → Continue loads it: the chest once, coins and record once, and the opened chest gives nothing again.
- **Refresh during the fault** (`save-failure-refresh-result.json`): the player was told first. The refresh loads the last stored version (chest unopened), and in that stored timeline the reward is given exactly once after a successful save.

**Edge before the fix** (Round 12 build, same input, `web-save-failure-before-fix/edge`): 12/18, the same six failures as Chrome. "Game saved." was shown while IndexedDB refused the write, nothing was retried, and progress was lost on refresh.

## 4. New enemies in the browser, and the forest WebGL bisect

### Fights with real keys (build `697dc19`)

Normal player input: A/D, Space, Shift/K dodge, J attack. A script decides when to press, reading only the warning state in the read-only snapshot. The enemy HP the snapshot publishes matches the damage numbers shown on screen.

| Fight | Chrome (final `web-r13-final`) | Edge (final) |
|---|---|---|
| Moss shell, warrior: front vs back damage per hit | **failed once** (no front sample: back hits killed it first, a tool ordering issue); after the tool fix (`2fecfba`) `web-r13-fights-rerun`: front 3, back 20 | front 3 / 3, back 20 / 20 |
| Moss shell, mage | front 2 / 2, back 17 / 17 | front 2 / 2, back 17 / 17 |
| Rootbinder, warrior | beaten, HP 108 → 100 | beaten, HP 110 → 102 |
| Rootbinder, mage | beaten, HP 30 → 30 | beaten, HP 3 → 3 (arrived with 3 HP after the wolf and vine; no elite hit landed) |

For each rootbinder fight:
- its warnings were seen (sweep and/or grasp, screenshots `rootbinder-*-02-warning-*`);
- warned attacks were evaded (logged per attack in `rootbinder-*-log.json`);
- hits landed in its counter window;
- `F_ROOTBINDER_CLEARED` and exactly one `LOOT:forest:rootbinder:1`;
- after save + refresh + Continue it is gone and the reward was not repeated.

Iterations, all kept:
- `web-fights-first` 25/26 (the warrior's front/back samples were misattributed at sword range);
- `-shell-rerun` 24/26 and `-rerun2` 23/26 (no front samples; one warrior rootbinder timeout, standing inside the elite's body);
- `-rerun3` (striking-distance fix; front still 0) and `-rerun4` 25/26;
- `-rerun5` 26/26.

All of these were changes to my fighter, not to the game.

### WebGL: what triggers the invalid calls

Same save (`r12_forest_warrior.json`, Lian at tile ~78), same position, same timing per variant: 6 s idle, then 2.5 s walking right. Each run uses a fresh profile. The diagnostic switch is opt-in: `?qa_observe=1&qa_isolate=…` skips spawning the listed content, and nothing else changes.

Chrome 157.0.8103.79 (`web-webgl-isolation`). Counts are the uncapped probe totals at load, after 6 s idle, and after walking.

| Variant | Invalid bindBuffer / bufferSubData | Console lines (no probe: capped) | Page rAF p50 / p95 ms | Engine FPS |
|---|---|---|---|---|
| no probe, baseline | — | 2 / 14 / 18 | 8.6 / 14.4 | 109 |
| no probe, everything forest-specific removed | — | 0 / 0 / 0 | 8.6 / 14.4 | 109 |
| probe, baseline | 1 / 7 / 9 | 2 / 14 / 18 | 8.6 / 14.5 | 111 |
| without the phantom | 1 / 7 / 9 | same | 8.7 / 14.4 | 111 |
| **without the rain wolves** | **0 / 0 / 0** | **0** | 8.7 / 14.4 | 108 |
| without the three new enemies | 1 / 7 / 9 | same | 8.6 / 14.4 | 113 |
| without all enemies | 0 / 0 / 0 | 0 | 8.5 / 14.4 | 110 |
| without decor | 1 / 7 / 9 | same | 8.65 / 14.4 | 110 |
| without the background | 1 / 7 / 9 | same | 8.8 / 14.4 | 108 |
| without rain | 1 / 7 / 9 | same | 8.9 / 14.4 | 111 |

**Wolf idle vs engaged** (`web-webgl-wolf3`): entering the forest from town with real keys:
- wolf 1 on screen, patrolling out of its 240 px reach, for 6 s: **0** invalid calls;
- after stepping into its reach (it chases and warns): **2** within 3 s.

**Conclusion:**
- **Trigger (repeatable):** a rain wolf engaging Lian (chase → warning → pounce). Not its idle presence on screen, nor the phantom, the new enemies, the decor, the background or the rain. The archive's echo remnants (no lunge) never triggered it.
- **First attributable call:** `bindBuffer(ARRAY_BUFFER, <a buffer earlier bound as an element-array buffer>)`, then `bufferSubData(ARRAY_BUFFER, 0, Uint8Array)`, both from the same Godot WASM function (`wasm-function[67027]` via `_emscripten_glBindBuffer`). This is inside the engine's 2D renderer. Which wolf-attack effect makes the renderer reuse the buffer is **not identified**; it would need engine-level instrumentation, so the conclusion stays at "rain wolf engagement".
- **The probe doesn't cause it:** the no-probe control shows the same console pattern.
- **Visible impact measured:** page rAF frame times are identical with and without the errors (p50 ≈ 8.6 ms, p95 ≈ 14.4 ms), and so is engine FPS (≈108–113 headless). No visual artifact in the screenshots to my reading.
- **Not done:** the game's performance acceptance (memory, load time, lower-end devices, a frame budget). The numbers above are measurements, not an acceptance.

**Edge 157.0.4341.60** (`web-r13-final/edge`) shows the same pattern:
- baseline 1 / 7 / 9 (console 2 / 14 / 18);
- without the rain wolves, or without all enemies, 0 / 0 / 0;
- without the phantom, the new enemies, the decor, the background or the rain, unchanged;
- wolf idle 0, engaged 2;
- rAF p50 ≈ 8.5–8.9 ms, p95 14.4 ms; engine FPS 110–113.

## Commands and results

From the project root, isolated APPDATA; scripts are in `build/r13-evidence/`.

| Check | Result | Log |
|---|---|---|
| Full native suite (final source) | **242 run, 237 passed, 0 failed, 5 skipped** (the 5 network tests, run below) | `logs/full_final.txt` |
| Network tests against the local mock gateway | `test_ai_integration` 3/3; visible loop 2/2 | `logs/e2e_*.txt` |
| Gateway `node --test` | 14/14 | `logs/gateway.log` |
| Contracts (incl. a forest save + live mock) | all pass | `logs/contracts*.log` |
| Keyboard choices / self-check / runner self-check | 5/5, 6/6, 4/4 | `logs/keyboard*.log`, `logs/runner_selfcheck.log` |
| Isolation | exit 0, official slot untouched | `logs/isolation.log` |
| Protection | the 12 real save files and 13 protected documents (ledger `eb4d164d…`) unchanged | — |

Intermediate native runs, kept:
- `skill_desk_before_fix.txt` (the counterexample);
- `nine_1.txt` (a scripted-input override left in place swallowed the real key 3);
- `persist_1.txt` (the check used wall-clock time, which `--fixed-fps` outruns; it now uses frame time);
- `t07_natural_regression.txt` (the Round 12 route, 2/2).

Commands:
```
sh build/r13-evidence/import.sh
sh build/r13-evidence/run_native.sh "" full_final.txt
sh build/r13-evidence/run_e2e.sh test_ai_integration e2e_ai_integration.txt   # mock gateway on 8787
sh build/r13-evidence/run_browsers_final.sh
sh build/r13-evidence/run_reruns.sh
```

Chrome 157.0.8103.79, Edge 157.0.4341.60, final pass on `build/r13-web-697dc19`:

| Run | Chrome | Edge |
|---|---|---|
| Round 13 checks (`web-r13-final`: save failure, fights, WebGL, wolf states) | 45/46 (shell-warrior front sample, see above); fights rerun 26/26 | **46/46** |
| Round 12 checks (`web-r12`: AI loop, gateway down, forest fights, WebGL ladder) | **41/41** | **41/41** |
| Main suite (`web-main`) | **52/52** | **52/52** |
| Round 11 checks (`web-r11`) | **104/104** | **104/104** |
| Epilogue (`web-epilogue`) | 155/156 (+6 info): the solo run's first E at the travel pillar opened nothing; the retry worked | **155/155** |
| Chrome solo epilogue reruns ×2 (`web-epilogue-solo-rerun1/2`) | 36/36 and 36/36, first press opens travel both times | — |

Epilogue outcomes are unchanged: solo R 49, natural P 55, natural I_ACCEPT 55, companion rule P 86.

**The one unexplained failure:** the Chrome solo first-press failure did not reproduce in two reruns, and Edge passed it. The press came right after the chapter-end scene (C32). My hypothesis is that the key arrived while control was still briefly locked after that scene; I have not shown that. It stays recorded as an unexplained one-off, not as passed.

## Entry points for the next independent QA

- **Skill desk:** `tests/test_round13_skill_desk.gd`, or in the game a Mage save at the library desk with `[M_A01, M_A03]` and M_A05 learned: slot 3 offers only M_A05.
- **Nine skills:** import `game/tests/fixtures/save_route_forest_archive_{warrior,mage}_2a08635.json`. Do the four chests as in Round 12, then the mine (tool cabinet, jump the lift shaft, side shaft down, guard console, inspection chest at tile 106 on the lower level), then the library desk.
- **Save failure** (Chrome/Edge): `python -I tools/web_r13_check.py --build <web> --out <new> --browser chrome --fixtures build/r12-evidence/fixtures --only save-failure`. Manually: add the same `IDBObjectStore.put` override as an init script and toggle `window.__qa_idb_fail`.
- **Fights:** `--only fights` (fixtures `r12_forest_{warrior,mage}.json`).
- **WebGL:** `--only webgl` and `--only webgl-wolf`. The switch is `?qa_observe=1&qa_isolate=wolves` (or phantom, new_enemies, enemies, decor, background, rain).

## Status of items not accepted by this round

- **NOT TESTED:**
  - a human ~60-minute timed playthrough;
  - real Chinese IME input;
  - real window focus loss (not retried);
  - ModelScope hosting;
  - a real AI model or provider (the mock only);
  - the game's performance acceptance;
  - Godot file-write failure in the browser (covered natively only).
- **NOT IMPLEMENTED:**
  - a real provider in the gateway;
  - a cross-instance cost budget;
  - formal art and audio.
- **Proposals awaiting the user, not final:**
  - enemy numbers and the elite's lenient retry;
  - the new save-status lines;
  - the 5 s retry interval.
- T07/T15/T16/T20 and the Demo are not declared accepted.
