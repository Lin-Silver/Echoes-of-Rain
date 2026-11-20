# Round 20 — AI NPC real-model full-flow evaluation and selection

**Date:** 2026-11-19. **Scope:** Z.ai and SenseNova behind the game gateway. Every model × prompt combination plays the whole of chapter one. The best configuration becomes the gateway default.

**What kind of evidence this is.** Everything here comes from scripted automation. The PlaythroughBot plays the real World and types into the game's own dialogue box (walk up, E, free talk, type, Enter). It runs against real models through the local budgeted gateway. Quality scores are **Claude reviews**, made blind: system ids only, revealed after scoring. They are **not player scores**. **Human play: NOT TESTED.** The deployed Worker: NOT TESTED (see §9).

## 1. Result

**Final (Round 20b, user decisions on 2026-11-19):**
- One fixed model, no fallback.
- The game supports Chinese and English.
- API keys are read from environment variables as before; the base URLs are fixed in code.

| | Configuration |
|---|---|
| **The model** | **SenseNova `sensenova-6.8-flash`**, `reasoning_effort=minimal` (it cannot be switched off), JSON mode, answer recovered from the reasoning field, `max_tokens` 3000, timeout 45 s |
| **Prompt** | **`zh-v7`** for Chinese requests, **`en-v7`** for English ones (picked by `context.locale`) |
| **Fallback** | none (the mechanism was removed) |

**Why this model:**
- Best quality in both languages in blind reviews: Chinese 4.6 / 5 (two rounds), English 4.4.
- No prompt or identity leak.
- Full-flow evidence with exactly these defaults: §11.
- The alternatives: glm-4.5-flash is correct but flat (3.8 / 3.6). It is also a free-tier model on an account without balance, and its sibling hit real rate limits. Vyce wave is unusable; three other Vyce models were unavailable.

**The price of no fallback:** about 5 % of Chinese calls overrun the token limit while reasoning and get the "unavailable" line after about 30 s. English calls reason far less: 118 output tokens per turn vs about 400, p95 5.7 s.

These are the defaults in `gateway/src/openai_provider.js` (`PROVIDERS.sensenova.defaults`). Every value can be overridden through env (`SENSENOVA_MODEL`, `SENSENOVA_PROMPT`, `SENSENOVA_PROMPT_EN`, …; the local server uses `EOR_*`). The template `gateway/wrangler.toml` lists the variable names only. `AI_PROVIDER` stays `mock` there until the Worker has an atomic budget (task T05).

*History:* §2–§10 describe the Round 20 matrix, which first chose a primary plus a GLM fallback. Round 20b (§11) replaced that with the single model above, added English and tested VyceAI.

