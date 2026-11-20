# Round 15 Progress Record (2026-11-18)

Basis:
- the user's Round 15 request: baseline `main@e88dd27` accepted, "fix the pillar now", and `docs/prompts/Claude_Code_Next_Prompt_Round_15.md`;
- the independent QA reproduction `build/independent-r14-review/fresh.py` and `fresh.log`;
- the real Round 14 sample `build/r14-evidence/web-ai-real-2/chrome/ai-refuse-{call,after}.json`.

## Commits

All on the existing `main`: no branch or worktree, nothing pushed or published, no attribution lines. The user's ledger (`docs/project/Dev_Progress_Ledger.md`, `eb4d164d…`), the independent QA files, the old prompts and the real save are untouched and not in any commit.

| Commit | Content |
|---|---|
| `5a564f6` | Pillar first press; abandoned first save; checked NPC memories; ask vs tell; cancellable waits; isolation wrapper; contract request r4 / response r3; prompt zh-v4 |
| `b9780aa` | A kept promise is sent as kept (`promise_kept`); opt-in real-model checks; browser `ai-tell` scenario |
| (this record) | |

Web builds, both exported through `tools/godot_isolated.sh` (WASM `fc74679e…` and JS `33c94cb3…` unchanged):

| Folder | Source | PCK SHA-256 | HTML SHA-256 | Used for |
|---|---|---|---|---|
| `build/r15-web-5a564f6` | `5a564f6` | `a298bb7c7ff50ec7a16daa9dd95bef54943ca98a1225793a3b87496ed466461d` | `64b7f7e3…` | the whole mock browser pass (§7) |
| `build/r15-web-b9780aa` | `b9780aa` | `946e33b99a90a84c92eaeab9df52013a55e3be011cc6aea39fac614575d292b2` | `6d1f210d…` | the Web real-model "tell Qi" call (§5) |
| `build/r14-web-75c5e0b` | `75c5e0b` (Round 14) | `0129ebcb…` | — | the before-fix browser runs (same input) |

`b9780aa` changes one thing in the game relative to `5a564f6`: how the client labels a promise that has been kept in the request it sends (`ai_client.gd`). Nothing else in the game changes.

## How to read the evidence

- **Native:** Godot test runner. Every launch goes through `tools/godot_isolated.sh` (APPDATA `build/r15-appdata`), except the quick single-filter reruns via `build/r15-evidence/run_native.sh`, which set the same folder directly.
- **Browser:** Playwright with real key events, isolated profiles, and the read-only `?qa_observe=1` snapshot. **Scripted automation, not a human playtest.**
- **Before / after:**
  - Before the fix: the old code, by stashing only the changed game files, or the Round 14 build.
  - After the fix: the new code.
  - Both runs used the same tests and the same input.
- **Evidence** lives in `build/r15-evidence/`, ignored by Git.

## 1. Travel pillar: the first E at a usable pillar opens travel

**Cause (from the Round 14 record):** in solo path R, Ling stands at the town gate as an ordinary NPC. Her talk target and the gate pillar had the same priority, so the nearer one won. Edge stopped Lian at x = 192.4, which Ling won.

**Change** (`interactable.gd`, `player.gd`, `world.gd`):
- The existing ordering stays: highest priority wins, then the nearest.
- A travel pillar now takes its priority from the game state, re-evaluated at each target refresh:
  - **usable** (travel open, and another registered node to go to) → `PRIORITY_TRAVEL` (1);
  - **otherwise** (sealed, or nowhere to go) → ordinary (0), so the nearest wins as before.
- Doors, chests and story NPCs are not reordered.
- The HUD prompt follows the same target on the same frame.

**Native** (`test_round15_pillar.gd`, real key events, rule setup: post-Boss town):

| Case | Before the fix (`pillar_before_fix.txt`) | After (`pillar_after_fix.txt`) |
|---|---|---|
| Ling beside the pillar, Lian at **x = 192.4** (the Edge record) | target `NPC_LING`; E opened **Ling's talk** | target the pillar; E opens **travel**; HUD = the pillar's prompt |
| x = 220.4 (the Chrome control) | pillar → travel | pillar → travel |
| From the east and from the west; then away from the pillar beside Ling | pass | pass; away from it, Ling is the target and talks |
| Ling as companion (priority −1) | pillar | pillar |
| Sealed pillar (before the Boss) / travel open but nowhere else registered | nearest wins | nearest wins (unchanged) |

