# Round 12 Progress Record (2026-11-18)

Basis: the user's Round 12 request (baseline `main@2eb0a99` accepted for the Round 11 fixes) and the independent QA probe `build/independent-r11-review/probe.log`.

## Commits

All on the existing `main`: no branch or worktree, nothing pushed or published, no paid model, no attribution lines. The user's ledger, the independent QA files, the old prompts and the real save are untouched and not in any commit.

| Commit | Content |
|---|---|
| `c7c9e8b` | Skill desk slot fix; the eight missing skill records placed; T07 tests |
| `bee8208` | T15: moss shell, thorn vine, forest rootbinder elite; QA snapshot shows enemy warnings; browser fixture maker and Round 12 browser tool |
| `7f41db2` | Browser tool only (endpoint name, keyboard fighter, WebGL timeline) |
| (this record) | |

The Web build was exported from `bee8208`; the later commits change tools and this record only.

## How to read the evidence

- **Native:** the Godot test runner (`--fixed-fps 60`, isolated APPDATA `build/r12-appdata`).
- **Browser:** Playwright with real key events, isolated profiles under each output folder, and only the opt-in read-only `?qa_observe=1` snapshot. **Scripted automation, not a human playtest.**
- **Natural route:**
  - In native tests, real bot play from the Round 9 real-route saves (`save_route_forest_archive_{warrior,mage}_2a08635.json`: new game → forest + archive investigated → C20 linked, no rule-setup event).
  - In the browser, saves the bot produced from those by real play.
- **Rule setup:** labelled commits (`SETUP`, `T:`, `QA:`) that put a state in place to test one rule. They are not a natural route.
- **Mock gateway:** `gateway/src/dev_server.mjs`, provider `mock`: deterministic pattern matching, **not a language model**.
- Evidence lives in `build/r12-evidence/` (logs, fixtures, browser output folders).

## 1. Skill desk slot defect: fixed

**Root cause** (`game/scenes/ui/game_menus.gd`, `_set_slot`): the code erased the skill from the list, which shifts every later slot left, and then wrote the skill by index. Mage `[M_A01, M_A03, M_A05]` with M_A01 re-picked for slot 1 became `[M_A01, M_A05]`.

**Pre-fix counterexample through the real menu buttons:** `build/r12-evidence/logs/skill_desk_before_fix.txt`, 4 of 5 tests failing. The QA case gives `got ["M_A01", "M_A05"]`; a swap loses a slot; the save after the change and the hotkeys show the lost slot.

**Fix (minimal):**
- **Same slot:** nothing changes (no commit).
- **Skill equipped in another slot:** the two slots swap.
- **Into the empty slot:** an already-equipped skill moves there.
- **Not-equipped skill:** only the chosen slot is replaced.
- **Slots fill in order:** an empty slot's button opens only once the slot before it is used. The saved loadout stays gap-free, so there is no save format change.

**After:** `test_round12_skill_desk.gd` 5/5 (`logs/skill_desk_after_fix.txt`). Every change goes through the desk's real buttons:
- same skill in the same slot;
- swaps;
- a new skill replacing one slot;
- a two-slot loadout (slot 3 can be filled; with one equipped, slot 3 waits);
- save/reload;
- keys 1, 2, 3 (real key events) cast slots 1, 2, 3 in the shown order.

**Start-of-game behaviour:**
- After C04 the loadout is the two starting actives in slots 1–2 (Warrior W_A01, W_A02; Mage M_A01, M_A03). Slot 3 is empty, and key 3 does nothing.
- At the desk, slot 3's button is open, and a newly learned active can be put there.
- The ultimate and the passives are not slotted by hand. The first learned ultimate and the first two learned passives are equipped automatically.

**Correction to my Round 11 record:** I wrote that `skills.json` `loadout_locations` is empty. That was wrong: it is `["TOWN_LIBRARY"]`, and `test_no_reconfiguration_outside_the_library` now asserts it.

## 2. T07: the chapter-1 skill loop

### Sources, by skill

The learning entry for every record is the library skill desk (town tile 52), the only desk in the game (asserted). Records are learned there; the loadout can only change there.

**Warrior**

