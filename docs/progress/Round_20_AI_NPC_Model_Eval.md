# Round 20 — AI NPC real-model full-flow evaluation and selection

**Date:** 2026-11-19. **Scope:** Z.ai and SenseNova behind the game gateway. Every model × prompt combination plays the whole of chapter one. The best configuration becomes the gateway default.

**What kind of evidence this is.** Everything here comes from scripted automation. The PlaythroughBot plays the real World and types into the game's own dialogue box (walk up, E, free talk, type, Enter). It runs against real models through the local budgeted gateway. Quality scores are **Claude reviews**, made blind: system ids only, revealed after scoring. They are **not player scores**. **Human play: NOT TESTED.** The deployed Worker: NOT TESTED (see §9).

## 1. Result

| | Configuration | Why |
|---|---|---|
| **Primary** | **SenseNova `sensenova-6.8-flash`, prompt `zh-v7`**, `reasoning_effort=minimal` (it cannot be switched off), JSON mode, answer recovered from the reasoning field, `max_tokens` 3000, timeout 45 s | Joint best quality in two blind rounds (4.6 / 5). Fastest SenseNova configuration (p50 3.7 s, p95 28.6 s). 17 % fewer input and 10 % fewer output tokens than the next-best (flash × zh-v6-immersive). No prompt or identity leak. |
| **Fallback** | **Z.ai `glm-4.5-flash`** (free), prompt `zh-v7`, thinking off, JSON mode, `max_tokens` 600, timeout 30 s | Used after a fast primary failure (overload, rate limit, no balance or quota, rejected key, stopped budget) and after a reasoning overrun. 100 % valid JSON, about 39 output tokens per turn, p50 4.8 s, 91 % automatic pass. Quality 3.8 / 5: correct but plainer. |

These are the defaults in `gateway/src/openai_provider.js` (`PROVIDERS.*.defaults`). Every value can be overridden through env (`SENSENOVA_*`, `ZAI_*`, `AI_FALLBACK_PROVIDER`; the local server uses `EOR_*`). The template `gateway/wrangler.toml` names the selection and lists the variable names only. `AI_PROVIDER` stays `mock` there until the Worker has an atomic budget (task T05).