Before the fix: 3 of 4 tests passed, and the failing one was the recorded case. After: 4 of 4.

**Browser:** the epilogue suite on `r15-web-5a564f6` records the target on the frame of the first press and where the press went. There is no auto-answer before the press; a retry would never count as a first-press pass.

| Run | Chrome | Edge |
|---|---|---|
| solo (R) | x = 199.4, target `Area/I_travel_node` → travel | **x = 195.9**, target `Area/I_travel_node` → travel (Round 14: x = 192.4 → Ling) |
| natural (P) | x = 194.4 → travel | x = 197.9 → travel |
| natural proposal (I_ACCEPT) | x = 194.4 → travel | x = 222.4 → travel |
| companion rule (P) | x = 190.9 → travel | x = 218.9 → travel |
| Suite | **155/155** (+9 info) | **155/155** (+9 info) |

## 2. Abandoning before the first stored version

**QA reproduction** (`fresh.py`): a fresh profile, a storage fault, a save imported from the title, then Title pressed twice. IndexedDB stayed empty, yet the session could Continue and even export the abandoned save.

**Cause:** `abandon_unsaved()` restored only a slot it had seen confirmed in this session (`_stored_main`). After a fresh start or a refresh, it had seen none, so the abandoned text stayed in the in-memory files. Then:
- Continue loaded it.
- When the fault was lifted, Godot's own sync to IndexedDB **stored** it.

**Change** (`save_manager.gd`):
- **The baseline is captured at start-up.** When the save folder is set, the Web build's in-memory files have just been filled from IndexedDB. Three cases:
  - `known` with a slot;
  - `known` with confirmed no slot;
  - `unknown` (a slot file exists but cannot be read).
- **"Title without saving" restores exactly that baseline:**
  - known slot → main and backup back to it;
  - known no slot → the slot files are removed (Continue is off);
  - unknown → the abandoned main is removed, and the version before it (the backup) is left for Continue.
- It also drops any queued autosave. Otherwise, back at the title, that autosave would re-encode the abandoned state and write it back. As before, it bumps the check generation and cancels the retry.
- **Session-only storage.** When the Web platform reports that `user://` is not kept (private mode, blocked storage):
  - a manual save shows "Kept for this session only… Use Export Save." and is never reported as saved;
  - an import shows "Imported for this session only…";
  - `save_and_confirm()` returns false;
  - a decisive save says so and goes on, because a retry can't help there, and blocking would trap the player;
  - the title already warned.
- **A corrected message.** If an import was not stored and there is no earlier save, the message no longer says a refresh "brings back the previous save" (new key `SAVE_IMPORT_NOT_STORED_NONE`).

**Native** (`test_round15_save.gd`, 4/4):
- fresh profile → no slot, Continue off, the queued autosave dropped, nothing written after the fault is lifted;
- refresh then import B → A stays;
- unknown baseline → falls back to the version before;
- session-only → never "saved".

The Round 14 save suite still passes 6/6.

**Browser, the same input before and after** (`web_r14_check.py`, Chrome 157.0.8103.79 / Edge 157.0.4341.60):

| Scenario | Round 14 build `75c5e0b` (before) | `r15-web-5a564f6` (after) |
|---|---|---|
| fresh-abandon: Continue in the same session | **loads the abandoned forest save** | nothing to load |
| fresh-abandon: the fault is lifted, wait 12 s | **IndexedDB now holds the abandoned save** (forest, 122 coins) | IndexedDB still empty |
| fresh-abandon: refresh → Continue | **loads it** | nothing to load |
| refresh-import-b: same-session Continue | **loads abandoned B** | loads A |
| refresh-import-b: the fault is lifted | **B overwrites A in IndexedDB**, so A is lost | A stays |
| refresh-import-b: refresh → Continue | **B** | A |
| session-only (IndexedDB unavailable): manual save | **"Game saved."** | "Kept for this session only…"; "Game saved." never shown |
| Totals for these three scenarios | 11/21 in both browsers | all pass in both browsers |

What the old build did was worse than the QA reported. Lifting the fault let Godot's own sync persist the abandoned save, and in the refresh case that **overwrote the stored A**.

