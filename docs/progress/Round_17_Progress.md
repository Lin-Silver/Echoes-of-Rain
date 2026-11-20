# Round 17 Progress Record (2026-11-18)

Basis:
- the user's Round 17 request (baseline `main@43f16c9` accepted as the Round 16 offline mainline playtest baseline);
- `docs/prompts/Claude_Code_Next_Prompt_Round_17.md`;
- the independent QA probe `build/independent-r16-review/probe.gd` and `probe.log`.

**Design decision (user):**
- When Ling clearly refuses, nothing is offered to confirm, no promise is created, and the plan for that request does not run.
- If she suggests something else instead, she says it is a different suggestion, and the player chooses.
- What the player sees as her decision, what really happens, and what is remembered must agree.

**No NVIDIA call was made** (the budget file stays at 80/80, not reset). Evidence comes from the existing real samples (call 80 reply and save), the QA probe inputs, the deterministic **mock** gateway, native runs and the new Web build. Each result says which.

**The playtest build `build/playtest-web` (source `cba1540`, PCK `e94c3c81…`) is unchanged.** The user is playing it now. The Round 17 build has its own folder.

## Commits

All on the existing `main`: no branch or worktree, nothing pushed or published, no attribution lines. The user's ledger (`docs/project/Dev_Progress_Ledger.md`, `eb4d164d…`), the independent QA files, the old prompts and the real save are untouched and not in any commit.

| Commit | Content |
|---|---|
| `feaae75` | Structured decision (response v1 DRAFT r4); appointments kept on a real arrival; old promise text rebuilt from its own plan; pending walks resume after a load; playtest launcher; timing sheet updates; tests |
| (this record) | |

Web build (exported through `tools/godot_isolated.sh`; WASM `fc74679e…` and JS `33c94cb3…` unchanged):

| Folder | Source | PCK SHA-256 | HTML SHA-256 |
|---|---|---|---|
| `build/r17-web-feaae75` | `feaae75` | `9fce368ce211ba6f6063240bc9bf7bd07f89ac996a5ef0c840319ddf7151d3b3` | `9591ce8d…` |
| `build/playtest-web` (unchanged, being played) | `cba1540` | `e94c3c81d3f82117794740b8d95f1f4cf74722bc6666b9d227b1293c5d5f0fce` | |

## 1. A refusal is a refusal

