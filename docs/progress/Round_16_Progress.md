# Round 16 Progress Record (2026-11-18)

Basis:
- the user's Round 16 request (baseline `main@7100bed` accepted) and `docs/prompts/Claude_Code_Next_Prompt_Round_16.md`;
- the independent QA probe `build/independent-r15-review/probe.gd` and `probe.log`;
- the real call-80 artifacts `build/r15-evidence/web-ai-tell/chrome/ai-tell-{call,done}.json`.

**No NVIDIA call was made.** The original budget file stays at 80/80 and was not reset. Everything below uses existing real responses, the deterministic **mock** gateway, native runs and the final Web build. Each result says which.

## Commits

All on the existing `main`: no branch or worktree, nothing pushed or published, no attribution lines. The user's ledger (`docs/project/Dev_Progress_Ledger.md`, `eb4d164d…`), the independent QA files, the old prompts and the real save are untouched and not in any commit.

| Commit | Content |
|---|---|
| `cba1540` | Memories and promises rest on the game's own records; promise outcome from the bound plan's events; player-confirmed appointments; hardened isolation wrapper; single test entry; browser tool `web_r16_check.py` |
| (this record) | Playtest kit (`tools/playtest_web.bat`, `docs/qa/Playtest_Chapter1.md`) and this record |

Web build, exported through `tools/godot_isolated.sh` from `cba1540` (WASM `fc74679e…` and JS `33c94cb3…` unchanged):

| Folder | PCK SHA-256 | HTML SHA-256 | Used for |
|---|---|---|---|
| `build/r16-web-cba1540` | `e94c3c81d3f82117794740b8d95f1f4cf74722bc6666b9d227b1293c5d5f0fce` | `c099af00…` | every browser check below |
| `build/playtest-web` | same PCK (a copy) | | the human playtest |

## 1. A legal action or a real event no longer vouches for unrelated text