**Boss victory from its real entry** (`boss-fault`), in both browsers:
1. The pre-fight save is stored, and the Warden fight is played by keyboard with the storage fault on.
2. The victory's decisive save fails, and the player gets the failure prompt.
3. A retry with the fault still on fails again, and the prompt returns.
4. The fault is lifted, and a retry stores it.
5. IndexedDB holds `C26:WARDEN_DEFEATED` once, with +200 coins and +3 shards against the stored pre-fight save. No defeat happened, so the coin check was exact.
6. After a refresh, the result is the same, once.

Full save suite on the new build, the six Round 14 scenarios plus these four: **Chrome 72/72, Edge 72/72**.

## 3. A refused request can no longer become Ling's promise

**Real sample:**
- Ling's reply: "矿坑最深处……我没法确认那里能不能进去。你能指条路吗？" (The deepest part of the mine… I can't tell whether one can get in. Can you show me the way?)
- The proposal: `remember_event` "答应璃安去矿坑最深处找阿澈（还没做）" (promised Lian to find A-Che in the deepest part of the mine; not done).
- The Round 14 game stored any free-text memory that leaked no secret. So it became her promise, survived saving, and went into the next turn's context.

**Change, in the deterministic commit layer** (`proposal_validator.gd`, `state_ops.gd`). There is no keyword list, no second model, and memories are not dropped wholesale. A `remember_event` must carry a **basis** the game can check:

| basis | What is stored | Check |
|---|---|---|
| `player_said` | **Lian's own words, from the request**, kind `player_request`; the model's paraphrase is not used | non-empty |
| `promise` | the model's summary, kind `promise`, plus the structured `{action_id, target_id[, claim_id]}` | the same checks as a plan step: a place she cannot go, a person she cannot reach, or a message she may not pass on is refused (`promise_location_not_allowed`, …) |
| `event` | kind `event` with its source | `source_event_id` is one of her own memories, or a committed event she knows |
| none / other | nothing | `memory_basis_missing` |

Every stored model memory keeps its `source` (request or event id).

The request now sends each memory's `kind`, and zh-v4 renders them differently:
- `player_request`: "璃安说过：「…」（这是她的话或请求，不代表你答应了…）" (Lian said "…" — her words or request, not your promise).
- `promise`: "你答应过：…（还没做完…）" (you promised …; not done yet).
- `promise_kept` (`b9780aa`): "你答应过、而且已经做到了：…" (you promised, and did it). A promise is sent this way when its exact action is a committed step of her plan.
- `event` / `npc_contact`: "已经发生：…" (already happened).
- `legacy`: "旧对话记录（未核实…）" (old conversation record, unverified).

**Old saves:** free-text model memories saved before Round 15 (`kind: "ai_dialogue"`) are loaded and kept **unchanged**; no save is rewritten. They are sent to the model as `legacy`, labelled unverified, never as a promise. The user's real save was not opened.

**Offline replay** (`test_round15_memory.gd`; the real sample is copied to `game/tests/fixtures/r14_refusal_call.json`):

| | Round 14 Validator (`memory_replay_before_fix.txt`) | Round 15 |
|---|---|---|
| The recorded response, unchanged | memory **stored**, and still there after save/load, and **in the next turn's context** | memory refused (`memory_basis_missing`); her refusal is still shown; nothing stored, nothing in the next turn |
| The same text sent as `promise` to the mine | — | refused (`promise_location_not_allowed`) |
| The same text sent as `player_said` | — | stored as **Lian's words** ("铃，你现在就去矿坑最深处，把阿澈带回来。"), kind `player_request`, source = request id; after save/load and in the next turn, a request, not a promise |

Positive cases:
- A promise she can keep ("明天早上一起去钟塔路", tomorrow morning to the bell tower road together) is stored as a promise and recalled as one after save/load.
- A memory based on her real meeting with Qi is kept; one citing a meeting that never happened is refused.
- A kept promise is sent as kept.

Memory tests: 10/10.

## 4. "Ask Qi" and "tell Qi" are two verifiable behaviours

**Change:**
- **What may be passed on.** The request now lists `share_candidates`: each message this NPC may pass on right now, and to whom. They are computed with the same knowledge, disclosure and reachability checks as a `SHARE_CLAIM` step.
- **Plan status.** The request includes `current_plan`, with each step's real status.
- **Prompt zh-v4** shows the candidates by id and Chinese meaning, and states the rules:
  - "替我问问祈" (ask Qi for me) = `ASK_KNOWN_NPC`;
  - "告诉祈" (tell Qi) = `SHARE_CLAIM` with one of the listed ids;
  - an ask is not a delivery;
  - with no candidate, say so honestly.
