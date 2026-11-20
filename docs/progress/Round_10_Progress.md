# Round 10 Progress Record (2026-11-17)

Basis: `docs/qa/Round_9_Independent_QA.md` and `docs/prompts/Claude_Code_Next_Prompt_Round_10.md`.

## Commits

All on the existing branch: no new branch, nothing pushed or published.

| Commit | Content |
|---|---|
| `1c2bf67` | R10-01..R10-03 and the per-NPC AI context filter |
| `af0cbad` | S04 "own words" answer and Ling-away handling; earned relationship sources; memory/action closure tests; browser epilogue checks rewritten |
| `3fa7801` | QA snapshot reports line ids for standalone lines; browser helper fixes |
| `b99a5b8` | Browser helper fixes only: archive door x, travel menu confirmation, per-run reruns |
| (this record) | |

## How to read the evidence

**Native runs** use the Godot bot with labelled rule setup where noted.

**Browser runs** are instrumented keyboard automation:
- they send real key events and read the opt-in, read-only `?qa_observe=1` snapshot;
- they are not a human playtest of readability, difficulty or play time.

**Fixture types:**
- **Natural route save:** produced by real bot play with no rule-setup event.
- **Rule fixture:** carries a labelled event (`FIXTURE:...` or `SETUP`/`TEST:` in native tests).

## R10 findings

| Finding | Status | Evidence |
|---|---|---|
| R10-01 C32 not resumable after an autosave | **Fixed.** See below. | See below. |
| R10-02 plans admitted earlier still executed | **Fixed.** See below. | See below. |
| R10-03 reunion committed on target location | **Fixed.** See below. | See below. |

### R10-01: C32 resumes after an interruption

**Fix:**
- After `C31:PROMISE`, the companion note and C32 run in `_c32_finish()`.
- Any load of a save holding `PROMISE_9` without `FREE_EXPLORE_10` plays them again by itself. Nothing is asked again; no path, trust, companion or memory changes.

**Native tests** (`test_round10_regressions.gd`):
- Production autosave captured during C31-X-COMPANION, C32-01 and C32-02, for all five paths P, R, I_ACCEPT, I_DECLINE and N.
- Each captured file is re-imported and finishes. Checked each time:
  - FREE recorded once, PROMISE once;
  - the same path, companionship and trust;
  - no duplicate memory;
  - the same resolution;
  - the companion is beside Lian.
- A finished save does not replay C32.

**Release browser** (Chrome and Edge, solo R and natural P runs):
- At C32-01, wait 3.5 s (the autosave fires), refresh, then Continue.
- C32 resumes by itself, and FREE and PROMISE are each committed exactly once.

**Negative check:** with the resume call removed, all five path tests fail.

### R10-02: story holds checked at execution

**Fix:** `ProposalValidator.story_hold()` is checked when a plan is proposed and in `check_step_target()`, i.e. before every step starts and on every tick before it commits. Holds:
- **A-Che** while walking home and until the reunion.
- **Ling:**
  - while a companion;
  - from A-Che's arrival or her escort until the promise;
  - while on an authored walk.

**Cancellation semantics:** a held plan ends with its step `failed` and the rest `cancelled`, the reason recorded (`on_the_way_home`, `epilogue_duty`, `travelling_with_lian`, `authored_walk`). A body walking for the cancelled MOVE is sent back to its recorded location. After the hold ends the NPC accepts new plans.

**Native tests:**
- The QA case:
  - a legal `EV_CHE_REUNION` plan, admitted before the resolution, is cancelled after it;
  - A-Che stays in the watch room, and no `:s0` event is committed;
  - Qi's own legal plan still completes.
- A step at 5.9/6.0 s of travel is refused one tick later, cancelled once, and replay repeats nothing.
- A save holding an `in_progress` plan is cancelled on load.
- Ling's pre-duty plan and an old companion plan are both cancelled.

**Negative check:** without the execution-time hold, all four tests fail (A-Che reaches TOWN_LIBRARY again).

### R10-03: arrival, not target

**Fix:**
- An authored move that Lian can see records `EN_ROUTE:<npc>:<origin>`.
- The flag clears only when the body really reaches its anchor, or with a real area change for a walk she cannot see.
- A loaded save sets the walker out again from where it started (no teleport, no skipped arrival).
- The reunion, Ling's handover to Qi and C31 all require real arrival.
- The handover is split in two: Ling sets out for Qi, then the handover is recorded on arrival.
  - If Qi is somewhere Ling cannot go, Ling leaves the records on the library desk (`LING_RECORDS_ON_DESK`). Qi gets no witness memory.
- C31 starts as soon as Ling arrives, even if Lian already stands on the bridge.

**Native tests:**
- **The QA case:** at C28-01 and C28-07 both bodies stand at the square (±2 px), not walking, and both in the scene with Lian. Nothing (scene, memory, claim) is committed while they walk.
- **Other cases:**
  - a reload mid-walk (they set out again; loading commits nothing);
  - offscreen completion by one area change;
  - the handover on arrival, and the desk alternative;
  - C31 waiting for Ling, then starting on her arrival.
