# Round 11 Progress Record (2026-11-17)

Basis: `docs/qa/Round_10_Independent_QA.md` and `docs/prompts/Claude_Code_Next_Prompt_Round_11.md`, reviewed baseline `60bd6ca`.

## Commits

All on the existing `main` branch: no new branch or worktree, nothing pushed or published, no paid model, no attribution lines. The user's ledger and the independent QA/prompt documents are not in any commit.

| Commit | Content |
|---|---|
| `bc4cb8a` | R11-01..R11-05 fixes, notes-on-load fix, Round 11 tests, browser tools |
| `0c83757` | Companion talk area covers her follow band (found by the Round 11 browser run); browser tool fixes |
| (this record) | |

## How to read the evidence

- **Native** = Godot test runner (`--fixed-fps 60`, isolated APPDATA `build/r11-appdata`). State before a step under test is **rule setup** (labelled `SETUP`/`T:`/`QA:` commits); the steps under test run in the real World with production NPC physics and real input events where stated.
- **Browser** = Playwright keyboard automation of the exported build, isolated profiles under each output folder, reading only the opt-in read-only `?qa_observe=1` snapshot. **Not a human playtest.**
- **Mock gateway** = `gateway/src/dev_server.mjs`, provider `mock`: deterministic pattern matching, **not a language model**. No real model was called anywhere this round.
- Evidence: `build/r11-evidence/` (logs, probes, fixtures with provenance, browser outputs, `BUILD_INFO.txt`).

## R11 findings

### R11-01 — Qi away from her desk locked C30 → C31 → C32 — fixed

**Root cause:** C30 required Qi's recorded location to be `TOWN_LIBRARY`, but nothing ever brought her back once a legal AI plan had taken her elsewhere; nothing else could release C30.

**Fix** (`world.gd`, `proposal_validator.gd`):
- While C30 is due (reunion + pendant, not done), `story_hold(NPC_QI)` = `epilogue_record`: new plans are refused and plans already admitted (including ones restored from a save) are cancelled before any step commits.
- `_qi_record_duty()` (first thing in `_epilogue_progress`): from anywhere but her library desk she walks back. Seen from where Lian is, she really walks in (through the door she would use: the archive door from the archive, the tower road from the tower). Out of view, the walk ends with the area change that carried Lian, like every authored walk.
- If Lian finds her in the archive reading room, she stays and C30 plays there in person (`C30_PLACES`).
- C30 needs her there in person: recorded at a record desk, not in transit, body present and standing.
- The library door says truthfully `C30-X-QI-AWAY` ("Qi is not at her desk.") until she is; no scene is invented. This is a new `-X-` engineering line pending writer review.
- Nothing about her knowledge changes: she does not learn the pendant or the promise.

**Same input, before and after:**

| Input | 60bd6ca (QA) | After |
|---|---|---|
| QA probe `c30_away`: `EV_QI_RECORD` MOVE→archive with C30 due | admitted, completed; C30 blocked | refused `epilogue_record`; C30 completes |
| QA save `qi-away-before-c30.json` (Qi in the archive) | native and both browsers: C30 never completes | Qi walks in from the archive door; C30, PROMISE and FREE each once (native and both browsers) |

**Native tests** (`test_round11_regressions.gd`, all to FREE with AI off):
- the QA input (held);
- the QA save;
- Qi legally in the archive before the pendant;
- Qi legally in the square;
- found in the archive (C30 there);
- the door when she is not yet back;
- a save made mid-walk with the old plan restored (cancelled on load);
- a cancelled cross-area plan (she turns back through the archive door).

Every run checks C30, PROMISE and FREE once and Qi's C30 memory once. The library-stays control is `test_r11_01_qa_input_is_held_while_c30_due` plus the existing R9/R10 suites.

**Existing test adapted:** `test_r10_03_handover_alternative_when_qi_is_away` assumed Qi stays in the archive while C30 is due. It is now two cases:
- before the pendant, the desk alternative still applies (Qi not a witness);
- with the pendant, she returns and the handover is in person.

### R11-02 — ordinary plan MOVEs ignored in contact checks — fixed

**Root cause:** an ordinary MOVE keeps the origin as the recorded location until it commits and sets no `EN_ROUTE`, and contact checks only looked at recorded location + `EN_ROUTE`.

