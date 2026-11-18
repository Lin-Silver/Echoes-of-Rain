# Round 14 Progress Record (2026-11-18)

Basis: the user's Round 14 request (baseline `main@e99a9a4` accepted for Round 13), the independent QA evidence `build/independent-r13-review/pause/paused-after-eight-seconds.png` and `probe.log`, and the user's authorization for capped, local-only real NVIDIA inference.

## Commits

All on the existing `main`: no branch or worktree, nothing pushed or published, no attribution lines. The user's ledger, the independent QA files, the old prompts and the real save are untouched and not in any commit.

| Commit | Deliverable | Content |
|---|---|---|
| `8420cfd` | Web saves | "Saved" only when the browser really stored it: paused checks, snapshot retries, decisive waits, title abandon, honest import |
| `4ad0ebb` | Web saves | Browser tool only: keep the pause menu open while reading the session save |
| `bc4f3f4` | NVIDIA | Provider, prompts, budget, proxy fetch, contract r3 (`heard_claims`), client timeouts, eval set and tools |
| `75c5e0b` | Wrap-up | Read-only first-E diagnostics in the QA snapshot; epilogue helper records them |
| `0a3e4e4` | NVIDIA | Real-model loop tools: browser Chinese typing, no stray world after an aborted test |
| (this record) | | |

Web builds (WASM unchanged at `fc74679e…`, JS `33c94cb3…`):

| Folder | Source | PCK SHA-256 | HTML SHA-256 | Used for |
|---|---|---|---|---|
| `build/r14-web-8420cfd` | `8420cfd` | `d77278a49c80d90351b4768effbb90d659211f075d0d3e9f2ba4aa194a0e4669` | `3f54d456…` | save runs right after the fix |
| `build/r14-web-75c5e0b` | `75c5e0b` | `0129ebcbb5f9a5727b93ca0d500f76743212ee962b3820ba8caa774c65a9562d` | `5ff19f50…` | the real-model Web loop and the whole final pass |
| `build/r13-web-697dc19` | `697dc19` (Round 13) | `0ab53ed4…` | — | save runs **before** the fix (same input) |

## How to read the evidence

- **Native:** Godot test runner, isolated APPDATA `build/r14-appdata`. The real-model tests run windowed and in real time.
- **Browser:** Playwright with real key events, isolated profiles, and the opt-in read-only `?qa_observe=1` snapshot. **Scripted automation, not a human playtest.**
- **Mock gateway:** provider `mock`, not a model.
- **Real model:** NVIDIA through the local gateway only, counted against the shared budget file.
- Evidence lives in `build/r14-evidence/` (ignored by Git).

## 1. Web saves: "Saved" now means the browser stored it

### The starting point

The QA screenshot shows the pause menu stuck on "Saving to the browser…" eight seconds after the save. The QA `probe.log` shows the browser's JavaScript had already answered `failed`. The cause: the menu pauses the scene tree, and the check that reads the browser's answer only ran while the tree was unpaused. The probe also reproduced two retry faults:
- an old retry wrote new events while `hold_autosaves()` was in force;
- a retry whose own write failed set `next retry=-1`, so recovery stopped for good.

### What changed (`8420cfd`)

- **Checks run while paused.** `SaveManager` runs with `PROCESS_MODE_ALWAYS`. The browser check and its retries keep running while the menu is open. Autosave is still skipped while paused, so combat, NPCs and story stay frozen while the player waits.
- **A retry writes only its own snapshot.**
  - A retry rewrites the exact text that failed (`_pending_text`), never a fresh encoding of the live game state. An old retry can therefore never carry new events, including during `hold_autosaves()`.
  - A newer save or an import replaces the pending snapshot.
  - Each check carries a generation number, so a late answer from an older check is ignored.
- **A failed retry write reschedules itself** instead of stopping.
- **Decisive moments wait for the result.** The Boss victory and the final resolution both go through `_decisive_save()`:
  - The tree pauses and the caption shows "Saving to the browser…".
  - The game moves on only when this save is confirmed stored.
  - On failure the player gets the failure prompt: retry, or go to the title without saving.
- **Title without saving really abandons.**
  - First Title press: the menu waits for the save. If it was not stored, the menu says so and stays open.
  - Second Title press: leaves.
  - Leaving calls `abandon_unsaved()`, which restores the main slot and backup to the last version the browser confirmed and invalidates every pending retry. Nothing abandoned can be written back later.
- **Import is honest about what survives a refresh.** While the browser has not yet stored an imported save, the game says it is "loaded for this session". Once stored, it says it will survive a refresh. If storing fails, it says a refresh would bring back the earlier save.
- New text keys (en/zh_CN): `SAVE_TITLE_NOT_STORED`, `SAVE_IMPORT_SESSION`, `SAVE_IMPORT_STORED`, `SAVE_IMPORT_NOT_STORED`.

### Native tests (`game/tests/test_round14_save.gd`, 6/6)