**QA probe, before the fix** (`logs/qa_probe_before_fix.txt`; the QA's own probe run on the unmodified code reproduces its log line for line):
- Ling says "我不答应。" (I won't promise). The proposal still sends `promise` with a legal `MOVE→TOWN_LIBRARY` and the summary "我答应去矿坑找人。" (I promised to go find someone in the mine).
- A second proposal sends `event` citing the real `QA:meeting` ("I met Qi.") with the summary "我把书交给了顾。" (I gave the book to Gu).
- Both were committed. After save and load, the next request carried them as `promise` and `event`.

**Rule now** (`proposal_validator.gd`, deterministic; no keyword list, no second model, no blanket deletion). The model's free text is never stored as fact. What gets stored:

| Basis | Stored | Can the game stand behind it? |
|---|---|---|
| `player_said` | **Lian's own words** from the request (kind `player_request`) | yes: they are her words, labelled as her request |
| `promise` with an `action_plan` accepted in the **same** reply | a promise **bound to that whole plan**: plan id plus its steps, frozen. The model's text is dropped; the next turn sees text generated from the steps | the promise must be one of that plan's steps, otherwise refused (`promise_not_in_plan`). A legal action alone proves nothing |
| `promise` **without** a plan | **nothing yet.** If it is a move to a place she can go (an appointment), the game offers it to the player in its own words: "Keep this as an appointment with Ling: go to the bell tower road?" The default is **No, don't record it**. On **Yes, we agreed** it is stored once (replay-safe id) | the player's explicit confirmation of exactly the stored text. Anything else (asking, telling, a place she can't go) needs a plan (`promise_needs_plan`, `promise_location_not_allowed`) |
| `event` | citing one of her own memories → refused (`already_remembered`); a known world event → stored as **that event's id only** (kind `event_ref`) | an event id proves only itself |

**The player and NPC interaction that makes a promise:**
- She takes on a plan the game executes (the plan is the promise).
- Or the player confirms the appointment text shown, which is exactly what is stored.

Without either, the conversation goes on and nothing is recorded as her commitment.

**Old saves:**
- Round 14 free text (`ai_dialogue`) and Round 15 model texts (an AI `event`, or a promise with no binding whose own plan is gone) **stay in the save unchanged**. They are sent as `legacy`, labelled unverified ("旧对话记录（未核实…）", old conversation record, unverified).
- Lian's words (`player_request`), game-written contacts (`npc_contact`, also when their ids come from an AI plan) and story memories keep their kinds.
- No save is rewritten, and the user's real save was not opened.

**After the fix:**
- The same probe, adapted to the current API and committed as `game/tests/probe_r16_memory.gd` (log `qa_probe_after_fix.txt`):
  - nothing is committed;
  - the move is only offered to the player;
  - the event is refused as `already_remembered`;
  - after reload the next context holds only "I met Qi.".

## 2. A promise is kept by what really happened, not by an arrival

**QA findings:**
- Call 80's promise named only the move. In the real "arrived, not yet told" state, it was already `promise_kept`.
- An older plan's matching step kept a fresh promise.
- Replacing the plan turned a kept promise back into a pending one.

**Rule now** (`ProposalValidator.promise_status`, a pure function of the append-only ledger). A promise bound to a plan is:
- **failed** once that plan has a failure event (`<plan>:fail…`);
- **kept** only when every step of **that** plan was committed with its own evidence:
  - a move: its step event;
  - an ask: her contact memory;
  - a tell: the step event **and** the receiver holding the report from her (sender, receiver, claim);
  - a note: its step event;
- **to do** otherwise.

Because it uses the bound plan's own event ids:
- an older plan can't keep it;
- a later plan can't undo it;
- two commissions to the same person are judged separately.

A confirmed appointment is kept by her own arrival at that place, recorded once by the move itself.

Old Round 15 promises have no binding. They are judged only by the plan of their own request; if that plan is gone, they are unverified (by evidence strength). Messages Qi has already received are kept, and the existing de-duplication still applies.

**Native** (`test_round16_memory.gd`, 10/10; `test_round15_memory.gd` 10/10):

| Case | Data | Result |
|---|---|---|
| QA probe, verbatim | rule setup | nothing stored; the next context has only the real meeting |
| Real call-80 save as recorded (delivered) | **real save** (`fixtures/r15_call80_done.json`) | `promise_kept` (step committed, Qi holds the report from Ling) |
| Real call-80 save, **arrived, not yet told** | **simulated middle state** of the real save | `promise` (QA: `promise_kept`) |
| Real call-80 save, its plan replaced | simulated | `legacy` (unverified) |
| Recorded call-80 **response** replayed | **real response, offline replay** (`fixtures/r15_call80_call.json`) | the promise is bound to the whole recorded plan (move **and** tell), not just the move |
| Bound tell, played through in a real World | rule setup and real walking | to do before leaving and on the way; **to do on arrival** (taken on the frame of the arrival commit); kept after delivery; kept after reload; the save made on arrival loads as to do |
| A second commission to Qi afterwards | same | the first stays kept, the second is its own (to do → kept); Qi holds both messages once each |
| Delivery fails (Qi not at the library) | same | `promise_failed`, nothing delivered; after reload still failed; a later successful commission does not change it |
| An older completed plan with the same step | rule setup | the fresh promise stays to do |
| A promise outside the plan it came with | rule setup | refused (`promise_not_in_plan`) |
| An appointment without a plan | rule setup | offered, not stored; the player confirms → stored once (confirming twice → once); to do → **her arrival keeps it** → later moves and reload: still kept. A promise to go to the mine is not even offered |
| Story and contact memories | rule setup | kinds and texts unchanged; a contact from an AI plan step is not "unverified" |

**Through the real game UI, mock gateway** (`test_round16_ui_loop.gd`). Text is typed into the game's box and goes through the gateway, the Validator, the state, save/load, and then the **request the game actually sends next**:
- **Refusal.** "The deepest part of the mine… I can't go there, and I won't promise that." The claimed promise is only offered; the default keeps nothing but Lian's words.
- **Ask.** No message delivered.
- **Tell (call-80 shape).** The promise covers move and tell. On the arrival frame it is still **to do**; after delivery it is kept, and Qi has the message once.
- **Follow-up.** The request carries `promise_kept` and her real meeting (`npc_contact`), before and after reload.
- **Appointment.** The offer shows exactly the stored text. After reload the next request carries it as to do, in the game's words. The refused mine request never appears as a promise.

## 3. Verification

| Group | Result | Data | Log (`build/r16-evidence/logs/` or `build/test-logs/`) |
|---|---|---|---|
| Full native suite (`cba1540`, via `tools/run_tests.sh`) | **289 run, 272 passed, 0 failed, 17 skipped**: the 8 mock-network tests (run in the next row), plus 9 opt-in real-model tests (`test_round14_real_model_loop` 3; `test_round15_real_model` 6, i.e. its own 3 and the 3 it inherits), which make no call this round | offline / rule setup / real samples | `logs/native-full-final.txt` (`build/test-logs/20261118-191821-full.txt`) |
| Network groups via `tools/run_tests.sh --e2e` (mock on 8787, delayed mock on 8789) | `test_ai_integration` 3/3, visible loop 2/2, R15 wait 2/2, **R16 UI loop 1/1** | mock | `e2e-final.txt` |
| Gateway `node --test` | **31/31** | offline | |
| Contracts (schemas and fixtures) | all pass | offline | |
| QA probe before / after | as in §1 | rule setup + real save | `qa_probe_before_fix.txt`, `qa_probe_after_fix.txt` |

Contract-coupled test updates in the same revision:
- The shared fixture's example promise is now a step of its own plan (it had targeted a place outside the plan, which the new rule refuses).
- Three Round 15 tests that encoded the old rules now assert the new ones:
  - the step-matching "kept" test;
  - the plan-less promise is now confirmed by the player;
  - the event citing her own memory is now refused.

Browser checks on `build/r16-web-cba1540` (source `cba1540`), mock gateway, Chrome 157.0.8103.79 / Edge 157.0.4341.60:

| Suite | Chrome | Edge |
|---|---|---|
| Round 16 (`web_r16_check.py`: refuse, ask, tell, follow-up before/after refresh, appointment confirm and refresh; requests captured from the network) | **37/37** | **37/37** |
| Round 12 mock AI loop and gateway down | **24/24** | **24/24** |
| Saves (menu-ok, menu-fail, title, import-ab, fresh-abandon, refresh-import-b, session-only) | **51/51** | **51/51** |
| Epilogue (first pillar press recorded) | **155/155** (+9 info); first press → travel at x = 195.9 / 187.4 / 190.9 / 190.9 | **155/155** (+9 info); first press → travel at x = **192.4** (the Round 14 failure position) / 224.2 / 197.9 / 218.9 |
| Main suite | **52/52** | **52/52** |

The browser pass was interrupted several times when the session ended; a detached runner died with it too. The parts not yet run were rerun: `run_browsers_resume.sh`, then short chunks with `run_chunk.sh`. Interrupted output is kept in `web/epilogue-interrupted/` and `web/main-interrupted/`. Every number above is from a complete run.

## 4. Isolation and the one test entry

- **`tools/godot_isolated.sh` now checks before it writes or launches anything:**
  - the isolated folder is normalised (symlinks, `..`) and must lie under `<project>/build/`;
  - `project.godot` must not redirect user data;
  - Godot must not be in self-contained mode.

  Only then does it set APPDATA, copy the export template from the project-local `build/r5-web-appdata` if missing, and confirm Godot's resolved paths.
- **Verified refusals:** `../outside`, `build/../../escape` and `build` itself each stopped with exit 3, and no folder was created.
- **`tools/run_tests.sh` is the single test entry** for the full suite, a single filter, or `--e2e` (it starts and stops the mock gateways). `tools/run_tests.bat` calls it through Git's `sh.exe`, checked live (10/10), and still ends with `pause`. `tools/export_web.bat` also goes through the isolated entry. The Round 15 scripts under `build/` are kept as evidence and are not used this round.
- **The user's profile was not written:** `%APPDATA%\Godot\editor_settings-4.7.tres` still has the 06:33 timestamp of the Round 14 slip recorded then, and the real save was last modified 2026-11-14.

## 5. First human playtest: ready to start

- **Launcher:** `tools\playtest_web.bat`.
  - It serves `build\playtest-web` (PCK `e94c3c81…`) on `http://127.0.0.1:8070/`.
  - It opens Chrome with the project-local profile `build\playtest-profile`, leaving your normal profile untouched.
  - A key press stops the server; the script ends with `pause`.
  - Smoke-tested on that exact folder in a throwaway profile: title, New Game, prologue, "AI: offline", no page errors (`playtest-smoke/`).
- **Timing sheet and instructions:** `docs/qa/Playtest_Chapter1.md`.
  - Spoiler-free: checkpoints are only the goal lines and screens the player sees anyway.
  - Separate columns for main-path active time, free exploration, reading, AI wait and stuck time, plus a stuck-point log and a short feel rating.
- **Offline scope:** the whole Chapter 1 main path, fights, saves, endings and the after-chapter exploration. AI free talk is offline (no gateway, no budget), and the game says so.
- **Not covered by this kit:** a Chinese IME, a real private window and real-model waits. Record any of these separately.
- **Automated bot runs don't replace the human ~60-minute measurement.** Nothing was added to pad the length.

## 6. Still open (actual state)

- Human playthrough, timing and feel: **NOT TESTED** (the kit is ready).
- Chinese IME, a real private window: NOT TESTED.
- Public deployment, a cross-instance cost gate, production accounts: none.
- Real-model behaviour under the Round 16 rules: **not measured** (budget 80/80).
  - The guarantees come from the deterministic layer.
  - How often the model now offers appointments for the player to confirm, or proposes promises outside its plan, is unknown.
- **The refusal UX.** When a reply refuses but its proposal still claims an appointment, the player now sees the offer ("Keep this as an appointment…?") right after the refusal. Declining is the default. It is honest, but it can read as odd; whether to suppress such offers needs a design decision.