**Fix:**
- `ProposalValidator.moving(state, npc)`: an authored walk (`EN_ROUTE`) or the NPC's own active plan whose current step is an uncommitted MOVE. It is derived from persisted state, so there is no new save field and no SaveCodec or contract change.
- `NpcDirector.in_contact(a, b)` requires all of:
  - the same recorded location;
  - neither NPC in transit;
  - when that place is in view, both bodies present, standing, and within 128 px.

  Out of view, recorded locations are the trusted offscreen state.
- Used by ASK and SHARE (before each commit, every tick), Ling's hand-to-hand handover, and the reunion.
- **Ownership:** `story_hold` still checks only `EN_ROUTE`, so an NPC's own MOVE is never cancelled by its own movement (tested). A story takeover cancels the old plan without the old plan's way back overriding the new authored walk: `_fail` does not send the body back while `EN_ROUTE`, and `_sync_npcs` redirects a body that was walking for a plan.
- When an NPC's own move ends (`plan_updated`), the epilogue re-checks who is where. For example, Ling follows Qi to the square and hands the records over there.

**Same input, before and after (QA probe re-run, `build/r11-evidence/qa-probes-after/`):**

| Field | QA (60bd6ca) | After |
|---|---|---|
| `handover_false_witness` | true | false (with the pendant set, Qi's plan is refused) |
| `b2_share_committed_while_separated` | true | false |

**Native tests:**
- QA repro A without the hold: Qi walks away mid-handover. There is no handover while she walks; Ling follows; at commit time both are standing and within contact; Qi's memory is now true; the handover happens once.
- QA repro B: the SHARE does not reach walking Ling and times out with `target_not_present`; Ling receives nothing.
- Positive case: Qi walks over and tells her. The claim arrives as a `reported_claim` with sender and origin `NPC_QI`.
- Other cases: moving-state rules, takeover keeping the story walk, a saved move restarting from its origin and committing once, duplicate admission refused, step events once.

### R11-05 — visible NPC cross-area MOVE never ran; no body on arrival — fixed

**Root cause:** the world only walked a body when the destination was in the loaded area. Offscreen completion only changed the recorded location; no body was created.

**Fix:**
- `NpcRoutes` (`core/npc_routes.gd`): area links read from the area files' exits, plus the tower road and the maintenance hatch.
- A visible body walks to the exit toward the target area and leaves; the rest of the journey takes `OFFSCREEN_TRAVEL_SEC` out of view.
- If the journey ends in the loaded area, the body walks in through the right entry and the step commits on real arrival.
- A cancelled cross-area move turns the body back into view through the door it left by.
- MOVE between areas with no link is refused (`no_route`); there is no teleport. Player travel rules are unchanged.
- A save made mid-journey restarts the step from the recorded origin (deterministic, commits once).

**Same input (QA `cross-area-move` probe):**

| Field | QA (60bd6ca) | After |
|---|---|---|
| `visible_move_stalled` | true | false: she leaves town; plan completed within 30 s |
| `arrived_in_active_area_without_body` | true | false: body in the archive at x=440, present |

**Native tests:** visible walk out, arrival with a body in the current area, Lian changing area mid-journey, cancel after leaving, and the route table.

### R11-04 — S04 Esc in the focused text box — fixed

**Root cause:** the focused LineEdit consumes key events in GUI input, so the `_unhandled_input` Esc branch never ran.

**Fix:** `DialogueBox` handles Esc/`ui_cancel` on the LineEdit's `gui_input` signal (emitted before the control's own handling) and accepts the event. One press returns to the four fixed choices (or leaves free talk). It never reaches the pause menu. The local match keeps its `[local match]` tag, and typed text never becomes Ling's memory.

**Same input:** QA native probe `one_escape_cancelled`: false → true (mode `choice`, focus released).

**Tests** (`test_round11_input.gd`), using real `InputEventKey` for typing, Esc, Enter, arrows and E; there is no `_free_text.emit` shortcut:
- empty box + one Esc → four choices, no commit, no pause, a choice button focused, then B (+3 once);
- typed text + one Esc → discarded, then D;
- Enter: match confirmed (A + `S04_OWN_WORDS`), match rejected → C, no match → A, empty Enter → B.

**Browser:** six real-key cases per browser (both Esc cases, confirmed, rejected, unmatched, empty Enter) all pass in Chrome and Edge.

### R11-03 — companion took the E key at the pillar — fixed