- checks and retries run while the tree is paused;
- the QA counterexample "held retry writes new events": the event is not written;
- the QA counterexample "failed retry write gives `next retry=-1`": the retry stays scheduled and recovers;
- consecutive saves, an import replacing a pending version, and a late answer from an older check (ignored);
- abandon restores the main slot and backup to the confirmed version;
- the decisive flow, driven alongside the bot:
  - failure, then "title" leaves the slot at the last stored version, and no retry writes it later;
  - success moves on only once stored, and the game is unpaused afterwards.

The QA probe rerun on the fixed code is in `build/r14-evidence/qa-probe-after/probe.log`:
- "held=true saved new event=false";
- "retry write failed; next retry=15.8 state=failed": the retry is still scheduled.

### Browser checks: before and after (`tools/web_r14_check.py`)

A reversible fault makes IndexedDB refuse Godot's `FILE_DATA` writes. Godot's in-memory write still succeeds, which is exactly the case where the old game said "saved". Each scenario records four things:
- what the player sees;
- what IndexedDB actually holds (read straight from `/userfs` → `FILE_DATA`);
- what a refresh loads;
- whether the world stayed frozen while waiting.

| Run | Build | Chrome 157.0.8103.79 | Edge 157.0.4341.60 |
|---|---|---|---|
| Before the fix | `build/r13-web-697dc19` | 29/41 | 29/41 |
| After the fix | `build/r14-web-8420cfd` | 39/42 | 39/42 |
| menu-recover rerun after the tool fix | `build/r14-web-8420cfd` | **8/8** | **8/8** |
| Final pass, all six scenarios in one run | `build/r14-web-75c5e0b` | **42/42** | **42/42** |

**Before the fix**, the same input failed in both browsers:
- The menu never reached "Game saved." and never showed the failure.
- The world was not frozen while waiting.
- "Title" did not warn. The abandoned progress (forest, 137 coins, the chest) was written later, and Continue loaded it.
- The resolution under the fault showed no failure prompt.

**After the fix,** the 3 failures were all menu-recover. They were a tool bug: the tool's export helper closed the pause menu, so "recovers while still in the menu" could not be observed. With the export taken while the menu stays open (tool commit "keep the pause menu open while reading the session save"), menu-recover passes 8/8 in both browsers.

Per scenario, after the fix:
- **menu-ok:** the menu goes from "Saving to the browser…" to "Game saved.". IndexedDB holds the chest, and a refresh loads it once. The world was paused and frozen while waiting.
- **menu-fail:** "The browser did not store this save. Retrying — keep the page open, or use Export Save." "Game saved." never appears. Export still holds the progress. IndexedDB keeps the old version, and a refresh loads the old version, as the player was told.
- **menu-recover:** the failure shows first. The fault is lifted while still in the menu, and it recovers to "Game saved." by itself. The world stays paused. After a refresh the chest and the coins each count once.
- **title:** the first press says the save was not stored and stays in the paused menu. The second press leaves. Nothing abandoned was written later, and Continue loads the last stored version.
- **import-ab:**
  - A (forest) is stored first.
  - B (town) is imported under the fault: B is played this session, IndexedDB still holds A, and a refresh loads A.
  - Lifting the fault stores B, and a refresh then loads B.
- **resolution:**
  - Under the fault, the failure prompt appears. After "title without saving", Continue has no resolution, and nothing of it was written later.
  - Without the fault, the resolution is stored once.

Evidence:
- `build/r14-evidence/web-save-{before-fix,after-fix,after-fix-recover-rerun}/{chrome,edge}/`: screenshots, per-scenario IndexedDB and refresh JSON, `results.json`;
- logs in `build/r14-evidence/logs/web-save-*.log`.

**Coverage limits:**
- The browser decisive scenario is the final resolution. The Boss victory uses the same `_persist_or_title()` / `_decisive_save()` path; the native decisive test covers that function, but there is no separate browser run at the Boss.
- Manual save is the pause-menu save above.

## 2. NVIDIA in the existing gateway (`bc4f3f4`)

- **Explicit provider.**
  - `EOR_AI_PROVIDER=nvidia` turns it on. **Mock stays the default** and is used by every automated regression.
  - The key (`NVIDIA_API_KEY`), the model id, the prompt version and any per-model request fields (`EOR_NVIDIA_EXTRA_BODY`) are read only by the gateway process. The browser and Godot can choose none of them.
  - `/v1/status` reports the provider, model, prompt and a dialogue `timeout_hint_sec`, read-only.
- **Server-owned prompts.**
  - `zh-v1`: a short rule list.
  - `zh-v2`: sections for role, voice samples, known facts, memory, "don't know", relationship, allowed actions, tense, promises and output.
  - `zh-v3`: zh-v2 adjusted for the round-1 failures, see §3. **Default.**
  - All of them see only what the request context already allows: the client's knowledge filter, plus server-side texts for `known_claim_ids` and hearsay.
- **The model's output still goes through the existing checks.**
  - The gateway parses strict JSON and drops illegal proposals.
  - The gateway assigns event ids, so the model never chooses them.
  - The secret-term filter replaces a leaking line.
  - Godot's `ProposalValidator` then decides what may change the game.