| ID | Kind / effect (data) | Source | Earliest |
|---|---|---|---|
| W_A01 | dash strike 14, cd 4 s | starting (C04 supply crate) | class choice |
| W_A02 | heavy strike 24, armour break 50%, stagger, cd 6 s | starting | class choice |
| W_A03 | spin 3 × 8, radius 56, cd 7 s | **new** town eaves chest (tile 47, on the awning) | investigations open + class chosen |
| W_A04 | counter 30, needs a parry within 1.5 s, stagger | mine inspection chest (existing) | mine route, lower level |
| W_A05 | 3 strikes 12/12/20, 30 rage | archive gallery chest (existing) | archive, after the ladder |
| W_A06 | pursuit dash 16, needs a dodge within 0.8 s | forest collector chest (existing) | forest, collector |
| W_U01 | ultimate spin 6 × 10, radius 72, 100 rage | **new** tower scaffold chest (tile 51, row 8) | tower forecourt, before the Boss |
| W_P01 | +10% physical damage | **new** forest far bank chest (tile 76) | forest, past the crossing |
| W_P02 | +15 max HP | **new** archive gallery chest (tile 41) | archive, after the ladder |

**Mage**

| ID | Kind / effect (data) | Source | Earliest |
|---|---|---|---|
| M_A01 | fire bolt 12 (8 mana); held 0.5 s: 26 (16 mana) | starting | class choice |
| M_A03 | frost ring 10, slow 40% for 3 s (14 mana) | starting | class choice |
| M_A04 | frost field 4 × 6 (20 mana) | **new** town eaves chest | investigations open + class chosen |
| M_A02 | fire burst 22 after 0.35 s (18 mana) | mine inspection chest (existing) | mine route |
| M_A06 | chain lightning 12, 2 jumps (16 mana) | archive gallery chest (existing) | archive |
| M_A05 | lightning bolt 14, pierces; held: 28 (18 mana) | forest collector chest (existing) | forest |
| M_U01 | starfall 20 per element, needs resonance 3, 40 mana | **new** tower scaffold chest | before the Boss |
| M_P01 | +15% elemental damage | **new** forest far bank chest | forest, past the crossing |
| M_P02 | +6 mana per elemental reaction | **new** archive gallery chest | archive, after the ladder |

### Why these places

- **Missing actives → town eaves.** Town is the hub every route passes through, so this is a guaranteed early exploration reward that doesn't depend on which investigation the player starts with. It needs two jumps onto the awning and eaves above the square (rows 11 → 8, each step 96 px; the jump height is 112 px).
  - It opens once investigations are open (C03) and a class is chosen; the existing exit lines explain what to do otherwise.
  - This gate prevents a classless player from emptying it. Opening it before C04 would otherwise give no record and burn the chest.
- **Passives → two different revisitable mid-game points:**
  - the forest past the broken-bridge crossing (the high route needs no puzzle, so both classes reach it);
  - the archive gallery (anyone can crank the ladder; no route item is needed).

  Both areas stay open for return after their investigations and after the Boss. A player who skips one area can come back.
- **Ultimates → tower forecourt scaffold.** It's on the climb to the maintenance hatch, so every player reaches it before the Boss. The tower's exit to town is open, so the player can walk back to the library, learn it, and use it in the tower interior and against the Warden.
- **Mechanism:**
  - the existing chest handler with new chest ids, so saves that already opened the old chests still find the new ones (tested from saves where the old forest and archive chests were opened);
  - no random drops, AI consent, ending or single-route requirement;
  - existing sources are unchanged and nothing is placed twice.
- A pickup toast says records are learned at the library desk (new UI line `SKILL_RECORD_HINT`, en/zh).

### Verification

**Natural route** (`test_round12_t07_natural.gd`, both classes, real play only from the real-route saves). Every step passed:
1. Town eaves by two real jumps.
2. Archive gallery (climb, chest, down).
3. Forest far bank: walking past the moss shell, which the bot fights by reading its warnings; a field loadout change is refused.
4. Tower scaffold before the Boss.
5. Walk back to town.
6. At the desk, learn every record through the menu; put the new active in slot 3.

Results, warrior:
- W_P02 adds exactly +15 max HP;
- key 3 spins 3 hits on the dummy;
- key 4 is refused without 100 rage;
- rage is built by attacking with J, then key 4 casts W_U01 (≥6 hits; rage spent).

Results, mage:
- key 1 attaches fire;
- key 2 melts it, and the M_P02 refund shows in the mana;
- key 4 is refused at resonance < 3;
- key 3, then a **held** key 1 (charged bolt), builds resonance to ≥3, and key 4 casts M_U01.

Then save and reload: learned skills, loadout and passive HP are all unchanged.

This route did forest + archive, so the mine record (W_A04 / M_A02) was not collected. 8 of 9 skills is the expected result there. The mine chest itself is opened by the existing real route playthroughs (`test_playthrough.gd` mine routes).