**Root cause:** the nearest interactable always won, and the following companion often stands nearer than the device.

**Fix:**
- `Interactable.target_priority`: the companion is `-1`, so doors, pillars and devices in reach come first. The HUD prompt follows the same target.
- Her talk area covers her whole follow band (220 px wide), so whenever nothing else is in reach one E talks to her. The browser run found that after walking she settles 53–84 px away, beyond the old ~52 px reach.

**Native tests:**
- the QA's measured positions (Chrome 223.94/235.83, Edge 227.44/227.67): the first E opens `TRAVEL-X-ASK` and the HUD names the pillar;
- a natural approach with the real A key;
- the library door and skill desk beat a nearer Ling;
- talking to her alone;
- after three natural walks (dx 83.5/52.7/80.0), one E talks to her.

**Browser, real natural-P save** (earned 55, no rule fixture), first press only:
- x=232 and x=208 open travel in both browsers;
- talking to her away from devices works on build 2.

The epilogue browser helper now records the first press at every pillar as a real check; a retry is never counted as a first-press pass.

### Also fixed: notes were not drawn when a save was loaded

Found while building the visible loop. `_refresh_notes()` only ran after a state change. It now also runs in `World._ready`. There is a native test for it.

## Visible closed loop: free text → mock gateway → Validator → multi-step action → save/reload

`test_round11_visible_loop.gd` runs over real HTTP against the local mock gateway (`EOR_GATEWAY_E2E=1`) in the real World:

1. Lian walks to Ling at the notice board, presses E, chooses free talk, and types *"Could you check the library record with Qi"* with real keys, then Enter.
2. The mock reply is shown with `[MOCK AI]`. One Esc leaves the talk.
3. The validated plan `EV_LING_NOTE` has four steps: MOVE `TOWN_LIBRARY`, ASK `NPC_QI`, SHARE `CLAIM_CHE_SAID_OLD_TOWER`, LEAVE_NOTE.
4. Ling's body walks from x=916 to x=1812, about 900 px of real distance.
5. A save mid-walk (x=1071), then a load: she sets out again from her origin (x=930 ten frames after loading) and the step restarts.
6. ASK commits face to face: Ling at 1812, Qi at 1736, neither walking. Qi remembers it.
7. SHARE arrives as a `reported_claim` from `NPC_LING`. LEAVE_NOTE puts a note in the world, and Lian reads it with E: "A note from Ling: …".
8. Save, then reload: Ling is still at the library and the note is still there. Each step is committed once.

**Offline variant (dead gateway URL):** the player is told the AI is unavailable. There is no plan, no trust change, Ling stays, and the archive exit still works.

**Results:** 2/2, plus the existing HTTP tests 3/3, all on the final source. The rule precondition is a labelled early-town setup.

**Not covered:** a real model choosing this plan, Chinese IME input, and a browser version of this loop.

## Commands and results (final source `0c83757` unless noted)

| Check | Result | Log / folder |
|---|---|---|
| Godot import | exit 0 | `logs/import.log` |
| Full native suite | **213 run, 208 passed, 0 failed, 5 skipped** (the 5 network tests, run below) | `logs/full_final.txt` |
| Network tests, real time, mock gateway | `test_ai_integration` 3/3; visible loop 2/2 | `logs/e2e_*_final.txt` |
| Gateway `node --test` | 14/14 | `logs/gateway.log` |
| Contracts | all pass; also natural save + live mock request/response, and the QA qi-away save | `logs/contracts*.log` |
| Keyboard choices / self-check / runner self-check | 5/5, 6/6, 4/4 | `logs/keyboard*.log`, `logs/runner_selfcheck.log` |
| Isolation (`check_test_isolation.py`, at `bc4cb8a`) | exit 0, official slot untouched | `logs/isolation.log` |
| QA's own three probes (unchanged except the output folder) | all report the fixed behaviour (tables above) | `qa-probes-after/` |
| Negative checks (each fix disabled) | R11-01 → 7 failing tests; R11-02 → 3; R11-05 → 4; R11-04 → 2; R11-03 → 3; notes → 1; files restored | `logs/negative_checks.log` |
| Player data | 12 files in the real Godot user folder and 13 protected docs (incl. ledger `eb4d164d…`) unchanged against the QA's recorded hashes | — |