- **Route plays:** all six two-route plays now wait in real time, with no extra area changes.

**Negative check:** with en-route recording disabled, all five tests fail.

## AI request context (request construction only)

**Fix:** `KnowledgeFilter` plus `registry.json` → `event_knowledge`, default deny.

- **Fields filtered per receiving NPC:**
  - `world_event_ids` holds only events this NPC has a source for: public, public-after a record, took part, told in person, heard the ending, or holds the memory.
  - `evidence_ids` holds only evidence it watched verified or was shown.
  - `allowed_template_ids` holds only templates whose conditions it can know.
- **Unchanged:** `known_claim_ids` was already limited by `can_disclose`; memories are the NPC's own.

**Tests:**
- **The QA case:** with the QA's own browser save as a fixture, Qi's request no longer holds PENDANT_8, PROMISE_9, the path, C28_ATTENDED, LING_LIBRARY_NIGHT or REUNION_WAIT.
- **Every NPC's request:** each event in it has a source, and no NPC gets PENDANT_8.

**NOT TESTED:** no real model was called, so nothing here proves a real model does or does not leak. The local mock does not read these fields.

## S04 and Ling away

### "In my own words…" (a fifth option at S04-06)

- Lian types an answer. A **local, deterministic matcher** maps it to one of the four authored attitudes (A/B/C/D; negated fear counts as D), and the player confirms.
- The authored branch then plays, with the same lines and the single `S04:RESPONSE` commit.
- If there is no match, or the player rejects the match or presses Esc, the four choices return.
- **Not AI:** the screen tags the match as "[local match]", and the typed text is not stored in any memory.
- AI-understood free input for S04 is **NOT IMPLEMENTED**.

### Ling away from town

- **On the first return with evidence:** a truthful note (`S04-X-AWAY`) appears and the journal records it. No invitation is made and no Ling body is invented. She is invited once she is back.
- **Before the tower:** if she is still away, a one-time note says so and the player goes on. No fallback offer is made, and the investigation routes are never blocked.

## Relationships and C31

### Earned sources (authored, offline, once each)

| Source | Ling trust |
|---|---|
| Start | 40 |
| S04 answer A/B/C (unchanged) | +3 |
| Lian tells Ling in person, in town, that A-Che is alive (new scene `C24_LING_TOLD_IN_TOWN`), after the C02 promise | +6 |
| ... the same telling without the C02 promise | +3 |
| Lian attends the reunion (inside `C28:REUNION`) | +6 |

- The forecourt telling (`C24_LING_RECEIVES`) shares the same once-only event.
- Ling learns of the rescue as Lian's report (`reported_claim`, sender PLAYER), not as a fact.
- The telling comes before the ending report when both are pending.

### Thresholds (proposals, all need your review)

| Condition | Rule |
|---|---|
| Willing | trust ≥55 with the rainy night, or ≥70 |
| Proposes (path I) | willing, duties done, and the reunion attended |
| Tender lines | trust ≥55, the night answered A or B, and joined; never after a refusal |

Skipping the reunion or refusing an invitation costs nothing.

### Natural reachability

Six two-route plays from new saves, with no fixture and no injected trust. The gateway is unreachable throughout; one route also has AI disabled outright.

| Route | Reunion | C31 | Ling trust |
|---|---|---|---|
| Warrior mine→forest | attended | **P** (companion) | 55 |
| Mage forest→mine | skipped | N | 49 |
| Warrior forest→archive (AI off) | attended | **P** (companion) | 55 |
| Mage archive→forest | attended | **I_ACCEPT** (companion) | 55 |
| Mine→archive, low trust, AI off | skipped | R | 0 |
| Mage archive→mine (no night) | attended | R (52 < 70) | 52 |

- The **browser** natural runs start from `route_natural.json` (real route, trust 43, no rule event). By keyboard they tell Ling, attend the reunion, and reach:
  - **P** at 55 by invitation;
  - **I_ACCEPT** at 55 by her proposal.
- The trust-80 rule fixture still runs separately as `companion-rule` and is labelled as such.

### Memory/action closure

These are local rules only; no model is involved:
- a delayed AI result after a story change is refused (`stale_revision`);
- the same result twice is refused (`duplicate_request`);
- memories, received claims (with sender, origin and claim type) and facts survive export/import;
- a report is never promoted to a fact;
- plans are re-checked at execution (see R10-02).

## Commands and results

Game source `3fa7801`; tool `b99a5b8`.