**Rules** (`test_round12_t07_rules.gd`, rule setup, no equipment so no crit), exact numbers on fresh dummies:
- every active of both classes;
- unequipped actives refused;
- W_A04 needs a real perfect parry, W_A06 a dodge, W_A05 30 rage, W_U01 100 rage (real parries build it);
- M_A01 charged through the held key: 26 damage, cost 16;
- fire → frost melt with resonance 2; a third element reaches 3;
- M_U01 refused below resonance 3 or 40 mana;
- resonance caps at 5 and decays after 8 s;
- passives: W_P01 ×1.1, W_P02 +15 HP, M_P01 ×1.15, M_P02 +6 mana on a reaction;
- the desk menu at any non-library location changes nothing; the Tab inventory shows skills read-only; one desk only.

5/5 pass.

## 3. T15: the three missing enemies

All three use **placeholder polygon visuals**; no art assets were made or claimed. Numbers are first-pass tuning.

| Enemy | Where | Rule | The answer |
|---|---|---|---|
| 苔壳虫 MOSS_SHELL | forest tile 60, on the path | front 25% damage, back 150%; the shell turns toward Lian only after 0.9 s (frost slows the turn); attack = a roll that passes through her | let it roll past, hit its back while it recovers (1.1 s) |
| 荆棘藤怪 THORN_VINE | forest tile 92, on the path | rooted; marks 64 px zones on the ground for 1.0 s, one under Lian, 64 px safe gaps; then the thorns erupt (0.35 s); recovery 1.2 s | step 64 px into a gap (0.3 s at run speed), strike in the recovery |
| 森域盘根者 FOREST_ROOTBINDER (elite) | forest tile 127, an optional clearing | close (≤170 px): root sweep on both sides, low (jump it); 170–270 px: a grasp along the ground that pulls Lian in (dodge through it, or stand behind); then a 1.5 s counter window; leashed to its clearing | jump / dodge, then counter |