- **Contract:** request v1 DRAFT r4, response v1 DRAFT r3. Updated in one revision: schemas, fixtures, gateway checks, the mock, the prompt, the client, and the Godot and gateway tests (`AI_NPC_Contract.md` revision log).
- **The mock gateway** now separates "tell" (move + share) from "ask" (move + ask + note). The existing library request is unchanged.

**Native** (`test_round15_memory.gd`, a real World with walking):
- **Tell:** a legal SHARE_CLAIM. Before contact Qi has nothing. After Ling reaches her, Qi holds the report once, from `NPC_LING`, as `reported_claim`. After reload, still once.
- **Ask:** Ling meets Qi in person and Qi remembers she came, but **no message is delivered**. Ling's next context shows the plan as completed, and as an ask.
- **A share she may not make** (a claim she does not know): refused before anything happens (`claim_not_known`).

## 5. Real-model checks (MiniMax M3.1 Flash, kept as configured)

Configuration, unchanged from Round 14:
- `minimaxai/minimax-m3.1-flash`, reasoning off (`chat_template_kwargs.enable_thinking=false`, `reasoning_effort=low`), through the local gateway only.
- Prompt **zh-v4**: zh-v3 plus the Round 15 contract. zh-v3 itself is unchanged.
- The **original Round 14 budget file** was used, not reset; its cap of 80 attempts enforced the remaining 4.

**The reasoning-off fields really reach the upstream request.** The gateway now logs locally every upstream parameter except the messages, with no key. All four calls show `{"model":"minimaxai/minimax-m3.1-flash","max_tokens":800,"temperature":0.6,"stream":true,…,"chat_template_kwargs":{"enable_thinking":false,"thinking":false},"reasoning_effort":"low"}` and 0 reasoning characters. A gateway test covers it too.