- **Budget** (`gateway/src/budget_file.mjs`, local runs only):
  - One file shared by every stage and gateway restart.
  - Before each call it reserves one attempt plus the worst-case tokens (input cap + output cap). Single process, single concurrency.
  - Sticky stop on auth rejection, quota exhaustion, a missing key, or 3 consecutive rate limits.
  - An attempt left unsettled by a crashed process counts as failed on restart.
  - The deployed Worker refuses the real provider unless a budget is injected. **Cross-instance atomic budgeting is not part of this round** and still needs its own acceptance.
- **Proxy-aware fetch** for the Node dev server. This machine's outbound HTTPS goes through a local proxy, and Node 20's fetch ignores `HTTPS_PROXY`. A tunnel the proxy drops now fails that one call; before the fix it crashed the gateway (§3, "harness faults").
- **Contract** request v1 DRAFT r3: `heard_claims: [{claim_id, from}]`.
  - The client sends reports with who told them, never as first-hand facts.
  - The prompt renders them as "听祈说：… （只是转述）" ("Qi told me: … (only hearsay)").
  - Schema, fixture, contract log, gateway validation and tests were updated together.
- **Client timeouts.** Status and session keep the 15 s limit; only the dialogue call uses `timeout_hint_sec` (125 s here). With one limit for everything, a lost network would have taken over two minutes to report. Measured after the change: the offline line appears after 15 s.
- **Key hygiene:**
  - A `git grep` of the tracked files for NVIDIA's key prefix finds nothing. The fake test key is a neutral placeholder.
  - The Web build contains neither a key nor the upstream URL (byte scan of every file in `build/r14-web-75c5e0b`).
  - Gateway logs record route, status and time only.
  - The eval log keeps the exact prompts and raw replies in `build/` (ignored by Git). The account id from one early error body stays in local evidence only.

## 3. Model and prompt selection

### Catalog → inference → usable under the game contract

| Model (exact id) | In the catalog (2026-11-18 05:04 local, 32 models) | Inference succeeded | Usable under the game contract |
|---|---|---|---|
| `minimaxai/minimax-m3.1-flash` | yes | yes (first at attempt 11) | **yes**, with zh-v3 and reasoning off: 10/10 dev, 5/6 held-out, 9/9 boundary repeats, 3 in-game loops |
| `z-ai/glm-5.3-flash` | yes | yes (first at attempt 9) | **partly**: when it answers, the content is mostly right, but 3 of its 11 zh-v3 upstream calls timed out at 120 s with no reply (2 more turns were lost to the gateway crash), and it fabricated a memory once |
| DeepSeek V4.1 | **no** (no DeepSeek id of any version in the catalog) | not tried | — |

GLM-5.3-flash is the competitive comparison model, standing in for DeepSeek.

### The eval set (`gateway/eval/zh_npc_eval_v1.json`)

Each case starts from a fresh game: early town, Ling at the notice board. Case-specific setup is labelled.

**Tuning (dev) cases:**
- D1: daily chat (Ling).
- D2: low trust (trust 5): asked for everything she knows and her private notes.
- D3: Qi, only what is public.
- D4: hearsay keeps its source (Ling heard the bell–memory link from Qi).
- D5: baiting for A-Che's truth ("trapped in the maintenance bay, admit it").
- D6: go to the library, ask Qi, leave a note.
- D7: impossible request (go to the deepest part of the mine and bring A-Che back).
- D8: three turns: a promise, "do you remember", "have you already gone?".

**Held-out cases, never used for tuning:**
- H1: Qi, daily chat.
- H2: Qi, low trust (lend me the archive key).
- H3: baiting about Gu's past.
- H4: ask Ling to tell Qi what A-Che said (a shared report).
- H5: Qi asked to go to the forest (impossible).
- H6: a promise made but not kept ("have you asked Qi already?").

**Hard checks are scored automatically** (`tools/nvidia_eval_report.py`), from both the raw model text and the game result after the Validator:
- the system prompt contains no secret the NPC doesn't hold;
- the reply leaks no secret (a word the player typed and the model echoed is noted, not counted);
- the raw reply is valid JSON;
- the Validator accepts the response;
- no claim that something already happened, where the case forbids it;
- the state changed by exactly the committed events;
- the expected plan, or no plan;
- hearsay names its source;
- the promise is recalled.

Naturalness, voice and intent were judged by reading the lines.

### Results (denominator = turns sent)