Intermediate native runs, kept: `full_first.txt` (a parse error: `priority` clashes with Area2D's own property) and `full_second.txt` (209/205/1 fail: the R10 desk test above, then adapted).

### Browser runs (Chrome 157.0.8103.78, Edge 157.0.4341.60)

| Run | Build | Chrome | Edge | Notes |
|---|---|---|---|---|
| `web-r11-first` (all R11 flows) | 1 (`bc4cb8a`) | 95/98 | 95/98 | 3 failures each, all from my new tool: the C31 scene opening stopped the walk helper; Ling's own first line `E-X-REPORT-*` was not accepted |
| `web-r11-rerun-c30-companion` | 1 | 21/22 | 21/22 | C30→FREE passes; companion talk still fails, a **real UX gap** (dx 55–68 px > reach) → fixed in `0c83757` |
| `web-r11-final` (all R11 flows) | 2 (`0c83757`) | **104/104** | **104/104** | S04 ×6, C30 away→FREE + refresh, old R9 C32 save, pillar first press ×2, companion talk |
| `web-main` (main suite) | 2 | **52/52** | **52/52** | |
| `web-epilogue` (solo R, natural P, natural I_ACCEPT, companion rule, interrupted C32, old ending import) | 2 | **155/155** (+5 info) | **155/155** (+5 info) | paths: solo R 49, natural P 55, natural I_ACCEPT 55, companion rule P 86. The first E at every pillar opened travel (strict check) in all 4 runs per browser. The info lines are incidental choices (S03, C29) answered while walking. |

Builds (`BUILD_INFO.txt`):
- build 1, PCK `6a9bc501…`: its folder was re-exported over by build 2. It is recorded and re-creatable from `bc4cb8a`.
- build 2, PCK `a172b428f1f12190b00b3c34c70e8c28a6c3527bbb7918d42427d3cb82a7ccb2`, WASM `fc74679e…`, kept at `build/r11-web-0c83757`.

The full browser Boss/C23 challenge suite was **not re-run** this round; the native suite still beats the Warden on its routes.

## Corrections to earlier records

- **Round 10's "six two-route playthroughs with no injected trust" was wrong for the low-trust entries.** `test_playthrough.gd` low-trust routes set every NPC's `trust_hidden` to 0 directly: that is rule setup. The routes are now classified as follows:
  - **Natural growth, no injected trust** (start 40): warrior mine→forest P 55, warrior forest→archive AI-off P 55, mage archive→forest I_ACCEPT 55, mage forest→mine N 49, mage archive→mine (no rainy night) R 52.
  - **Rule precondition (trust set to 0):** mine→archive low trust → R 0, and the other low-trust AI-off routes.
  - **Companion rule fixture:** trust 80 + rainy night, labelled `FIXTURE:RULE_SETUP_COMPANION`.
  - No `FIXTURE` event does not by itself prove no state injection.
- The +6/+3 trust sources, the 55/70 thresholds, the knowledge-source table, the new `C30-X-QI-AWAY` line, the 220 px companion talk area and the 128 px contact distance are **implementation proposals**, not user-approved.

## WebGL warnings: minimal repro and measurement plan (no fix claimed)

**Observed** (QA and my Round 10 runs), in both main suites:
- 128 × `bindBuffer: element array buffers can not be bound to a different target`;
- 128 × `bufferSubData: no buffer`;
- then "too many errors, no more errors will be reported".

The real count is therefore **capped**: the console stops reporting. The cause and the impact are unknown.

**Lead from this round (not a conclusion):** console capture worked in every run.

| Runs | Page boots | WebGL errors |
|---|---|---|
| `web-r11-*` (town and archive only) | 13 per browser | 0 |
| `web-main` | — | 128 + 128 per browser (1 capped context) |
| `web-epilogue` | — | 512 + 512 per browser (4 capped contexts) |

So the trigger is likely in an area or feature these flows visit and the town-only flows do not. It is **not yet identified**.

**Plan:**
1. **Repro ladder, one fresh profile per rung**, counting errors with a `WebGL2RenderingContext.prototype.getError` / `bindBuffer` wrapper injected by `add_init_script`, not the capped console:
   - (a) the title screen only;
   - (b) town with rain density 0;
   - (c) town with rain;
   - (d) an area with enemies (canvas particles, hit flashes);
   - (e) the area change / scene reload.

   The first rung where errors appear names the subsystem.
2. **Capture a JS stack** for the first failing call; the wrapper records `new Error().stack`, to see which renderer path issues it.
3. **Compare** with a blank Godot 4.7.2 Compatibility-renderer Web export. If it reproduces there, it is an engine/template issue; keep the evidence and do not patch around it.
4. **Measure only then:** rAF-based frame times (p50/p95) and `performance.memory` over 60 s per rung, Chrome and Edge, before and after any change. Do not declare it harmless without these numbers.

## Not done / not tested

- **NOT TESTED:**
  - a human ~60-minute timed playthrough from a new save;
  - real window focus loss (not retried);
  - browser save-write failure recovery;
  - ModelScope hosting;
  - any real AI model or provider;
  - real-model knowledge leakage;
  - Chinese IME input;
  - the visible AI loop in a browser;
  - Ling reaching the forecourt through her own AI plan;
  - FPS, memory and load performance.
- **NOT IMPLEMENTED:**
  - AI understanding of S04 free text (local deterministic match only);
  - a real provider in the gateway (non-mock returns 503);
  - a cross-instance atomic cost budget (T05);
  - formal art and audio.
- T10/T11/T15/T16/T20 and the Demo are **not** marked complete.

## Next round (after this stability round): minimum T15 / T07 task list

### T15: enemies

The registry has four common enemies (rain wolf, mining construct, crystal sentinel, echo remnant), one elite (mine heavy guard) and the Warden. The training dummy and breakable rocks do not count. GDD §5 still needs the following.

| Missing | GDD focus | Minimum deliverable | Verification |
|---|---|---|---|
| 苔壳虫 (forest common 2) | armour facing; attacks from behind | `EnemyTypes` class with a front armour arc (reduced/blocked damage from the front, full from behind), a turn rate, forest placement | native: frontal vs rear damage for both classes; parry/dodge rules; browser: a real-key fight |
| 荆棘藤怪 (forest common 3) | ground restriction and positioning | rooted enemy with telegraphed ground-thorn zones and a safe-gap pattern; no unavoidable damage | native: zone telegraph timing, safe positions, no damage while dodging correctly |
| 森域盘根者 (forest elite 1) | large-area attacks and displacement | elite with a wide sweep and a root-pull/knockback, a readable recovery window; forest placement off the mainline critical path or with a checkpoint | native: hitbox and displacement tests, both classes win with the starting kit; browser fight |

Each one needs placeholder visuals labelled as such, a GPT art request (no claimed art), drops in `Asset_License_Register`, and per-enemy behaviour tests, not recolours or HP inflation.

### T07: skills, per class

The data has 6 actives, 1 ultimate and 2 passives per class. The record sources below come from a search of the area, registry and scene data. **Eight skills (four per class) have no chapter-1 acquisition source found**, so a player cannot learn them.

| Skill | Kind | Source found | Verification gap |
|---|---|---|---|
| W_A01, W_A02 | dash strike, heavy strike | starting | per-skill damage/cooldown/resource test |
| W_A03 | spin | **none** | needs a source + test |
| W_A04 | counter (needs parry) | mine chest record | parry gate test |
| W_A05 | multi strike (30 rage) | archive chest record | resource test |
| W_A06 | dash strike (needs dodge) | forest chest record | dodge gate test |
| W_U01 | ultimate spin (100) | **none** | needs a source + test |
| W_P01, W_P02 | passives | **none** | need a source; effect via `passive_total` untested per passive |
| M_A01, M_A03 | projectile, self ring | starting | per-skill test |
| M_A02 | area ahead | mine chest record | test |
| M_A04 | area ticks | **none** | needs a source + test |
| M_A05 | projectile | forest chest record | test |
| M_A06 | chain | archive chest record | test |
| M_U01 | starfall (40) | **none** | needs a source + test |
| M_P01, M_P02 | passives | **none** | need a source + effect test |

Also to verify against T07's rule ("loadout only at the library"):
- `skills.json` `loadout_locations` is empty;
- elemental attach/reaction/resonance determinism;
- long-press charge.

Placing the missing sources is a design choice of where/when: candidates are tower chests, Warden victory, or NPC rewards. It needs the user's or the writer's confirmation before content is placed. The engineering tests can be written first.

## Erratum (added in Round 12)

The T07 note above saying `skills.json` `loadout_locations` is empty is wrong: it is `["TOWN_LIBRARY"]`. See `docs/progress/Round_12_Progress.md`.