**Elite entry, retry, reward, return:**
- **Entry:** it stands 256 px past the last forest contact (tile 119) and only notices Lian within 200 px. The forest investigation never needs it (the existing route playthroughs complete the forest without it).
- **Retry:** a death in the clearing respawns Lian at her last checkpoint. The elite keeps its current HP until the forest is re-entered, and then it is back at full HP.
- **Reward:** the defeat sets `F_ROOTBINDER_CLEARED` (it doesn't return) and rolls its loot table once (seeded): coins, fibre and a guaranteed fine/rare equipment piece.
- **Return:** walk back west to the forest exit.

**Tests:**
- **Rules** (`test_round12_enemies.gd`):
  - shell: exact front/back damage; the roll passes and it recovers back-first; the turn is late (≥40 frames).
  - vine: zones warned, regular spacing, one under Lian; standing in a gap is unhurt, standing in a zone is hurt.
  - elite: the sweep is jumped, then a long window; the grasp hurts and drags when stood in and is dodged through; the leash holds.
- **Both classes beat all three** with only the starting kit and **no equipment** (weaker than real play), using a shared warning-reading fighter (`tests/enemy_fighter.gd`).
  - That fighter times its answers exactly, so it shows the fights are fair and readable for each class, not how hard they are for a person.
  - Results: warrior shell / vine / elite at 111, 100 and 120 of 120 HP; mage at 90, 90 and 90 of 90 HP.
- **Real forest** (`test_round12_forest_scene.gd`, natural route saves, both classes):
  - the elite stays in its clearing when Lian is at the last contact;
  - death and respawn, then re-entry gives full HP;
  - defeat, the flag and the reward;
  - after leaving and re-entering, it is gone;
  - the way back to town.
- The route bot now answers the new enemies' warnings, and **all existing route playthroughs still pass** through the forest.

The full native suite (234 run, 229 passed, 0 failed, 5 skipped) includes them.

## 4. Web evidence

Build: `build/r12-web-bee8208`, from `bee8208`.
- PCK `37b8c554dfb1ef44c386a0440ba869fb2dd5b6c005f8b1d43043136e6e150ff0`
- WASM `fc74679e3b97f76878947fcd4fbe1268cbfa6188182a2e33bbc3f5dc9bfa57d0` (unchanged)
- JS `33c94cb3…`, HTML `804a5935…`

Browsers: Chrome 157.0.8103.79, Edge 157.0.4341.60. Every run uses new profiles under its output folder.

| Run (folder under `build/r12-evidence/`) | Chrome | Edge | Notes |
|---|---|---|---|
| `web-r12-first` | 35/40 | — | **kept**; failures were all in my new tool: wrong endpoint name in one check (the game calls `/v1/npc/dialogue`; the loop itself passed), and the keyboard fighter chased the first-listed wolf and could not climb the forest's one-tile step (traced in `web-r12-debug-fight`) |
| `web-r12-debug-fight`, `-fight2`, `-webgl` | forest fights / WebGL only | — | diagnostic reruns after the tool fixes (fights 14/14; ladder) |
| `web-r12-final` | **41/41** | **41/41** | AI loop, gateway down, warrior and mage forest fights with real keys, WebGL ladder |
| `web-main` (main suite) | **52/52** | **52/52** | |
| `web-r11` (Round 11 flows) | **104/104** | **104/104** | |
| `web-epilogue` | **155/155** (+5 info) | **155/155** (+5 info) | solo R 49, natural P 55, natural I_ACCEPT 55, companion rule P 86; the first E at every pillar opened travel |

### AI loop in the browser (mock gateway, not a model)

Starting from `r12_ai_town.json`, all by real keys:
1. Walk to Ling, press E, choose free talk.
2. Type *"Could you check the library record with Qi"* into the game's own text box and press Enter.
3. HTTP 200 from `127.0.0.1:8787/v1/npc/dialogue`.
4. The validated `EV_LING_NOTE` plan: move, ask, share, note.
5. Ling visibly walks.
6. Pause → save, refresh, Continue mid-walk: she sets out again from her origin.
7. She reaches the library, asks Qi, passes on her report (Qi gets a `reported_claim` from `NPC_LING`) and leaves one note, which Lian reads with E.
8. Save, refresh, Continue again.

Every plan step is committed exactly once (`[1, 1, 1, 1]`), and nothing runs again after the refresh. Both browsers pass.

**Gateway down:** with the gateway requests refused at the network layer, the same words produce no plan, the requests visibly fail, and Lian still enters the archive (the main path continues). Both browsers pass.

### Forest fight with real keys

From the natural-route forest saves:
- A keyboard fighter beats wolf 4, then the thorn vine (warrior HP 108 → 102, mage 74 → 66 in Chrome).
- It reads the vine's marked zones from the read-only snapshot and steps into the gaps.
- The kill is recorded in the save.
- Both browsers, both classes pass.

The fighter is scripted, not a person.

### WebGL: ladder result

Measured with an uncapped probe (`tools/web_r12_check.py`):
- it wraps `bindBuffer` and `bufferSubData`, reads `getError()` after each call, and keeps the first JS stack;
- each rung runs in a fresh profile;
- rAF frame times are recorded over 5 s per rung.

Chrome 157.0.8103.79 (`web-r12-debug-webgl`; the same pattern in `web-r12-final` for Chrome and for Edge 157.0.4341.60: d 10 / 10, e 16–17, every other rung 0):

| Rung | Invalid bindBuffer / bufferSubData | Frame p50 / p95 ms |
|---|---|---|
| a title, idle | 0 / 0 | 8.6 / 14.4 |
| b town loaded, idle | 0 / 0 | 8.5 / 14.4 |
| c town, walking | 0 / 0 | 8.5 / 14.4 |
| d forest loaded (≈8 s idle, then measured) | 10 / 10 | 8.5 / 14.4 |
| e forest, walking among enemies | 17 / 17 | 8.5 / 14.4 |
| f archive after one area change | 0 / 0 | 8.5 / 14.4 |
| g archive, beside the echo remnants | 0 / 0 | 8.4 / 14.4 |

- **First occurrence (repeatable):** loading the forest. The first poll after the load (~0.01 s) already shows 1, with a rain wolf attacking on screen.
- **Call:** `bindBuffer(ARRAY_BUFFER, <a buffer earlier bound as an element-array buffer>)`, then `bufferSubData(ARRAY_BUFFER, 0, Uint8Array)`, both from the same Godot WASM function (`wasm-function[67027]`, called through `_emscripten_glBindBuffer`). This is inside the engine's renderer, not game script.
- **Visible impact measured:** none in frame times (identical p50/p95 to the clean rungs). The screenshots of each rung show no visible artifact to my reading.
- **Not identified:** which forest content triggers it. The forest is the only area with rain wolves and the translucent phantom, and echo remnants alone (archive) don't trigger it; that is a hypothesis for the next bisect, not a cause.
- **Earlier "capped" counts:** Chrome stops logging after "too many errors". The probe counts are lower bounds for the probe window only; the console totals in long suites remain capped.
- **Next step:** a diagnostic build or scene variant without the phantom, then without wolves, keeping the same probe. No fix is claimed; it is not declared harmless beyond the measured frame times.

## Commands and results

All from the project root, isolated APPDATA (`build/r12-appdata`); scripts in `build/r12-evidence/`.

| Check | Result | Log |
|---|---|---|
| Godot import | exit 0 | `logs/import.log` |
| Full native suite (final source) | **234 run, 229 passed, 0 failed, 5 skipped** (the 5 network tests, run below) | `logs/full_final.txt` |
| Network tests against the local mock gateway, real time | `test_ai_integration` 3/3; visible loop 2/2 | `logs/e2e_*.txt` |
| Gateway `node --test` | 14/14 | `logs/gateway.log` |
| Contracts | all pass; also the three browser fixtures and a live mock request | `logs/contracts*.log` |
| Keyboard choices / self-check / runner self-check | 5/5, 6/6, 4/4 | `logs/keyboard*.log`, `logs/runner_selfcheck.log` |
| Isolation | exit 0, official slot untouched | `logs/isolation.log` |
| Protection | the 12 real save files and 13 protected documents (incl. ledger `eb4d164d…`) are unchanged against the recorded hashes | — |

Intermediate runs, kept:
- `skill_desk_before_fix.txt` (the counterexample);
- `t07_natural_1..4.txt` (my test's assumptions: the route skips the mine; the dummy had been knocked aside; the ultimate was pressed during a swing);
- `t07_rules_1..3.txt` (test timing);
- `enemies_1..4.txt` (the shell first stopped at Lian, because player bodies are on the world layer and were blocking it, so its roll now passes through her; the grasp case was set up too close; the mage fighter kited out of reach);
- `forest_scene_1..2.txt` (the walk helper fought the elite while staging the death);
- `full_1.txt` (234/229/0, before the snapshot change).

Commands:
```
sh build/r12-evidence/import.sh
sh build/r12-evidence/run_native.sh "" full_final.txt
sh build/r12-evidence/run_e2e.sh test_ai_integration e2e_ai_integration.txt   # mock gateway on 8787
python -I tools/web_r12_check.py --build build/r12-web-bee8208 --out build/<new> --browser chrome --fixtures build/r12-evidence/fixtures
sh build/r12-evidence/run_browsers_final.sh
```

## Saves and routes for the next independent QA (normal entry)

- **Skill desk:** any save at the library desk (town tile 52). Mage `[M_A01, M_A03, M_A05]` is reproduced by the menu test; from the natural saves below, collect and learn, then re-pick a slot.
- **Natural T07 route, both classes:** import `game/tests/fixtures/save_route_forest_archive_{warrior,mage}_2a08635.json` (town, real route). Then:
  1. jump onto the awning (tile ~40) and the eaves (tile 47) → chest;
  2. archive door (58) → crank the ladder if needed → gallery → chest at tile 41;
  3. forest past the crossing → chest at tile 76;
  4. tower road (106) → scaffold rows 11 → 8 → chest at tile 51;
  5. back to town → library desk.
- **Forest enemies (browser fixtures):** `build/r12-evidence/fixtures/r12_forest_{warrior,mage}.json`, made by real bot play from those saves; Lian is at tile ~78. Wolf 4 is ahead, the thorn vine at 92, the elite clearing past tile 119.
- **AI loop start:** `build/r12-evidence/fixtures/r12_ai_town.json` (labelled rule setup: early town, Ling at the notice board). Talk to Ling → free talk → type → Enter, with the mock gateway on 127.0.0.1:8787 and the page served from 127.0.0.1:8060.
- Fixture hashes are printed in `logs/make_fixtures.log`; the maker is `game/tests/make_r12_fixtures.gd`.

## Status of items not accepted by this round

- **NOT TESTED:**
  - a real AI model or provider (all AI here is the local mock);
  - real Chinese IME input (keys typed were English);
  - a human ~60-minute timed playthrough;
  - real window focus loss (not retried);
  - recovery from a failed browser save write;
  - ModelScope hosting;
  - performance acceptance (only the frame times above were measured; no memory or load-time budget).
- **NOT IMPLEMENTED:**
  - a real provider in the gateway;
  - a cross-instance cost budget;
  - formal art and audio (new enemies use placeholder polygons).
- **Proposals awaiting the user, not final:**
  - record placements;
  - enemy numbers;
  - the elite's lenient retry (it keeps its HP until the area is re-entered);
  - the new UI line;
  - the Round 11 trial values (trust thresholds, Qi's desk line, 220 px, 128 px), as agreed.
- T07/T15/T16/T20 and the Demo are not declared accepted; the next independent QA decides.