**Before** (`logs/qa_probe_before_fix.txt`: the QA's own probe on the unchanged baseline code, identical to its log):
- The real call-80 plan (go to the library → tell Qi) and its promise, with Ling's line replaced by "我不答应，也不会去。" (I won't promise, and I won't go), were **both committed**. She would set out, and the next turn said "promise".
- Round 16 also offered "Keep this as an appointment…?" right after a refusal (Round 16 UI log).

**Change: a structured decision with every reply** (response v1 DRAFT r4; schema, gateway, Godot, mock, prompt zh-v5, fixtures and the contract log updated together):

| `decision.kind` | What may happen | What the player sees from the game |
|---|---|---|
| `accept` | the plan runs; a promise binds to it; an appointment without a plan is offered for confirmation | "(Ling agreed: go to the library; tell Qi: …)" (when a plan runs) |
| `decline` | **nothing**: no plan, no promise, nothing offered | "(Ling did not agree to this.)" |
| `counter` | the other suggestion's plan / promise is **held**; only the player's "Yes, let's do that" commits it (once, replay-safe) | "(Ling suggests something else instead: go to the library; ask Qi in person. Go with that?)": No (default) / Esc / Yes |
| `none` or **missing** | ordinary talk: no plan, no promise (older replies and contradictory combinations are handled conservatively) | nothing added |

- **Validated in the commit layer.** The decision is checked in `ProposalValidator`, the commit layer, not only in the display. Hiding a dialog alone would still have run the plan.
- **Player-visible decision lines are game-generated** from the same data that decides the action and the memory, next to Ling's own line, which keeps her voice.
- **Whatever Ling says, the structured decision governs.** If a reply says "I won't" but its decision is `accept`, the plan runs and the game line says plainly that Ling agreed. A contradiction is visible, never hidden.
- **Not used as a criterion:** keywords, punctuation, a second model call, or "she is able to".
- **Esc** on these offers means no. Lian's own words and trust changes are unaffected; a refusal never blocks the story.

**After, same inputs** (`logs/qa_probe_after_fix.txt`, committed re-test entry `game/tests/probe_r17.gd`):

| Real call-80 plan + promise, line "我不答应，也不会去。" | Committed | Offered | Plan | Next-turn kinds |
|---|---|---|---|---|
| decision as recorded (none) | — (`no_decision` ×2) | 0 | no | `[]` |
| `decline` | — (`declined` ×2) | 0 | no | `[]` |
| `accept` (labelled variant) | plan + promise | 0 | yes | `["promise"]` |

**Through the real game UI** (mock, `test_round17_ui.gd`, typed text → gateway → Validator → state → save/load → the next request the game really sends):

| Case | Ling's line (mock) | Game line / offer | Answer | Plan | Promise | Next turn / story |
|---|---|---|---|---|---|---|
| Refusal + bare promise | "The deepest part of the mine… I can't go there, and I won't promise that." | "(Ling did not agree to this.)"; **no offer** | — | none | none | the archive door still works: story continues |
| Counter-suggestion | "I can't go that far. I could ask Qi at the library instead." | "(Ling suggests something else instead: go to the library; ask Qi in person. Go with that?)" | No | none | none | |
| Same | same | same | Esc | none | none | |
| Same | same | same | Yes | library → ask Qi (not the forest request) | bound to it | she carries it out |
| Accepted appointment | "All right. Tomorrow morning, the bell tower road." | "Keep this as an appointment with Ling: go to the bell tower road?" | Esc | — | none | |
| Same | same | same | Yes | — | 1, "go to the bell tower road" | after reload the next request carries it, in that scope only |

The Round 16 UI loop (ask, tell, delivery, follow-up) still passes, with its refusal step now expecting no offer.

## 2. An appointment is kept by a real arrival

**Before:** a story walk composed by the production `World._move_ops` writes the destination at departure and sets `EN_ROUTE`; the QA probe got `en_route=true` and `promise_kept` together.

**Change:**
- An appointment is kept only by an **arrival transition after it was made**: the commit that changes Ling from "not at the place, or still en route" to "at the place, not walking". That commit's event id is recorded as the evidence (`kept_by`, e.g. `ARRIVE:…`).
- Departure, rewriting the same place, or already standing there do not count.
- Plan moves write the location on arrival; story walks clear `EN_ROUTE` when the body arrives, or with the area change that carried it off-screen. Both follow the existing semantics.
- Found on the way: a loaded save with a pending story walk only resumed it after the chapter's resolution. Story walks are epilogue-only today, so no player could reach this; but such a walker would never have arrived. Now any loaded save resumes it.

**Scope of the text:** the confirmation, the stored memory and the next-turn text say only "go to the bell tower road". Neither "tomorrow morning" nor "together with Lian" can be verified, so the game never states them as agreed or done. When asked later, the model sees exactly that scope. There is no calendar.

**Real World, visible walk** (`test_round17_decision.gd`):
1. The player confirms; the production walk is committed; Ling is en route → **to do** (QA: kept).
2. Saved and loaded mid-walk → to do. Her body sets out again from her origin (x 918 → 3380).
3. She arrives → **kept**, by the `ARRIVE:` commit.
4. Rewriting the same place → evidence unchanged. Reload → kept, once, one appointment.

The Round 16 delivery rules (a tell is kept only by real delivery; failure; later plans) still pass.

## 3. Old saves: the label and the text rest on the same evidence

**Before:** the real call-80 save with its promise summary changed to "我答应去矿坑找人。" (I promised to go find someone in the mine) loaded and went out next turn as `promise_kept` **with that text**.

**Change:** a Round 15 promise (no binding) is judged by the plan of its own request. Its text is now **rebuilt from that same plan**, never taken from the stored summary. If that plan is gone, it is `legacy` (unverified) and keeps its old text, labelled as unverified. Saves are never rewritten.

**After** (`test_round17_decision.gd`):
- the derived save → `promise_kept` with "go to the library; tell Qi: A-Che said he was going to check the old bell tower." (no mine text);
- the stored summary itself is unchanged;
- its plan replaced → `legacy`;
- the untouched real call-80 save → kept, and it says what she told Qi.

Delivery failure, later plans and reloads are covered by the Round 16 tests, which still pass.

## 4. Verification

| Group | Result | Data | Log |
|---|---|---|---|
| Full native suite (`feaae75`, `tools/run_tests.sh`) | **300 run, 279 passed, 0 failed, 21 skipped** (the mock-network groups below, plus opt-in real-model tests that make no call) | offline / rule setup / real samples | `build/test-logs/20261118-213441-full.txt` |
| Network groups (`tools/run_tests.sh --e2e`) | `test_ai_integration` 3/3, visible loop 2/2, R15 wait 2/2, R16 UI loop 1/1, **R17 UI 4/4** (incl. the inherited R16 loop) | mock | `r17-evidence/logs/e2e-1.txt`, `build/test-logs/*e2e-round17_ui.txt` |
| R17 decision / arrival / old-save tests | 7/7 | real call-80 reply and save, QA inputs, real walk | `build/test-logs/20261118-213212-round17_decision.txt` |
| Gateway `node --test` | **34/34** (incl. R17 decision: kinds, shaping, zh-v5, mock decisions) | offline | |
| Contracts | all pass | offline | |
| QA probe before / after | as in §1–3 | rule setup + real samples | `qa_probe_before_fix.txt`, `qa_probe_after_fix.txt` |

**Test updates** in the same revision:
- Tests that build a reply by hand to make Ling carry out a plan now state `decision: accept` (director, R5 regressions, mine rules, R10 context, validator, R15/R16 memory).
- The two tests that replay **recorded or QA inputs without a decision** now assert the conservative result: nothing runs, nothing offered.
- The recorded call-80 reply is additionally replayed with a labelled `accept` (bound to its whole plan).

Browser checks on `build/r17-web-feaae75` (source `feaae75`), mock gateway, Chrome 157.0.8103.79 / Edge 157.0.4341.60:

| Suite | Chrome | Edge |
|---|---|---|
| Dialogue (`web_r16_check.py`: refusal offers nothing; counter No / Esc; ask; tell and follow-up before/after refresh; appointment confirm and refresh; requests captured from the network) | **46/46** | **46/46** |
| Round 12 mock AI loop and gateway down | **24/24** | **24/24** |
| Epilogue (story walks; the load-resume change sits next to it) | **155/155** (+9 info) | not rerun this round: the change only affects saves before the resolution; Round 16 Edge 155/155 |

**Save suite scope.** The Round 16 "51/51" save result was a **subset** of `web_r14_check.py`: menu-ok, menu-fail, title, import-ab, fresh-abandon, refresh-import-b and session-only. Not included were menu-recover, resolution and boss-fault, whose last full run was Round 15 (72/72 per browser). Saving is not changed this round, and the save suite was not rerun.

## 5. Playtest kit

- **`tools/playtest_web.bat`** (now calling `tools/playtest_web.ps1`):
  - If 8070 is in use, it names the process and starts nothing; it stops nothing it didn't start.
  - It starts one server and opens Chrome only after that server really answers `index.html`.
  - On Enter it stops only that server, by its process id.
  - The profile `build\playtest-profile` and its saves are never deleted.
  - Another port: `playtest_web.bat 8071`.
  - Checked: a busy port gives a clear refusal (exit 2) and the existing process keeps running; a normal start serves the build, and stopping leaves 8070 free (`build/r17-evidence/launcher/`, using `-NoBrowser` so no window opened).
- **`docs/qa/Playtest_Chapter1.md`:**
  - the human result is marked **NOT TESTED** until filled in;
  - stuck points where the player stopped are kept as results ("no: I stopped here"), and later rows are marked "not reached";
  - bot times are never a substitute.

## 6. Still open (actual state)

- **Human playthrough** (time, feel, stuck points): being played by the user on `cba1540`; to be filled in.
- **Chinese IME and a real private window:** NOT TESTED.
- **Public deployment, cross-instance cost gate, production accounts:** none.
- **Real-model behaviour under the decision contract: not measured** (budget 80/80).
  - Prompt zh-v5 asks for the decision.
  - How often the model sends a wrong or missing decision is unknown. A missing one is safe: nothing runs.
- **The `cba1540` playtest build does not contain the Round 17 rules.** AI is offline in that build, so the playtest isn't affected.