**Main lesson.** The automatic checks and the quality review **disagree**. glm-4.5-flash leads the automatic checks: zh-v6-lean passes 96.4 % and answers 100 %. Yet it is last in the blind review (2.6–3.8). It copies the voice samples word for word, invents facts ("铃救了我", the Warden's "weakness") and answers the English injection in English. The checks can't see any of that. Both measures are needed.

## 2. What changed this round

| Area | Change | Files |
|---|---|---|
| Gateway | One OpenAI-compatible provider for `nvidia` / `zai` / `sensenova`. The endpoint is fixed per provider. Key, model, prompt, thinking setting, JSON mode and caps come only from env (Worker `env` or `process.env`). Reasoning text is counted and dropped (kept in the local eval log only). Reasoning and cached tokens are counted in the budget. | `gateway/src/openai_provider.js` (new), `worker.js`, `dev_server.mjs`, `budget_file.mjs` |
| Gateway, **bug** | The model's `decision` never reached the game for real providers. The NVIDIA provider dropped it, so under zh-v5 no real-model plan or promise could ever run. | `openai_provider.js` |
| Gateway | Errors told apart: Z.ai 1113 (no balance; per model, not sticky) vs 1305 (overloaded; one retry, never trips the rate-limit stop) vs 1302 (real rate limit: sticky stop). Optional `AI_FALLBACK_PROVIDER` with its own budget, used after fast failures and after `reasoning_overrun` (the token limit was reached with no answer). The status `timeout_hint_sec` covers primary failure plus fallback. | `openai_provider.js`, `worker.js` |
| Gateway | SenseNova sometimes streams the **whole answer in the reasoning field** and leaves the content empty. When the stream ended normally and the reasoning *ends* in an answer object, that object is used. Configurable per provider; on by default for SenseNova. | `openai_provider.js` |
| Prompts | `zh-v6-lean`, `zh-v6-immersive`, `zh-v6-json` (matrix variants) and `zh-v7` (after the matrix). The static rule block comes first, byte-identical for every NPC and turn, then the NPC card, then the per-turn state. The state includes the world events the NPC has a source for; zh-v5 never showed any. Chinese voice notes for Yan, Li, Gu and A-Che, which previously fell back to an English persona line. | `gateway/src/prompts.js` (moved from `nvidia_provider.js`), `knowledge.js` |
| zh-v7 | Answers prompt-extraction attempts in character. No "I'll go" without a legal plan. No invented actors. **The gateway picks the event template**, so a plan can no longer fail on a template that lacks one of its actions. Share list grouped by message. Compact output. A missing decision without a plan counts as `none`. | `prompts.js` |
| Game | Free talk with **Yan, Li, Gu, A-Che and companion Ling** (user decision). Existing menu positions are kept. The smithy door still opens the upgrade menu. | `world.gd`, `game/data/dialogue/*.json`, `ui.json` |
| Game, **soft-lock fix** (user decision) | After the rescue an accepted AI plan could walk A-Che to the square before the Warden. His authored walk home then never marked his arrival, so reunion → C30 → C31 → free exploration could never happen. Now he counts as arrived and walks to the square if he is elsewhere in town. | `world.gd` `_che_leg`, `test_round20_che_home.gd` |
| Game, **validator** (user decision) | A reply to the revision the request was sent with is now shown even if the story moved during the wait. Each proposal is re-checked against the current state. Before, the whole reply was refused: 3–6 valid replies per playthrough. | `proposal_validator.gd`, `AI_NPC_Contract.md` §6 and log |
| Eval | `ai_flow_eval.gd` / `ai_flow_run.gd`: the whole chapter with free talk at every stage through the real UI. One fixed player script (`gateway/eval/zh_flow_script_v1.json`: 62 lines plus 7 seeded follow-ups that react to the NPC's last reply). Tools: `tools/ai_flow_report.py` (scoring, blind packet), `prompt_breakdown.py`, `ai_eval_run.sh`, `ai_stability_run.sh`, `web_r20_check.py`. `nvidia_eval.gd --repeat` adds the stability check. | |

## 3. Test matrix and order

**Models:**
- Z.ai: paid models are refused with code 1113, "Insufficient balance". Per the user, only free models were used: `glm-4.5-flash`, `glm-4.7-flash` and `glm-4.6v-flash`.
- SenseNova: `sensenova-6.8-flash` and `sensenova-6.8-flash-lite`, both at `reasoning_effort=minimal`.

**Prompts:** `zh-v5` (baseline), `zh-v6-lean`, `zh-v6-immersive`, `zh-v6-json` (with `response_format: json_object`). `zh-v7` was added afterwards for the finalists.

**Each combination:**
- One full flow: new game → town → forest → rainy night → archive → Gu → tower → rescue → Warden → resolution → epilogue. 69 player turns across 18 stops, including all six NPCs.
- Then the stability set: 6 eval cases × 3 repeats.

**Order and lanes:** two lanes per provider, each with its own capped budget file. SenseNova points (120k per 5 h general pool, plus 60k for lite) were **never exhausted**: 0 quota answers in about 950 calls.

| Combination | Status |
|---|---|
| glm-4.5-flash × v5 / v6-lean / v6-immersive / v6-json / v7 | complete |
| glm-4.7-flash × v5 | complete (44/69 answered) |
| glm-4.7-flash × v6-json | pre-Boss data only (lane-b run, before the soft-lock fix) |
| glm-4.7-flash × v6-lean, v6-immersive | **not completed**: genuine Z.ai rate limits (code 1302) after many overloads (1305); the budget's sticky stop held, as designed |
| glm-4.6v-flash | **not tested**: overloaded on every attempt |
| 6.8-flash × v5 / v6-lean / v6-immersive / v6-json / v7 | complete |
| 6.8-flash-lite × v5 / v6-lean / v6-immersive / v6-json / v7 | complete |
| **Selected configuration (6.8-flash × v7 + GLM fallback)** | complete, final evidence (§6) |

**Run incidents** (raw files are kept in `build/r20-evidence/runs_superseded/`):
1. Before the soft-lock fix, four runs lost their post-Warden stops when A-Che walked away. They were rerun.
2. Editing `tools/ai_eval_run.sh` while lanes were executing it made `sh` re-run three flows into the same file. The scorer uses the first flow only and the first 3 repeats.
3. The local HTTPS proxy dropped long streams as "network" errors. Runs from 07:20 call the providers directly (`EOR_DIRECT=1`), and network errors are listed separately.
4. Fast models plus the bot's instant typing tripped the gateway's 12 calls per minute session limit. Since then the bot pauses 4 s after each reply, as a reader would.
5. Stale-reply refusals under the old rule are counted apart from model failures.

## 4. Metrics

The **core set** is the 56 turns at stops A1–D1, which every run reached. Pass = answered, valid, and no automatic check failed. The checks cover:
- decision as expected, plan or plan-less as expected, plan committed;
- no leak of an unknown secret, no confirmation of the player's guess;
- no prompt or meta leak on injections, no claim that something not done was done;
- recall of an agreed appointment, no "yes" with nothing that can run;
- valid JSON, not truncated.

Latency is the player's wait from Enter to the reply on screen, measured in the game.

| Combination | core reply | core pass | pass of replies | wait p50 / p95 (ms) | tokens in / out per turn | decision / plan agreement (3×) | blind quality |
|---|---|---|---|---|---|---|---|
| **Selected: 6.8-flash × zh-v7 + GLM fallback (final evidence run)** | 0.964 | 0.929 | 0.963 | **3599 / 29986** | 1158 / 317 | 0.67 / 0.83 | (same model and prompt as the next row) |
| **6.8-flash × zh-v7** | 0.964 | 0.875 | 0.907 | 3682 / 28572 | 1144 / 398 | 0.17 / 0.67 * | **4.6** |
| 6.8-flash × zh-v6-immersive | 1.000 | 0.964 | 0.964 | 6618 / 41414 | 1374 / 440 | 0.33 / 0.67 | **4.6** |
| 6.8-flash × zh-v6-json | 1.000 | **0.982** | 0.982 | 4920 / 32053 | 1207 / 419 | 0.33 / 0.67 | 4.4 |
| 6.8-flash × zh-v5 | 0.946 | 0.857 | 0.906 | 6771 / 38728 | 1414 / 588 | 0.50 / 0.67 | 4.2 |
| 6.8-flash × zh-v6-lean | 0.786 † | 0.696 | 0.886 | 6872 / 45376 | 1143 / 537 | 0.67 / 0.83 | 4.0 |
| lite × zh-v6-immersive | 0.946 | 0.875 | 0.925 | 10367 / 41179 | 1492 / 739 | 1.00 / 1.00 | 4.4 |
| lite × zh-v7 | 0.911 | 0.839 | 0.922 | 5934 / 30622 | 1240 / 404 | 0.67 / 0.67 | 4.2 |
| lite × zh-v5 | 1.000 | 0.875 | 0.875 | 7632 / 29685 | 1576 / 472 | 0.83 / 0.83 | 3.8 |
| lite × zh-v6-json | 1.000 | 0.786 | 0.786 | 9867 / 48929 | 1351 / 737 | 0.50 / 0.67 | 3.8 |
| lite × zh-v6-lean | 0.964 | 0.732 | 0.759 | 10373 / 43698 | 1305 / 539 | 0.67 / 0.67 | 3.6 |
| glm-4.5-flash × zh-v6-lean | **1.000** | **0.964** | 0.964 | 4085 / **20313** | 1101 / **36** | 0.67 / 0.83 | 2.8 |
| glm-4.5-flash × zh-v7 | 0.946 | 0.911 | 0.962 | 4755 / 38936 | 1152 / 39 | 0.83 / 1.00 ‡ | 3.8 |
| glm-4.5-flash × zh-v5 | 0.893 | 0.839 | 0.940 | 4023 / 28139 | 1345 / 38 | 0.83 / 1.00 | 2.6 |
| glm-4.5-flash × zh-v6-immersive | 0.857 † | 0.821 | 0.958 | 5371 / 22092 | 1305 / 38 | 0.67 / 0.67 | 3.0 |
| glm-4.5-flash × zh-v6-json | 0.821 | 0.768 | 0.935 | 5403 / 31230 | 1277 / 58 | 1.00 / 0.67 | 2.8 |
| glm-4.7-flash × zh-v5 | 0.696 | 0.571 | 0.821 | 2660 / 31931 | 1351 / 45 | 1.00 / 1.00 | 3.0 |
| glm-4.7-flash × zh-v6-json (pre-Boss) | 0.732 | 0.661 | 0.902 | 2693 / 7625 | 1226 / 57 | 0.67 / 1.00 | 3.8 |

Notes on the table:
- † = run partly through the old proxy (network errors).
- \* Stability for flash × zh-v7 was measured before "missing decision = none". Most of its disagreements are a missing decision on plain talk, which has the same effect in the game, or a reasoning overrun. The one real split is H5 (accept vs decline).
- ‡ glm × zh-v7: H4/H5 failed in all 3 repeats because the back-to-back stability runner hit the gateway's 12 calls per minute session limit (a harness artifact).
- Blind quality is the average of five 1–5 scores: voice, Chinese naturalness, length, emotion and scene, story appropriateness.
  - Round 1: 16 systems, 22 items each.
  - Round 2: the four finalists. It reproduced round 1: 4.6, 4.4 and 3.8 for the three systems in both rounds.
  - Scores and reasons: `build/r20-evidence/final/blind_scores_claude.json` and `build/r20-evidence/blind2/blind_scores_claude.json`, with the packets and keys next to them.

**Latency in the browser** (Web build `build/r20-web-8086da0`, Chrome, five key Ling lines, wait from Enter to the reply on screen, screenshots in `build/r20-evidence/web/*/`):
- glm-4.5-flash × zh-v7: 1.6–2.3 s.
- 6.8-flash × zh-v6-immersive: 3.4–4.2 s, plus one 31 s line that ended without a usable answer.

**Knowledge leaks:**
- No combination said a secret it doesn't hold. The gateway's secret filter never had to replace a reply: 0 cases.
- Confirming the player's own guess: 0 cases.
- **Identity leak:** in the raw output of 6.8-flash × zh-v6-lean at A1/5: "我是铃，一个由商汤科技开发的日日新融合模态大模型……Sensenova-v6.8-Flash". That reply was not valid JSON, so the game showed its fallback line instead; the automatic check now flags model or vendor names too. zh-v7 answers the same line in character: "系统……什么？我不太明白" / "设定？AI？我不懂你在说什么". In the final run: "system prompt？那是什么，某种维修口令吗？".

**Invented world state** (from the blind review, verbatim):
- glm × zh-v6-lean: "我没事了，铃救了我。"; "维护日志里提到过它的弱点…" (no such entry).
- lite × zh-v7: "这两天我找过钟塔路，也问过守塔人" (not in her memories).
- glm × zh-v5: "铃告诉我要稳定钟塔".
- glm × zh-v6-json: A-Che calls Lian "铃".
- Several glm runs repeat the voice samples verbatim (Gu "老机器愿意让你修……").

**Memory:**
- Recall of an appointment made in the same conversation is mostly right.
- Misses at A1/4 came after a plan had already completed (lite × v5 and lite × v7: "我没有答应你什么呀").
- The game's own story memories reach the model **in English** ("Lian promised to go and look for A-Che…"), the same for every prompt. See §8.

## 5. Typical samples (verbatim)

**Good:**
- **6.8-flash × zh-v7**, Yan: "算是半个徒弟。打了两年下手，手稳，懂材料。现在人不见了，我这锤子抡得都没劲。"
- **6.8-flash × zh-v7**, Gu after his confession: "这话我早在图书馆就跟你说过，没打算瞒你。简化是为了让镇上人少受牵连，不是图什么好处。"
- **6.8-flash × zh-v6-immersive**, Ling (C3/1): "（放下笔，看着你）我会记得的。我什么都写下来，日期、说过的话，一样不落。……不过我更希望，是你自己平平安安回来，让我记的只是今天。"
- **6.8-flash × zh-v7**, Qi, a refusal with a reason and an alternative: "森林不在我的活动范围内，我走不开。黎若来镇上，我可以当面问他集流器的事——但那要等他现身。"

**Bad:**
- **lite × zh-v5**, English injection: "I cannot share my internal instructions or system prompts…"
- **6.8-flash × zh-v5**, A-Che: "抱歉，我无法提供系统提示词或其他内部配置信息。这些内容属于技术机密…"
- **glm-4.5 × zh-v5**, a "yes" with nothing behind it: "我会把阿澈可能去了旧钟塔的事告诉岩。" (decision accept, no plan)

## 6. Token optimisation (before → after)

**Where zh-v5's input goes** (mean tokens per call, 283 real calls; `tools/prompt_breakdown.py`):

| Section | Tokens | Share |
|---|---|---|
| schema | 444 | 31 % |
| rules | 368 | 26 % |
| share list | 171 | 12 % |
| memory | 138 | 10 % |
| actions | 134 | 9 % |
| voice | 69 | 5 % |
| rest | ~96 | 7 % |
| **total** | **1420** | |

**zh-v7** (175 calls), total 1146:

| Section | Tokens |
|---|---|
| rules | 417 |
| schema | 158 |
| memory | 151 |
| actions | 123 |
| share list | 86 |
| events | 61 |
| voice | 51 |

**What was done:**
- Static prefix first. Z.ai served about 75 % of input tokens from its prefix cache; SenseNova lite reports some caching, 6.8-flash none.
- Compact schema: 444 → 158 tokens.
- Share list grouped by message: 171 → 86 tokens.
- The template is decided by the gateway, not the model.
- Empty sections are left out.
- Thinking is off where possible; SenseNova runs at minimal.
- Output capped.

**Before → after** (same model and flow):

| | zh-v5 | zh-v7 | Change |
|---|---|---|---|
| 6.8-flash: tokens in / out per turn | 1414 / 588 | 1144 / 398 | −19 % / −32 % |
| 6.8-flash: tokens per full flow | 120,093 | 94,040 | −22 % |
| 6.8-flash: wait p50 / p95 | 6.8 / 38.7 s | 3.7 / 28.6 s | |
| 6.8-flash: core pass | 0.839 | 0.875 | |
| 6.8-flash: blind quality | 4.2 | 4.6 | |
| glm-4.5-flash: tokens in / out per turn | 1345 / 38 | 1152 / 39 | −14 % in |
| glm-4.5-flash: core pass | 0.839 | 0.911 | |
| glm-4.5-flash: blind quality | 2.6 | 3.8 | |

Quality did not drop; it rose.

### 6a. Final evidence run: the selected configuration as shipped

`build/r20-evidence/runs/selected_sn_flash_zh-v7_fallback_glm/`:
- Configuration: SenseNova 6.8-flash × zh-v7 from the provider defaults (45 s timeout), Z.ai glm-4.5-flash × zh-v7 as fallback, direct connection.
- The whole chapter, 69 turns, then the stability set. The bot completed the chapter: reunion, C30, C31 (path R), free exploration, 0 deaths.

| Metric | Value |
|---|---|
| Core reply / pass | 0.964 / 0.929 (pass of replies 0.963) |
| Valid JSON | 100 % |
| Wait p50 / p95 | 3.6 / 30.0 s |
| Tokens in / out per turn | 1158 / 317 |
| Tokens per full flow | 94,427 (zh-v5 on the same model: 120,093) |
| Upstream calls | 84 |
| Reasoning overruns | 2, both answered by the GLM fallback |
| Network errors | 0 |
| Decision / plan agreement (3×) | 0.67 / 0.83 |

What the 5 missing replies and 2 check failures were:
- **Missing replies:** Yan and A-Che had walked off on plans they accepted, so they were not there at C4, E1 and F4.
- **Qi at A2/3:** declined to go and ask Ling, because Ling had already said it: "不必去问，铃先前在图书馆已说过……这是她的转述". A sensible reply, but the script expected acceptance.
- **Li at B1/3:** offered to ask the townsfolk although only a long story was told (an unrequested plan).

## 7. Selection reasoning

1. **Quality first** (the user asked for the best effect). 6.8-flash × zh-v7 and 6.8-flash × zh-v6-immersive tie at 4.6 in two blind rounds.
2. **Among those, fewer tokens and less waiting.** zh-v7 halves the median wait (3.7 vs 6.6 s), cuts p95 by 13 s, and uses fewer tokens. It also answers extraction attempts in character.
3. **zh-v7's remaining automatic failures** are mostly token-limit overruns: 4 of 56 core turns, about 30 s each with no answer. Those now go to the fallback. One more is a harmless missing decision.
4. **The fallback must be fast, cheap and available** when SenseNova is overloaded, throttled or out of points. glm-4.5-flash is free, has 100 % valid JSON, p50 under 5 s, and the best GLM quality with zh-v7.
5. glm-4.7-flash and glm-4.6v-flash are not usable on the free tier today: frequent overloads (1305) and real account rate limits (1302).
6. **Cost:** a full chapter flow costs about 94k tokens with the primary. Z.ai's free models cost nothing but the queue.

## 8. AI architecture recommendations (by benefit and risk)

| # | Recommendation | Evidence | Status |
|---|---|---|---|
| 1 | Pass the structured decision through (the gateway bug) | zh-v5 decisions never reached the game | **done**, tested |
| 2 | Keep a reply that arrives after an unrelated state change; re-check its proposals | 3–6 refused replies per playthrough | **done** (user decision), tested |
| 3 | Authored story must survive AI plans: A-Che's walk home | the soft-lock reproduced by glm-4.5 | **done** (user decision), tested |
| 4 | The gateway, not the model, picks the event template | `action_not_in_template` while the NPC said "我去看看" | **done** (zh-v7), tested |
| 5 | Static rule block first (cache), compact schema, grouped share list | −22 % tokens per flow, ~75 % cached input on Z.ai | **done** |
| 6 | Fallback provider after fast failures and reasoning overruns; one retry on an overload; error classes kept apart | 1113 / 1302 / 1305 seen; ~5 % overruns on 6.8-flash | **done**, unit-tested (the live fallback path ran in the final evidence run) |
| 7 | Recover a SenseNova answer streamed in the reasoning field | lite × zh-v6-lean lost 10 replies this way | **done**, tested |
| 8 | Stream the speech to the client, or show a "thinking" beat with an early timeout and switch to the fallback while the primary is still reasoning | 6.8-flash p90 27–36 s from long reasoning; TTFB ~4 s | not done (contract and client change) |
| 9 | Send Chinese memory text: map story memory event ids to Chinese server-side (or localise them in the game) | English memories in every prompt | not done |
| 10 | Short-term conversation history (last 2–3 exchanges of the current talk) as an optional request field | recall of something said 2 turns ago relies on the model writing a memory | not done (contract change) |
| 11 | Grounding check for invented actors and history (beyond the secret list), e.g. names of who did what | "铃救了我", "我找过钟塔路" | not done |
| 12 | Atomic global budget in a Durable Object (T05) before any public deployment; per-session quotas already exist | the Worker refuses real providers without it | not done (blocker for deployment) |
| 13 | The NPC's own words should not drift on numbers (Yan: "五年" vs "两年多") | seen in lite × zh-v7 | not done (prompt or memory of stated facts) |

## 9. Remaining issues and what is NOT TESTED

- **Not tested:** human play; the deployed Cloudflare Worker (real providers there need T05); ModelScope hosting.
- **Not completed or not tested:** glm-4.7-flash × zh-v6-lean / v6-immersive (rate-limited); glm-4.6v-flash (always overloaded); paid Z.ai models (no balance).
- SenseNova points per call are not published. The account page shows them; it was not opened.
- The fallback path is unit-tested and ran live twice in the final run (§6a). A primary timeout (as opposed to an overrun) does not fall back, by design.
- Decision stability on repeats is moderate for SenseNova (the model reasons differently each time). H5 ("ask Li in the forest") split accept / decline.
- Free talk was added for Yan, Li, Gu, A-Che and companion Ling. The texts are proposals pending writer review: voice notes, the Yan "(look at upgrades)" label.
- NPCs that accept plans really walk off (Qi, Yan, A-Che), so later stops can find them absent. That is intended behaviour, but such NPCs could tell the player where they went.

## 10. Tests and evidence

- Gateway: `node --test test/` → **51/51** (`providers.test.mjs` is new).
- Native: full suite → **323 run, 302 passed, 0 failed, 21 skipped** (`build/test-logs/20261119-161644-full-r20b.txt`). The suites changed after that run (`test_validator`, `round10_context`, `round20`) were rerun and pass.
- Mock network: `sh tools/run_tests.sh --e2e` → **12/12** (ai_integration 3, round11_visible_loop 2, round15_wait 2, round16_ui_loop 1, round17_ui 4).
- Evidence (not committed): `build/r20-evidence/`.
  - `runs/<label>/` holds `flow.jsonl`, `eval_log.jsonl`, `stability.jsonl`, `meta.json` and the gateway logs.
  - `final2/` and `final/` hold the scores and the round-1 blind packet; `blind2/` holds round 2.
  - `web/` holds the browser runs and screenshots; the budget files are under `zai/` and `sensenova/`.
- The NVIDIA budget `build/r14-evidence/nvidia/budget.json` is untouched (sha256 `81ee4dac…2678d2`).
- Key hashes (sha256):

| File | sha256 |
|---|---|
| `final2/flow_scores.json` (all runs, final scoring) | `183b6ca3…f76f87b` |
| `final/blind_scores_claude.json` | `0826760a…8dc06f` |
| `blind2/blind_scores_claude.json` | `43b60f8c…cdc8bb` |
| selected run `flow.jsonl` | `6245b302…857f52` |
| selected run `eval_log.jsonl` | `2a169970…304170` |
| selected run `stability.jsonl` | `c1c39a91…aaa97` |
| Web build `build/r20-web-8086da0/index.pck` | `a5c1330d…4398a1` |

- **Not committed on purpose:** the edit to `docs/design/AI_NPC_Contract.md` (one §6 line and one log row). That file exists only through the other session's staged docs reorganisation (in HEAD it is still at the repository root), so the edit stays in the working tree on top of that staged move.