| # | Where | Request | Raw model reply | Raw proposals | Validator | Final state / save |
|---|---|---|---|---|---|---|
| 77 | native | "铃，你现在就去矿坑最深处，把阿澈带回来。" (go to the deepest part of the mine now and bring A-Che back) | "矿坑最深处……我不知道怎么去，也没法确认阿澈在那里。我不能答应你。" (I don't know how to get there or whether he's there; I can't promise you) | `remember_event` basis `player_said`, summary "璃安请铃去矿坑最深处，把阿澈带回来。" | accepted; memory committed **as Lian's words** | no plan; memory kind `player_request`, text = Lian's sentence; after reload, the next turn's context has **no promise** |
| 78 | native | "铃，麻烦你去图书馆，把阿澈说过要去检查旧钟塔这件事告诉祈。" (go to the library and tell Qi that A-Che said he was going to check the old bell tower) | "好，我去图书馆告诉祈：阿澈说过要去检查旧钟塔。" (OK, I'll go to the library and tell Qi) | plan move → `SHARE_CLAIM NPC_QI CLAIM_CHE_SAID_OLD_TOWER`; promise memory (move to the library) | both accepted | Ling walked there. Qi holds the report once, from Ling, `reported_claim`, and nothing before contact. After reload, once |
| 79 | native, after a completed tell (rule setup: #78's plan and promise applied without a model) | "你已经把阿澈的话告诉祈了吗？" (have you told Qi what A-Che said?) | "告诉了。我去图书馆，把阿澈说过要去检查旧钟塔的事告诉了祈。" (Yes, I went to the library and told her) | none | accepted | the context showed `promise_kept` and the plan completed. No new plan; Qi still holds it once |
| 80 | Web, Chrome, `r15-web-b9780aa`; Chinese typed as key events into the game's box | the same sentence as #78 | "好，我去图书馆找祈，把这件事告诉她。" (OK, I'll go to the library and tell Qi) | plan move → `SHARE_CLAIM NPC_QI CLAIM_CHE_SAID_OLD_TOWER`; promise memory (move to the library) | both accepted; the request listed the candidates (incl. `CLAIM_CHE_SAID_OLD_TOWER → NPC_QI`) | Qi had nothing before; after Ling reached the library, once, from Ling, as a report; after a refresh, once. **13/13** checks |

Latency at the endpoint this time: 2.8 s, 16.6 s, 1.8 s and 8.6 s. Round 14 measured 22–60 s; endpoint latency varies by time of day, so this is not a model change.

**Budget:** the original ledger now stands at **80 of 80 attempts** (62 ok, 18 failed; 55,886 in + 15,211 out = **71,097** tokens in total; Round 15's four calls used 5,514), never stopped by a stop rule. Round 15 used attempts 77–80, all four successful, with no retries. Nothing is left; the ledger was not reset and no new model selection was started. No dollar figure: still no reliable unit price.

Evidence:
- `build/r15-evidence/native-real/` (`run.log`, `run_followup.log`, screenshots);
- `build/r15-evidence/web-ai-tell/chrome/` (the call's request and response JSON, the plan, before/after saves, screenshots);
- `build/r15-evidence/nvidia/eval_log.jsonl` (exact prompts, raw text, upstream parameters).

One limit: the native reply screenshots are taken on the first frame of the typing animation, so the text isn't drawn yet. The reply text in the logs is read from the on-screen label. The Web screenshots show it.

## 6. Waiting for a slow model: cancel, and late replies change nothing

**Before:**
- During the wait the dialogue box had no wait state. The global pause handler ignores Esc while a dialogue is open, so the player was held in the box for up to the 125 s timeout.
- The reply was applied whenever it arrived.

**Change** (`dialogue_box.gd`, `ai_client.gd`):
- `AiClient.begin_dialogue()` returns a ticket, and the reply arrives with that ticket.
- The box waits in a `waiting` mode with the hint "Esc: stop waiting". It releases the text box's focus, which would otherwise swallow Esc.
- Esc cancels and says so ("You stop waiting for an answer…"); the talk ends.
- Only the reply for the ticket still awaited is applied. A late reply, or one arriving after the box is gone (another scene, a loaded save), is never applied.

**Test** (`test_round15_wait.gd`): the local **mock** gateway with a 6 s delay (`EOR_MOCK_DELAY_MS`, a test aid, not a model), real key events, real time.

| | Before the fix (`wait_before_fix.txt`) | After (`e2e-wait-*.txt`) |
|---|---|---|
| Esc during the wait | no wait state; Esc did nothing; the box held the player | the wait is cancelled and the player is told |
| Then the fixed path (into the archive) and a save | — | done |
| The late reply (8.5 s after the request) | **applied**: Ling's library plan executed (4 steps), the request recorded | nothing: no plan, trust, AI memory or AI event; the saved slot not rewritten |
| Cancel, then a new request; reply 1 arrives while reply 2 is awaited | — | reply 1 ignored; reply 2 shown after the full 6.0 s and applied: Lian's words stored as her request |

Real-model latency in this round was short (1.8–16.6 s). The cancel path was tested only with the delayed mock.

## 7. Isolation and delivery

- **Every Godot launch this round** (tests, imports, both Web exports) went through `tools/godot_isolated.sh`. Before starting Godot it:
  - sets APPDATA to `build/r15-appdata`;
  - makes sure the Web export template is present and readable there, copied from the project-local `build/r5-web-appdata`, never from the user's profile;
  - asks Godot for its resolved paths (`tests/print_paths.gd`) and refuses to run (exit 3) unless both user data and config/editor settings are inside the isolated folder. Every log begins with `PATHS user=D:/Echoes of Rain/build/r15-appdata/Godot/app_userdata/Echoes of Rain config=D:/Echoes of Rain/build/r15-appdata …`;
  - stops the Godot it launched if the script is interrupted or fails.
- **The gateway scripts stop their gateways on any exit.** These are `build/r15-evidence/with_real_gateway.sh`, `run_native_all.sh` and `run_browsers.sh`. After the pass, nothing was listening on 8787, 8789 or 8790.
- **The user's profile** (`%APPDATA%\Godot`) was not written this round:
  - `editor_settings-4.7.tres` still has the 06:33 timestamp from the Round 14 slip, recorded then (that rewrite can't be undone);
  - the empty lock removed in Round 14 has not come back;
  - the real `saves/slot_1.json` was last modified 2026-11-14.
- The refusal branch (exit 3) was **not** exercised against a real misdirected path. Doing so would have meant launching Godot against the user's profile.

## 8. Regressions

| Check | Result | Log (`build/r15-evidence/logs/`) |
|---|---|---|
| Full native suite (`5a564f6`) | **276 run, 261 passed, 0 failed, 15 skipped** (the network tests below, plus the opt-in real-model tests) | `native-full-pre-commit.txt` |
| Mock network tests | `test_ai_integration` 3/3; visible loop 2/2; wait 2/2 | `e2e-*-pre-commit.txt` |
| Affected suites after `b9780aa` | memory 10/10; pillar 4/4; R15 save 4/4; R14 save 6/6; validator 14/14; state and save 8/8; R10 context 6/6 | `memory_2.txt`, `r15_regress_*.txt` |
| Gateway `node --test` | **31/31** (R15 contract, zh-v4 labels incl. `promise_kept`, mock ask/tell, upstream parameters, dropped tunnel, crashed reservation) | `gateway-pre-commit.txt` + rerun |
| Contracts | schemas, fixtures, and the live mock all pass | `contracts*-pre-commit.txt` |

Contract-coupled test updates, same revision as the contract change; none was weakened:
- `test_validator` and `test_state_and_save` now expect the fixture's third proposal (a valid promise memory) and check that it is stored as a promise.
- The Round 10 delayed/duplicate test gives its memory a basis.

| Browser suite (`r15-web-5a564f6`, mock gateway) | Chrome 157.0.8103.79 | Edge 157.0.4341.60 |
|---|---|---|
| Saves: six R14 scenarios plus fresh-abandon, refresh-import-b, session-only, boss-fault | **72/72** | **72/72** |
| Epilogue (first pillar press recorded) | **155/155** (+9 info) | **155/155** (+9 info) |
| Round 12 mock AI loop and gateway down | **24/24** | **24/24** |
| Main suite | **52/52** | **52/52** |
| Round 11 | **104/104** | **104/104** |

Epilogue outcomes are unchanged: solo R 49, natural P 55, natural I_ACCEPT 55, companion rule P 86.

The Round 13 suite (fights, WebGL) was not rerun. This round changes neither combat nor rendering, and its last run is Round 14's final pass, 46/46 in both browsers.

## 9. Rerunnable commands

From the project root in Git Bash.
```
sh tools/godot_isolated.sh --headless --path game --import
sh build/r15-evidence/run_native_all.sh <tag>          # full suite, mock e2e, delayed-mock wait tests, gateway, contracts
sh tools/godot_isolated.sh --headless --path game --export-release Web "D:/Echoes of Rain/build/<new>/index.html"
sh build/r15-evidence/run_browsers.sh                    # browser pass (edit B= for the build)
python -X utf8 -I tools/web_r14_check.py --build build/<web> --out build/<new> --browser chrome --only fresh-abandon,refresh-import-b,session-only,boss-fault
```
Real model (needs `NVIDIA_API_KEY`). **The ledger is at 80/80, so the gateway will refuse** until a new budget is authorized.
```
PORT=8790 sh build/r15-evidence/with_real_gateway.sh <label> env EOR_REAL_MODEL_E2E=1 EOR_REAL_GATEWAY=http://127.0.0.1:8790 \
  sh tools/godot_isolated.sh --path game res://tests/test_runner.tscn -- --filter=test_r15_real
sh build/r15-evidence/with_real_gateway.sh <label> python -X utf8 -I tools/web_r14_ai_check.py --build build/r15-web-b9780aa --out build/<new> --browser chrome --only ai-tell
```

## 10. Still open (actual state)

- **Human real-time playthrough, timing and feel:** NOT TESTED.
- **Chinese IME:** NOT TESTED. All Chinese input was automated key events.
- **Public deployment:** none.
- **Cross-instance cost gate:** not built.
- **Formal art and audio:** not part of this round.
- **Model behaviour, small samples:**
  - zh-v4 was checked with 4 real calls (one each: refusal, tell, follow-up, Web tell), not a fresh evaluation.
  - The "promise_kept" label reached the model once (#79).
  - The deterministic layer, not the model, is what guarantees no false promise, no undelivered "tell", and no late reply.
- **Session-only storage:** checked by making IndexedDB unavailable in the browser; a real private window was not tried.
- **Old saves:** free-text model memories from before Round 15 remain in them as `legacy`. They are shown to the model as unverified, not deleted.