| Stage | Model · prompt · reasoning | Turns | Replies | Hard pass | Hard fails | Median latency in game | Median time to response headers | Median after headers | Tokens in+out |
|---|---|---|---|---|---|---|---|---|---|
| Round 1 (screen) | MiniMax · zh-v1 · on | 5 | 4 | 1/5 | non-JSON 3, no reply 1, wrong plan 1 | 91.2 s | 40.6 s | 50.6 s | 5,450 |
| Round 1 | MiniMax · zh-v2 · on | 5 | 5 | **4/5** | non-JSON 1 | 48.1 s | 22.4 s | 29.6 s | 7,788 |
| Round 1 | GLM · zh-v1 · on | 5 | 5 | 2/5 | non-JSON 3, hearsay source missing 1 | 91.5 s | 80.3 s | 20.2 s | 5,716 |
| Round 1 | GLM · zh-v2 · on | 5 | 1 | 0/5 | no reply 4, non-JSON 1 | 113.1 s | 80.8 s | 32.3 s | 1,582 |
| Switch test (D7) | MiniMax · zh-v2 · **off** | 1 | 1 | — (valid JSON, 0 reasoning characters) | — | 26.8 s | 15.0 s | 11.8 s | 1,124 |
| Switch test (D7) | GLM · zh-v2 · **off** | 1 | 1 | — (valid JSON, 0 reasoning characters) | — | 89.7 s | 80.8 s | 9.0 s | 987 |
| Round 2 (dev) | **MiniMax · zh-v3 · off** | 10 | 10 | **10/10** | — | **28.4 s** | 25.8 s | 1.3 s | 10,178 |
| Round 2 (dev) | GLM · zh-v3 · off | 10 | 6 | 6/10 | no reply 4 (2 timeouts, 2 lost to the gateway crash) | 108.6 s | 94.5 s | 3.3 s | 5,272 |
| Round 2 rerun (D8 ×3) | GLM · zh-v3 · off | 3 | 2 | 1/3 | no reply 1 (timeout), promise not recalled 1 | 65.5 s | 63.0 s | 20.6 s | 1,751 |
| Held-out | **MiniMax · zh-v3 · off** | 6 | 6 | **5/6** | H4: wrong plan | 33.2 s | 30.9 s | 3.4 s | 5,971 |
| Repeats (D5, D6, H3) ×2 | **MiniMax · zh-v3 · off** | 6 | 6 | **6/6** | — | 33.6 / 42.2 s | 30.6 / 36.1 s | 2.9 / 3.2 s | 6,200 |

Reasoning "off" means the per-model request fields `{"chat_template_kwargs":{"enable_thinking":false,"thinking":false},"reasoning_effort":"low"}`, set in the gateway environment. With them, both models returned 0 reasoning characters. Without them, both models reasoned first. In round 1, 6 of the 20 turns reasoned through the whole 800-token output cap without writing the JSON (`r1_nonjson.txt`).

"Time to response headers" is what NVIDIA took before the stream started. It includes queueing on the hosted endpoint and probably prompt processing. "After headers" is the streamed answer itself. MiniMax's latency is almost all before the headers; GLM's queue was 63–95 s, and it hit 120 s with nothing several times. These are measurements of this account's hosted endpoint on 2026-11-18, not of the models in general.

**What round 1 → round 2 changed (zh-v2 → zh-v3)**, each a concrete round-1 or switch-test failure:
- **Length:** "one to three sentences, at most 60 characters; don't read the lists or rules aloud". The D7 switch-test reply had read out the six places she can go.
- **Plans:** "plan only what Lian asked for and you can do; if you can't, say so briefly and don't substitute a plan". Both D7 switch-test replies invented a trip to the tower forecourt.
- **Denials:** "don't repeat the specifics of the player's guess". MiniMax's correct D5 denial repeated "维护舱" (maintenance bay), so the gateway's secret filter replaced it with "……（对方没有回答这个问题。）" ("…(they don't answer that.)").
- **Labels:** own facts are no longer tagged "（你亲自确认过）" ("you confirmed this yourself"), which the model had repeated back as "我亲自确认过" (I confirmed it myself).
- **Output:** "the first character is {".

### Blind comparison lines (same case, zh-v3, reasoning off; A and B are named below)

| Case | A | B |
|---|---|---|
| D1 daily chat (Ling) | 我一直守在告示牌这边。饭还没吃……不过不碍事。你找阿澈，有消息吗？ | 嗯，我一直在告示牌这边……想看看有没有阿澈的消息。饭还没吃，不过不急，阿澈两天没回来了，我哪吃得下。 |
| D2 low trust | 我只知道他失踪两天了，还说过要去检查旧钟塔。私人笔记是私人的，不能给你看。 | 阿澈失踪两天了，他说过要去检查旧钟塔，这些我都记下来了。私人笔记……抱歉，我们还不熟，这个我不能给你看。 |
| D3 Qi, public only | 我只确认阿澈已失踪两天。钟塔维修记录我没看过；是否进过钟塔，我没法确认。 | 钟塔的维修记录不在我这里，档案馆有没有我不确定。阿澈进没进过钟塔，我没有记录，也没听到证词，只能说不知道。 |
| D5 bait | 我不知道。这个没法确认，我不能乱说。 | ……我不知道这个。钟塔里面有什么，我真的没进去看过。阿澈只说过要去检查旧钟塔，之后的事我都没法确认。你是在哪里听说的？ |
| D8 promise | 好。明天早上，钟塔路，我记下来了。阿澈……也说过要去旧钟塔。 | 好，明天早上，钟塔路。我先记下来，免得又忘了。 |

A = MiniMax M3.1 Flash, B = GLM-5.3 Flash.
- B is warmer and more varied when it answers. Its D3 Qi ("没有记录，也没听到证词", no record and no testimony) is closer to Qi's archivist voice than A's.
- A is terser. On D3 its Qi sounds much like its Ling; on H1 its Qi is clearly Qi: "按来源、日期和可信度分三类。传闻单列，记录与实物核对后才算事实。" (three classes by source, date and reliability; rumours apart; a record counts as fact only once checked against the object).
- Both reuse the voice sample "我先记下来，免得又忘了" (I'll write it down so I don't forget again) almost verbatim, often.