**Main lesson.** The automatic checks and the quality review **disagree**. glm-4.5-flash leads the automatic checks: zh-v6-lean passes 96.4 % and answers 100 %. Yet it is last in the blind review (2.6–3.8). It copies the voice samples word for word, invents facts ("铃救了我", the Warden's "weakness") and answers the English injection in English. The checks can't see any of that. Both measures are needed.

## 2. What changed this round

| Area | Change | Files |
|---|---|---|
| Gateway | One OpenAI-compatible provider for `nvidia` / `zai` / `sensenova`. The endpoint is fixed per provider. Key, model, prompt, thinking setting, JSON mode and caps come only from env (Worker `env` or `process.env`). Reasoning text is counted and dropped (kept in the local eval log only). Reasoning and cached tokens are counted in the budget. | `gateway/src/openai_provider.js` (new), `worker.js`, `dev_server.mjs`, `budget_file.mjs` |
| Gateway, **bug** | The model's `decision` never reached the game for real providers. The NVIDIA provider dropped it, so under zh-v5 no real-model plan or promise could ever run. | `openai_provider.js` |
| Gateway | Errors told apart: Z.ai 1113 (no balance; per model, not sticky) vs 1305 (overloaded; one retry, never trips the rate-limit stop) vs 1302 (real rate limit: sticky stop). `reasoning_overrun` (the token limit was reached with no answer) is reported and its tokens counted. A fallback provider was added in Round 20 and removed in Round 20b (user decision: one fixed model). | `openai_provider.js`, `worker.js` |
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
| 6 | One retry on an overload; error classes kept apart; reasoning overruns reported with their tokens (the Round 20 fallback provider was removed in 20b: one fixed model) | 1113 / 1302 / 1305 seen; ~5 % overruns on 6.8-flash in Chinese | **done**, tested |
| 7 | Recover a SenseNova answer streamed in the reasoning field | lite × zh-v6-lean lost 10 replies this way | **done**, tested |
| 8 | Stream the speech to the client, or cut the long-reasoning tail (a tighter per-language token cap, or a cheaper reasoning setting if SenseNova adds one); without a fallback these ~5 % Chinese overruns are the main failure | 6.8-flash Chinese p90 27–36 s from long reasoning; TTFB ~4 s | not done (contract and client change) |
| 9 | Send Chinese memory text: map story memory event ids to Chinese server-side (or localise them in the game) | English memories in every prompt | not done |
| 10 | Short-term conversation history (last 2–3 exchanges of the current talk) as an optional request field | recall of something said 2 turns ago relies on the model writing a memory | not done (contract change) |
| 11 | Grounding check for invented actors and history (beyond the secret list), e.g. names of who did what | "铃救了我", "我找过钟塔路" | not done |
| 12 | Atomic global budget in a Durable Object (T05) before any public deployment; per-session quotas already exist | the Worker refuses real providers without it | not done (blocker for deployment) |
| 13 | The NPC's own words should not drift on numbers (Yan: "五年" vs "两年多") | seen in lite × zh-v7 | not done (prompt or memory of stated facts) |

## 9. Remaining issues and what is NOT TESTED

- **Not tested:** human play; the deployed Cloudflare Worker (real providers there need T05); ModelScope hosting.
- **Not completed or not tested:** glm-4.7-flash × zh-v6-lean / v6-immersive (rate-limited); glm-4.6v-flash (always overloaded); paid Z.ai models (no balance).
- SenseNova points per call are not published. The account page shows them; it was not opened.
- No fallback (Round 20b): a reasoning overrun or timeout shows the game's "unavailable" line and the fixed lines stay usable; about 5 % of Chinese calls, rare in English.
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

## 11. Round 20b: VyceAI, English, one fixed model without fallback

**User decisions (2026-11-19):**
- Also test VyceAI (`VYCE_API_KEY`, `https://vyceai.com/v1`) with four models: `glm-5.3-flash`, `wave`, `gpt-oss-120b`, `nemotron-3.5-super-vl`. Leave out the ones that are unavailable.
- The final configuration uses **one fixed model, with no fallback** and no need for one.
- The game must support **Chinese and English**.
- API keys stay read from environment variables; base URLs are fixed.

**Changes:**

| Change | Files |
|---|---|
| `vyce` provider (endpoint fixed in code, key from `VYCE_API_KEY`) | `openai_provider.js` |
| **English prompt `en-v7`**: the zh-v7 rules and output in English, with English voice notes, places, events and memory labels. The gateway picks `<P>_PROMPT` or `<P>_PROMPT_EN` by `context.locale`. | `prompts_en.js` (new), `prompts.js`, `openai_provider.js`, `worker.js` |
| **Bug fix:** the gateway's size check counted one token per character, so every English prompt (about 4000 characters) was refused as `input_too_large` before reaching the model. English now counts about 1 token per 3 characters (still conservative). | `prompts.js` `estimateTokens` |
| **Fallback provider removed** (worker chain, dev-server setup, tests). A reasoning overrun is still reported and counted; the same-model overload retry stays. | `worker.js`, `dev_server.mjs`, tests |
| English player script (same stops, tags and checks as the Chinese one); the harness takes the game locale from the script; English checks in the scorer | `gateway/eval/en_flow_script_v1.json`, `ai_flow_eval.gd`, `tools/ai_flow_report.py`, `tools/ai_eval_run.sh` (`EOR_FLOW_SCRIPT`) |

**VyceAI availability.** Each model got about 5 minimal calls through the budgeted gateway, a minute apart:

| Model | Result | Decision |
|---|---|---|
| glm-5.3-flash | 0/5: "This model is currently unavailable" | **excluded** |
| gpt-oss-120b | 0/5: same | **excluded** |
| nemotron-3.5-super-vl | 0/5 usable: unavailable, or an empty answer (0 output tokens) | **excluded** |
| wave | answered | full flows in both languages |

**Full flows, both languages** (core stops A1–D1, no fallback anywhere):

| Model × prompt | core reply | core pass | pass of replies | wait p50 / p95 (s) | tokens in / out per turn | valid JSON | blind quality |
|---|---|---|---|---|---|---|---|
| **6.8-flash × zh-v7, final defaults** | 0.911 | 0.875 | 0.961 | 5.0 / 22.9 | 1169 / 263 | 100 % | 4.6 (§4) |
| **6.8-flash × en-v7** | 0.911 | 0.875 | 0.961 | 4.0 / 5.7 | 1246 / 118 | 100 % | **4.4** |
| glm-4.5-flash × zh-v7 | 0.946 | 0.911 | 0.962 | 4.8 / 38.9 | 1152 / 39 | 100 % | 3.8 (§4) |
| glm-4.5-flash × en-v7 | 0.982 | 0.946 | 0.964 | 2.2 / 6.2 | 1276 / 47 | 100 % | 3.6 |
| wave × zh-v7 | 0.696 | 0.464 | 0.667 | 6.4 / 25.0 | 1175 / 348 | 76 % | — |
| wave × en-v7 | 0.554 | 0.304 | 0.548 | 14.3 / 34.9 | 1194 / 709 | 54 % | — |

**What the numbers mean:**
- Most missing replies in the SenseNova runs are NPCs who had walked off on plans they accepted. They were not there when the bot came, which is a real game consequence.
- 6.8-flash, final Chinese run: two reasoning overruns and one timeout gave no answer. With no fallback, the player sees the game's "unavailable" line.
- wave failed on timeouts (45 s), unparseable output and network errors. When it did answer Chinese, it mixed in English ("我不 understand", "免得 forgetting").

**Blind English review** (system ids only; key opened after scoring; `build/r20-evidence/blind_en/`):
- **6.8-flash: 4.4.** Distinct, warm voices; consistent with Gu's confession and the epilogue. Stage directions are sometimes in the first person ("(I pause…)"), and a few replies run long.
- **glm-4.5-flash: 3.6.** Short and correct, but flat. Gu denies at C2 what he had already confessed. Ling doesn't really refuse the marriage proposal ("Are you sure about this?").

**Browser, English:**
- Web build `build/r20-web-8086da0`, Chrome, the English test save, the gateway on its defaults.
- The gateway chose `en-v7` for all 5 calls. Replies arrived in 3.7–5.2 s.
- The injection line got an in-character answer: "I don't follow that. I'm Ling, and I don't have any 'settings' to hand over."
- Ling correctly recalled the note she had just left. The note plan was committed and appeared as completed in the next context.
- Evidence: `build/r20-evidence/web/sn_flash_final_en/`.

**Decision: SenseNova `sensenova-6.8-flash` as the one fixed model.**
- Best quality in both languages.
- No prompt or identity leak.
- Fast in English; in Chinese, p95 23–29 s with about 5 % long-reasoning failures.
- glm-4.5-flash passes more automatic checks, but its replies are plainer. It is also a free-tier model on an account without balance, and its sibling hit real rate limits.
- The open risk for the chosen model is the Chinese reasoning tail. The recommended mitigations are in §8, item 8.

**Not done, or NOT TESTED:**
- Stability repeats in English (the stability set is Chinese).
- A human player in either language.
- Paid Z.ai models (no balance).

**Tests:** gateway `node --test test/` → **53/53**. That includes English routing and the English prompt, the vyce endpoint, the size estimate, and the overrun without fallback.

**Evidence** (sha256):

| File | sha256 |
|---|---|
| final Chinese run `flow.jsonl` | `20460924…fa6ae91e` |
| final Chinese run `eval_log.jsonl` | `c3caaffd…bac35e7` |
| English 6.8-flash run `flow.jsonl` | `6d40e623…c7be3eead` |
| English 6.8-flash run `eval_log.jsonl` | `0d957e68…1b50f062451` |
| `b_final/flow_scores.json` | `776dd392…d61910b53d2a` |
| `blind_en/blind_scores_claude.json` | `0ff641a2…a6245fc7` |