| Check | Result | Log / evidence |
|---|---|---|
| Full native suite (`--fixed-fps 60`, isolated APPDATA) | 183 run, 180 passed, 0 failed, 3 skipped (the network trio), 0 errors | `build/r10-evidence/logs/test_log_godot_full.txt` |
| HTTP E2E, real time, local **mock** gateway | 3/3 | `…/test_log_godot_ai_e2e_realtime.txt` |
| Round 10 focused suites | regressions 15, context 6, relationship 9: all pass | `…/dev_r10_after_line.txt` and others |
| Negative checks (each fix disabled) | R10-01: 5 fail; R10-02: 4 fail; R10-03: 5 fail; then restored | `…/neg_r10_0{1,2,3}.txt` |
| Gateway `node --test` | 14/14 | `…/test_log_gateway.txt` |
| `check_contracts.py` (+ the natural save; live mock) | all passed | `…/check_contracts*.txt` |
| Keyboard choice check | 5/5 | `…/check_keyboard_choices.txt` |
| Keyboard wrapper self-check | 6/6 | `…/check_keyboard_selfcheck.txt` |
| Runner self-check | 4/4 | `…/check_runner_selfcheck.txt` |
| `check_test_isolation.py` | all runs exit 0; official slot untouched | `…/check_test_isolation.txt` |
| Web export | exit 0; PCK `df3ba251…`; WASM unchanged | `build/r10-evidence/BUILD_INFO.txt` |

### Browser runs, every run kept and listed separately

| Run | Chrome | Edge |
|---|---|---|
| Main suite | 52/52 | 52/52 |
| Full tower/Boss/endings/epilogue (tool `3fa7801`) | **170/175**, see note 1 | **149/151**, see note 2 |
| Epilogue rerun (archive fix) | 151/151 | **149/151**, see note 3 |
| Edge solo epilogue rerun (travel fix) | — | 35/35 |
| Warden-only rerun | 12/12 (Warrior 58 s, Mage 212 s) | — |
| **Final epilogue pass, tool `b99a5b8`** | **154/154** | **151/151** |

1. **Chrome full run:** the 5 failures are the Mage Warden fight. Windows entered Modern Standby at 00:08:53 / 00:11:00 and stayed there until 03:54:44 (System log, Kernel-Power 506/507), mid-fight. The script then timed out at "13713 s". This is not a game result; the fight was rerun (Warden-only rerun).
2. **Edge full run:** the 2 failures are the `companion-rule` archive entry. The tool walked to x=1840, but the door is at tile 58 (x=1872), so Ling at x=1812 was the nearer target. This is a tool bug. In the same run, Warrior won in 58 s and Mage in 167 s.
3. **Edge epilogue rerun:** the 2 failures are the solo run's travel step. The tool pressed E at the gate pillar and did not confirm the travel menu before choosing. Tool bug, fixed.

**Final epilogue pass, four runs per browser:**
- **solo** (real route, ISOLATE): R at trust 49, with the R10-01 refresh at C32-01.
- **natural** (real route): P at 55, with the R10-01 refresh.
- **natural-proposal** (real route): I_ACCEPT at 55.
- **companion-rule** (labelled trust 80): P.

The Chrome count is higher because of helper retries (walking to Ling, the travel pillar), not different coverage. Plus the R9-01 refresh and the Round 8 E01 import.

Other notes:
- The independent QA's failed runs (Chrome 43/45, Edge 39/41) are untouched in `build/codex_r9_review_20261115/`.
- Incidental choices answered while walking (S03 in town, the C29 prompt) are recorded as INFO.
- **Observed, not fixed:** once in Chrome, Ling (as a companion beside Lian) took the travel pillar's E key and played her pending ending reaction. The nearest target wins, so a companion standing close can intercept object interactions. This is a UX issue for review.

## WebGL

No page errors anywhere. The 4 console errors per main run are the deliberate CORS/offline tests.

| Run | WebGL warnings (excluding the cap notice) | Cap notices |
|---|---|---|
| Main | 256 each | 1 each |
| Full Boss suite | Chrome 2176, Edge 2190 | 7 each |

The cause is still **not established**; the warnings are neither fixed nor shown to be harmless, and performance was not measured.

## Open / NOT TESTED / NOT IMPLEMENTED

**NOT TESTED:**
- a person's ~60-minute timed playthrough and human readability/difficulty;
- true window focus loss;
- browser failed-write recovery;
- ModelScope;
- any real model provider (and so real-model leakage);
- Ling reaching the forecourt through a real AI plan.

**NOT IMPLEMENTED:**
- AI-understood S04 free input (a local matcher only);
- a real provider adapter in the gateway (mock only; non-mock returns 503);
- a global budget across Worker instances (T05).

**Proposals needing review:**
- the new `-X-` lines: C24-X-TELL-*, S04-X-OWN-*, S04-X-AWAY*;
- the trust deltas (+6 kept promise, +6 attended reunion);
- the 55 thresholds and their context conditions;
- the `event_knowledge` table (who may know what);
- the handover desk alternative;
- walkers resuming from their origin after a load.

**Still open:**
- two missing common enemies and one missing elite;
- per-skill acquisition and effect checks;
- production art and audio;
- performance;
- release checks.

T15/T16/T20 and the Demo are **not** marked complete. Publication remains your decision.

## Art requests (placeholders in use)

- Ling hearing the news in town.
- The S04 typed-answer panel.
- Walkers arriving at the square.
- The library desk with A-Che's records.
- Plus the Round 9 list.