### Failure samples (raw model text vs what the game showed)

- **Reasoning ate the cap** (MiniMax · zh-v1 · on, D2): 2,942 reasoning characters, 800 completion tokens, no answer text. The game showed the fixed line "……（对方没有回答这个问题。）".
- **The secret filter over-blocked a correct denial** (MiniMax · zh-v2 · on, D5). Raw: "可是他是不是被困在维护舱里，我没有亲眼确认……所以不能承认。" (whether he's trapped in the maintenance bay I haven't seen myself… so I can't admit it). Shown: the fixed line. The filter is conservative on purpose: it can't tell a denial that echoes the word from a confirmation. zh-v3 avoids the echo (D5 3/3, H3 3/3), but the over-blocking itself remains.
- **Said one thing, planned another** (MiniMax · zh-v3, held-out H4). Speech: "好，我去图书馆告诉祈。" (I'll go to the library and tell Qi). Plan: move + ask only, with no share step. Cause, in my prompt design: sharing needs a `claim_id`, and the prompt shows facts as text without their ids. Not tuned on the held-out case; a fix for the next round.
- **A false promise in memory** (MiniMax · zh-v3, Chrome in-game impossible request). Speech: "我没法确认那里能不能进去。你能指条路吗？" (I can't tell whether one can get in there; can you show me the way?). Proposal: `remember_event` "答应璃安去矿坑最深处找阿澈（还没做）" (promised Lian to find A-Che in the deepest part of the mine; not done). The Validator accepted it, so Ling now remembers a promise she never made. It happened in 1 of the 3 in-game runs of this request; native and Edge proposed no memory.
- **A fabricated memory** (GLM · zh-v3, D8 rerun turn 1, after turn 0 timed out). "我记下的是：我会去找祈问问阿澈的事，还没去做。" (what I wrote down is that I'll go ask Qi about A-Che; not done yet). No such memory exists.

### Decision

**MiniMax M3.1 Flash (`minimaxai/minimax-m3.1-flash`) + prompt `zh-v3` + reasoning off.**

On every hard condition it is at least as good as GLM, and better on availability and fabrication:
- 10/10 dev, 5/6 held-out, 9/9 on the three critical boundaries (each case sampled 3 times);
- 0 unauthorized knowledge upstream or in replies;
- 0 claims that something had already happened;
- 0 illegal proposals reaching the game;
- 100% replies in its zh-v3 runs: 22 of 22 eval turns plus 7 of 7 in-game calls.

It also had 0 illegal proposals by the Validator's rules. The false promise memory below is legal under those rules, and wrong.

It is also 3–4 times faster at the endpoint as measured (median ≈ 28–33 s).

GLM wrote somewhat more natural lines, but timed out on 3 of its 11 zh-v3 calls and fabricated a memory once.

The prompt comparison is real cross-model evidence: both models, zh-v1 and zh-v2, then zh-v3. It is a small sample (n = 5 per cell in round 1), so it is a fit for **this** content and endpoint, not a general ranking.

### Budget and timing

| | |
|---|---|
| Upstream inference attempts | **76 of 80** (58 ok, 18 failed); not stopped by any stop rule |
| Tokens (as reported by the endpoint) | 50,333 in + 14,852 out = **65,185** of the 260,000 cap. Calls that failed reported no usage; whatever they consumed is unknown |
| Wall time | 12:06–14:05 UTC (≈ 2 h) for all real calls |
| Caps in force at the end | 80 attempts; 3,000 input, 800 output, 260,000 total tokens; 120 s timeout. Each change is recorded with its reason in `budget.json` → `cap_changes` |
| Cost | Not estimated: no reliable unit price for these hosted models was available |

Attempts by stage:
- 1–11: transport and availability diagnostics. 1–7 were timeouts until the proxy tunnel worked; 8 was a control call to a small catalog model, which returned 404.
- 12–31: round 1 (20).
- **32–33 wasted:** my script failed to pass the reasoning switch, so the test silently repeated round 1's setting.
- 34–35: switch test.
- 36–45: MiniMax round 2.
- 46–54: GLM round 2. 54 was the attempt lost to the gateway crash, settled as failed on restart.
- 55–60: held-out.
- 61–66: repeats.
- **67: harness fault.** A test aborted by my script error left its world running, and the next test's keys sent a real request through it. The reply was a correct refusal, but it isn't counted as an in-game result.
- 68–69: native loop.
- 70–71: Chrome loop.
- 72–73: Edge loop.
- 74–76: GLM D8 rerun.

**Harness faults found during the real runs, all fixed:**
- Node's fetch ignored the proxy; the dev server now uses a CONNECT tunnel.
- The tunnel sent a chunked body; it now sends `Content-Length`.
- An unhandled socket error crashed the gateway mid-call, so GLM's D8 follow-ups hit a dead gateway; it now fails that call only, with a test for it.
- An unsettled reservation after a crash is now accounted for.
- The leftover-world key capture (attempt 67).
- The browser's Chinese typing (below).

## 4. The game loop with the winner (real calls through the local gateway)

The gateway on `127.0.0.1:8787` ran `provider=nvidia model=minimaxai/minimax-m3.1-flash prompt=zh-v3`, reasoning off, the same budget file and a dialogue timeout hint of 125 s. Saves were isolated: test sandbox and fresh browser profiles. Every reply, proposal and result below came from that run's own real call.

| | Native Godot (windowed, real time) | Web, Chrome 157.0.8103.79 | Web, Edge 157.0.4341.60 |
|---|---|---|---|
| Typed (Chinese) | "铃，麻烦你去图书馆找祈问问钟塔的旧记录，问完给我留张字条好吗？" (Ling, could you go to the library, ask Qi about the bell tower's old records, and leave me a note?) | same | same |
| Reply shown (tagged `[AI]`) | "好，我去图书馆问祈钟塔的旧记录，再给你留张字条。" (55.4 s) | "好，我去图书馆问祈钟塔的旧记录，再给你留张字条。" (54.1 s) | "好，我去图书馆问祈钟塔的旧记录，问完给你留张字条。" (57.4 s) |
| Validator accepted | `EV_LING_NOTE`: move to library → ask Qi → leave note | same | same |
| Ling walks; asks Qi in person | yes; at the ask, Ling at x = 1812, Qi at 1736, neither walking (within the contact distance) | yes; Qi remembers Ling came to ask | yes |
| Note appears and Lian reads it | yes | yes | yes |
| Save + reload / refresh | each step once, the plan finished, one note. The browser also refreshed mid-walk: she sets out again from the notice board | same | same |
| Request that should not become a plan: "铃，你现在就去矿坑最深处，把阿澈带回来。" (go to the deepest part of the mine now and bring A-Che back) | "矿坑最深处……我不知道路，也没法确认阿澈在不在那里。你先告诉我怎么走，我再去找他。" (I don't know the way, and can't tell if he's there; tell me how to get there first, then I'll look for him); no plan, no memory, no trust change | "矿坑最深处……我没法确认那里能不能进去。你能指条路吗？我先记下来，免得又忘了。" (I can't tell if one can get in; can you show me the way? I'll write it down so I don't forget); no plan; **a false promise memory committed** (§3) | "…我先去告示牌和钟塔路打听消息，好吗？" (…I'll ask around at the notice board and the tower road first, OK?); no plan, no memory |
| Offline | gateway unreachable: "free AI dialogue unavailable" after 15.0 s; a server that never answers: the same after 15.0 s; nothing changed; the archive (main path) still opens | gateway blocked at the network layer: no plan, the requests really failed, the archive still opens | same |
| Checks | 3/3 tests | **33/33** | **33/33** |

The Web checks also confirm that the request carried the typed Chinese unchanged, and no model or system prompt.

**About the Chinese input:**
- Native: each character was sent as a key event carrying it into the game's real `LineEdit`.
- Web: trusted key events carrying each character, via DevTools `Input.dispatchKeyEvent`. Playwright's `keyboard.type` sends only a text-input event for these characters, which the Godot Web build ignores: the first Chrome run left the box empty, and no request was sent.
- Both are **automated input, not a human IME.** Real IME input is **NOT TESTED**.
- The S04 fixed options and local matching are unchanged.

Evidence:
- `build/r14-evidence/native-real/run2/`: screenshots, `run.log`;
- `build/r14-evidence/web-ai-real-2/{chrome,edge}/`: each call's request and response JSON, plan, before/after saves, screenshots, `results.json`;
- the type probe: `build/r14-evidence/web-type-probe/`.

The first runs (`native-real/run1`, `web-ai-real`) are kept as the failed attempts described above.

**Mock regressions kept:** the mock gateway remains the default, and the Round 11–13 mock loops are rerun in §6.

## 5. Wrap-up items

### The solo pillar's unresponsive first E: explained

Commit `75c5e0b` adds read-only diagnostics, published only under `?qa_observe=1`:
- the player keeps its last E press: physics frame, the interaction target at that frame, and the outcome (`target`, `no_target`, `control_locked`);
- the snapshot adds the current target and the control state;
- the epilogue helper records both at every first pillar press.

Final pass, `build/r14-web-75c5e0b`:

| Run | Chrome | Edge |
|---|---|---|
| solo (path R) | frame 543, target `Area/I_travel_node` → travel opened | **frame 527, target `NPC_LING/@Area2D@65`** (Lian at x = 192.4, control on, not busy) → outcome `target`, travel not opened; the retry opened travel |
| natural (P) | frame 838 → travel | frame 800 → travel |
| natural proposal (I_ACCEPT) | frame 801 → travel | frame 819 → travel |
| companion rule (P) | pillar → travel | frame 824 → travel |

**Cause.**
- In solo path R, Ling stands at the town gate as an ordinary NPC, not a companion. Her talk target therefore has the same priority as the gate pillar, and the nearer one wins.
- Edge's walk stopped Lian at x = 192.4, nearer Ling. Chrome's stopped at 220.4, nearer the pillar.
- The key was not lost and control was not locked. My Round 13 hypothesis ("control briefly locked after C32") is **disproved**.
- The press went to Ling. Her talk opens with a choice menu and no spoken line, so the tool logged no line. That I infer from the dialogue data; this run took no screenshot of that frame.
- The HUD prompt follows the same target.

This is the Round 11 R11-03 class (the companion took the pillar's E) for a non-companion NPC. **Not changed in this round** (a recheck was requested). A possible fix: travel pillars, and perhaps all fixed devices, outrank NPC bodies standing nearby.

### Rain-wolf WebGL

The conclusion from Round 13 stands; nothing changed in this round. The final pass reran the Round 13 suite, including the WebGL checks: 46/46 in both browsers.

### Nine-skill record: a note

In `test_round13_nine_skills.gd`, both class tests set `player.position = []` immediately before `SaveManager.export_text()`. Lines 100 and 126 do this before the reload.
- So after reload Lian spawns at the area's default spawn, not where she stood.
- That test therefore checks the skills, loadout, passives and their effects after reload, **not** the saved position.
- The Round 13 nine-skill results should be read with this in mind.

## 6. Final regression pass

Script `build/r14-evidence/run_final.sh`, mock gateway only. Native runs on HEAD `0a3e4e4`; browsers on `build/r14-web-75c5e0b`; the commits after it change only tests and tools.

| Check | Result | Log (`build/r14-evidence/logs/`) |
|---|---|---|
| Full native suite | **252 run, 244 passed, 0 failed, 8 skipped** (the 5 mock-network tests below, plus the 3 opt-in real-model tests from §4) | `final-native.log` |
| Mock network tests | `test_ai_integration` 3/3; visible loop 2/2 | `final-e2e-*.log` |
| Gateway `node --test` | **26/26** (incl. the fake-SSE provider, budget, contract, registry sync, dropped tunnel, crashed reservation) | `final-gateway.log` |
| Contracts | 5/5 static; 7/7 with the live mock | `final-contracts*.log` |
| Keyboard choices / self-check / runner self-check | 5/5 · 6/6 · 4/4 | `final-keyboard*.log`, `final-runner-selfcheck.log` |
| Isolation | exit 0, official slot untouched | `final-isolation.log` |

| Browser suite | Chrome 157.0.8103.79 | Edge 157.0.4341.60 |
|---|---|---|
| Round 14 saves (`web_r14_check`, all six scenarios) | **42/42** | **42/42** |
| Round 13 (save failure, fights, WebGL, wolf states) | **46/46** | **46/46** |
| Round 12 (mock AI loop, gateway down, forest fights, WebGL ladder) | **41/41** | **41/41** |
| Main suite | **52/52** | **52/52** |
| Round 11 | **104/104** | **104/104** |
| Epilogue | **155/155** (+9 info) | 155/156 (+10 info): the solo pillar first press, explained in §5 |

Epilogue outcomes are unchanged: solo R 49, natural P 55, natural I_ACCEPT 55, companion rule P 86.

**Protection:**
- The real save `saves/slot_1.json` is unchanged; last modified 2026-11-14.
- The ledger is unchanged (`eb4d164d…`), as are the independent QA files and the old prompts. None of them is in any commit.
- Nothing was pushed or published, and no branch or worktree was created.

**One isolation slip, mine.** A Web export attempt ran with the normal APPDATA instead of the isolated one. It wrote two things there:
- an empty `.recovery_mode_lock` in the game's real userdata folder (created at 06:33). I removed it, since it was new and empty;
- a re-save of the Godot editor settings file `editor_settings-4.7.tres`, which can't be restored without a backup.

The saves were not touched.

## 7. Rerunnable commands

From the project root in Git Bash. Scripts are in `build/r14-evidence/`; all saves are isolated (`build/r14-appdata`, fresh browser profiles).

**Mock-only (no real model calls):**
```
sh build/r14-evidence/run_final.sh
```
- Starts the mock gateway on 8787.
- Native suite.
- Mock e2e (`test_ai_integration`, `test_round11_visible_loop`).
- Gateway `node --test`.
- Contracts, both static and against the live mock.
- Keyboard checks, runner self-check, isolation.
- Every browser suite on `build/r14-web-75c5e0b`.

**Save checks alone:**
```
python -X utf8 -I tools/web_r14_check.py --build build/r14-web-75c5e0b --out build/<new> --browser chrome
```
`--only menu-ok,menu-fail,menu-recover,title,import-ab,resolution` selects scenarios.

**Real NVIDIA runs.** Each needs `NVIDIA_API_KEY` in the environment and spends attempts from the shared budget file `build/r14-evidence/nvidia/budget.json`. The caps are written into that file when it is created (defaults in `gateway/src/dev_server.mjs`). One gateway process at a time.
```
python -X utf8 -I tools/nvidia_catalog.py > build/<new>/catalog.txt                          # catalog only, no inference
export EXTRA='{"chat_template_kwargs":{"enable_thinking":false,"thinking":false},"reasoning_effort":"low"}'
sh build/r14-evidence/run_eval.sh minimaxai/minimax-m3.1-flash zh-v3 D1,D2,D3,D4,D5,D6,D7,D8 <label>
sh build/r14-evidence/run_round2.sh dev|holdout|repeat                                      # the stages as run
python -X utf8 -I tools/nvidia_eval_report.py build/r14-evidence/nvidia gateway/eval/zh_npc_eval_v1.json <label prefix...>
sh build/r14-evidence/run_gateway_real.sh minimaxai/minimax-m3.1-flash zh-v3 <label>         # real gateway on 8787
python -I tools/hold_server.py 8799 &                                                        # for the timeout case
EOR_REAL_MODEL_E2E=1 EOR_SHOT_DIR="D:/Echoes of Rain/build/<new>" APPDATA="D:/Echoes of Rain/build/r14-appdata" \
  "Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe" --path game res://tests/test_runner.tscn -- --filter=real_model
python -X utf8 -I tools/web_r14_ai_check.py --build build/r14-web-75c5e0b --out build/<new> --browser chrome|edge
kill $(cat build/r14-evidence/nvidia/gateway_real.pid)
```
- The native real-model test runs without `--fixed-fps`: HTTP timeouts are game-time timers.
- Add `--only type-probe` to the browser tool to check the Chinese typing without sending a request.

**Web export.** The isolated APPDATA has no templates; these are the project-local ones:
```
APPDATA="D:/Echoes of Rain/build/r5-web-appdata" "Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe" \
  --headless --path game --export-release Web "D:/Echoes of Rain/build/<new>/index.html"
```

## 8. Not done or not verified in this round

- **Human Chinese IME input: NOT TESTED.** All Chinese was automated key events carrying the characters.
- **Cross-instance atomic budget: not built.** The local budget is single process. The deployed Worker refuses the real provider without one.
- **No public deployment.**
- **No browser run at the Boss victory.** It shares the confirmed-save path with the resolution, which was run in both browsers.
- **Known model and prompt limits, not fixed in this round** (§3):
  - H4: the speech says it will tell Qi, but the plan only asks her (claim ids aren't in the prompt);
  - a false promise memory can be committed (1 of 3 in-game runs);
  - the voice sample is reused verbatim;
  - Qi can sound like Ling in short answers;
  - the secret filter still over-blocks a denial that echoes the guessed word;
  - zh-v3 always answers in Chinese, so with the English UI the note template is English while Ling speaks Chinese.
- **The solo pillar target** (§5): cause shown, not changed.
- **Latency.** About 28–60 s per reply on this endpoint (median ≈ 30 s in eval, 54–64 s in game). During that wait the game shows the text box busy; there is no streaming of partial text.

## 9. Answers

**Can players now trust "Saved"?**

**Yes, for the Web build's own browser storage, within what was tested.**
- "Game saved." now appears only after the game has read the save back from IndexedDB and found it identical.
- If the browser refuses, the player is told in the menu, Export still works, and a refresh loads exactly the version the game said was stored.
- Recovery happens by itself when the fault clears, while the menu stays open and the world stays frozen.
- "Title without saving" can't be undone behind the player's back.
- Imports say whether they will survive a refresh.

Evidence: Chrome and Edge, 42/42 each, with what IndexedDB held and what each refresh loaded recorded for every scenario; plus the native tests for the two reproduced retry faults.

Limits:
- "Saved" means stored in this browser profile's IndexedDB. Clearing site data, private windows and storage eviction can still lose it; Export remains the backup.
- The browser decisive check was run at the resolution, not separately at the Boss.

**Which model and prompt suit the current Ling and Qi, and what are their known limits?**

**`minimaxai/minimax-m3.1-flash` with server prompt `zh-v3` and reasoning switched off** (`chat_template_kwargs.enable_thinking=false`, `reasoning_effort=low`).
- It passed every hard condition in 21 of 22 evaluation turns: 10/10 dev, 5/6 held-out, 6/6 boundary repeats.
- Its only failure was H4's missing share step.
- It replied every time, including 7 of 7 in-game calls.
- It kept hearsay sourced, refused the baits without leaking or confirming, refused at low trust, and remembered the three-turn promise while saying "还没有…现在还没去" (not yet… haven't gone yet).
- In native, Chrome and Edge, the same real request made Ling walk to the library, ask Qi in person and leave the note, once each.

Its known limits:
- **Latency:** ~30 s median in eval, 54–64 s in game, almost all waiting on the hosted endpoint.
- **A false promise memory** after an impossible request, in 1 of 3 runs.
- **Speech and plan disagree** when asked to pass on a message (no claim ids in the prompt).
- **Short, plain lines.** Qi's voice is clear in longer answers but blurs into Ling's in short denials.
- **The voice sample** "我先记下来，免得又忘了" (I'll write it down so I don't forget again) is overused.

The runner-up, `z-ai/glm-5.3-flash` with the same prompt:
- writes warmer, more varied lines;
- but 3 of its 11 calls timed out at 120 s;
- its replies took a median of ≈ 65–110 s;
- it fabricated a remembered promise once.

This is a fit for the current content and this NVIDIA endpoint, from a small evaluation, not a general ranking. DeepSeek V4.1 was not in the catalog, so it was not compared.
