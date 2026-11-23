# Echoes of Rain — Development Progress Ledger

Factual task ledger. Status vocabulary: **VERIFIED** (implemented and checked by a real run/test listed here) · **IMPLEMENTED-UNVERIFIED** · **PARTIAL** · **NOT IMPLEMENTED** · **BLOCKED** · **FAILED**. A file existing is never a status.

## Current status (2026-11-20, `1d1879b`, Round 23 follow-up)

Supersedes the task rows of Rounds 1–4 below, which stay as the historical record. Details and evidence are in the round reports under `docs/progress/` (Rounds 5–21) and the independent reviews under `docs/qa/`. "Automated" means tests and scripted bots or browsers, **not a human playtest**.

| Task | Status | Basis |
|---|---|---|
| T00–T01 | VERIFIED | Godot 4.7.2 project, 960×540, 32×32 tiles, fixed PC key layout (no remapping, user decision 2026-11-19). |
| T02 | VERIFIED (local) | Single-thread Web export, tested in Chrome and Edge. The local launcher and current build identity are listed in [the playtest kit](../qa/Playtest_Chapter1.md). |
| T03 | VERIFIED (local and private Studio) | Gateway endpoints and contract tests (`gateway/` `npm test` 59/59). The Node adapter serves the endpoints in ModelScope Docker. |
| T04 | VERIFIED | Versioned saves, integrity, backup recovery, export/import, IndexedDB in the browser (Rounds 6, 13); `world.explored` added in Round 21 with older saves upgrading. |
| T05 | VERIFIED (private Docker) | ModelScope reserves each dialogue request on its persistent workspace before calling SenseNova. Local multi-process tests checked exclusive reservations. A Studio redeploy retained the provisioned budget and online dialogue. Public abuse and capacity acceptance remain open. |
| T06–T08 | VERIFIED (automated) | Platforming, warrior/mage combat, 18 skills with library loadout, equipment, affixes, smith, loot, death drop. Balance not human-tested. |
| T09–T11 | VERIFIED (automated and local Chrome) | Six NPCs support free talk. The archived full-playthrough Web build used the pinned `sensenova-6.8-flash` through the local gateway. Ling carried out a visible Chinese request and recalled it in English after reload. AI off leaves the mainline playable. |
| T12 | VERIFIED (automated) | All areas (dream, town, forest, mine, archive, tower forecourt, inner tower, core) with final art (Round 19, Final Art Integration). Explored-area map (Round 21). |
| T13–T14 | VERIFIED (automated) | C00–C05 and F00–F04, M00–M04, S00–S04. Any two evidence classes unlock the tower. After the first evidence the HUD directs players already in town to another investigation and keeps the return-to-town option in the field. |
| T15 | VERIFIED (automated) | 6 common + 2 elite enemy types and the three-phase Warden. Chapter 1 uses fixed Standard difficulty (user decision 2026-11-19). |
| T16 | VERIFIED (automated and local Chrome) | C20–C32, E01–E03, fixed-node travel after the Boss, and N01–N06 have automated coverage. In Chrome, a new warrior completed Stabilize and one branch of each optional event. The bilingual `-X-` lines still await writer approval. |
| T17 | VERIFIED (art in game) | All chapter-one art delivered and wired; Round 21 map frame and HUD icons accepted. |
| T18 | VERIFIED (automated and local Chrome signal) | Code-generated music, ambience and SFX. Chrome detected audio during exploration and all three Warden phases. Human listening NOT TESTED. |
| T19 | VERIFIED (private Docker) | The [ModelScope space](https://www.modelscope.cn/studios/RaidenSilver/echoes-of-rain) serves the game and calls SenseNova from the container using a Studio secret. Real dialogue and restart recovery were verified. Public host acceptance and embedded save persistence remain pending. |
| T20 | PARTIAL | Current Round 23 native suite 367 run / 346 passed / 0 failed / 21 skipped; scripted playthrough 10/10; mock gateway E2E 12/12 (QA follow-up); Chrome/Edge 12-check smoke each (QA follow-up). A separate complete Chrome warrior run on an archived earlier build covered the real model, IndexedDB reload, export, map input and foreground frame sampling. Round 23 Web export was checked only for load/menu/Continue. Both timed human runs and the target-device/browser matrix are pending. |
| T21 | NOT STARTED | Video, screenshots, creator's notes, WeChat article; organiser questions in `Contest_QA.md` mostly open. |

## Project map and completion snapshot (2026-11-20)

The Chapter 1 preview runs in a private ModelScope Docker space with live SenseNova dialogue and pre-call budgeting. Automated coverage and a documented local Chrome warrior clear on an earlier build support the current milestone. The mainline time target, human acceptance for both classes, narrative and presentation approval and public release evidence remain open.

| Area | Current contents | Completion evidence / boundary |
|---|---|---|
| `game/` | Godot 4.7.2 client, scenes, combat, saves, dialogue, world data, art/audio and native tests | Broad automated and local browser evidence; human feel/balance and full acceptance matrix incomplete. |
| `gateway/` | Game-specific router, ModelScope Node adapter, provider, sessions, prompts, tests and model evaluations | Private Docker deployment and persistent call budget verified. Public load testing remains pending. |
| `contracts/`, `fixtures/` | NPC request/response and local-save schemas; fixtures | Implemented locally; retain schema/version alignment when changing callers. |
| `docs/` | Story/GDD, implementation and verification plans, progress ledger, round reports, QA, art/license and contest records | Planning and reports exist; script additions and remaining branches still need writer/acceptance review. A register template is not proof that every shipped asset has cleared rights review. |
| `tools/`, `build/` | Local test/export/launch tooling and generated builds/evidence | `build/modelscope-1d1879b/web` contains the public preview export. Other build and QA evidence remains tied to its own version. |

Current evidence baseline: commit `1d1879b` on `main`, working tree clean when reviewed. Round 23's 367-test result and 55 gateway tests belong to that round's reported run; the distinct 357/54 counts in older archived QA are historical evidence, not current totals. The real-model/browser playthrough used its archived PCK and must not be attributed to the Round 23 export.

## ModelScope public preview (2026-11-20)

The public [ModelScope Studio](https://www.modelscope.cn/studios/RaidenSilver/echoes-of-rain) serves a Static build exported from `1d1879b` with the localhost AI endpoint removed in the export copy. Studio repository commit `ebef03ec86400d05a0a9bbbce93c2407ea55440c` and PCK SHA-256 `f3ffce59340e7ebbbb5a1ba9cd6da52c66ed7d5319b93de03bc627e3dc7c5ddd` identify the package. Scripted dialogue and the main story are available in offline mode. The preview uses no SenseNova secret. The four online entry and binary files matched the local export by SHA-256. In an unauthenticated Chrome session, the ModelScope embedded game reached the title screen and opened a fresh prologue. First load was slow on the test connection (about 63 MB of core assets). Production QA in T20 remains open.

The user selected a same-origin ModelScope Docker service for online dialogue on 2026-11-20. The service will read `SENSENOVAAI_API_KEY` as a Studio runtime secret and call SenseNova directly. Cloudflare is out of scope for this deployment. The transition requires runtime storage for the shared call budget and real browser verification.

The Studio cover was updated and verified in the owner settings page and via the Studio API. Studio repository commit `9132187` contains the original promotional image. The space was private and running as Static at verification.

The Studio was redeployed at 23:49 Mountain time from `master` at `9132187`. The Studio API returned `Running`, and the runtime log confirmed that the Static launcher was serving `index.html` on port `7860`. The Docker service and live AI remain pending.

## ModelScope Docker and real SenseNova (2026-11-21)

Studio `master` commit `bf692aadbfc31b0ce63aa41b8fa01d0eb6e391e7` serves the Godot Web export and the game API together. The container uses `SENSENOVAAI_API_KEY` and `EOR_SESSION_SECRET` injected by ModelScope. The first live dialogue returned HTTP 200 in 20.5 seconds. After removing the temporary budget setup secret and redeploying, the initialization endpoint returned 404 and AI still reported available. The first post-restart request returned 503 after upstream reasoning exhausted its output allowance. A second post-restart request returned an in-character answer from `sensenova-6.8-flash` in 12.6 seconds (`req-studio-1795245099`). The private inference URL also served the HTML, WASM, and PCK with the expected formats.

The gateway suite passed 59/59. An isolated local Chrome run of the same Godot export opened a fresh prologue and reached its same-origin gateway in mock mode. The live Studio checks exercised the actual NPC API through ModelScope's authenticated endpoint. Full play in the deployed browser frame and save persistence were not exercised in this round.

## Quest log and tracking (R25, 2026-11-22, on `072a258`)

User request: a page listing the quests taken on; click one to read its brief; track one and the guidance follows it, updating as its destination changes. **VERIFIED** (scripted, not a human playtest).
- **The page:** O, or the new action-bar button.
- **What it lists:** the main story by part, the three investigations, and the six optional errands once they are taken on, in progress first, then completed.
- **What follows the tracked quest:** `GuideRules.objective` now reads the tracked quest (`QuestRules`), so the trail, the NPC marker, the map star and the HUD line switch at once. They follow the quest's own next step and the NPC's current place.
- **Fallback:** a finished or unknown choice falls back to the main quest, with a notice.
- **Save:** `world.tracked_quest` (schema updated; older saves get "").
- **Fix found in the browser:** E a step short of Yan opened the forge, because the smithy door was nearer and its handler skipped Yan's pending events. Now the door lets Yan speak first (errand, ending reaction, C30), as the library door already did for Qi. The person a quest chosen in the log leads to also outranks a door or sign beside them (main-story people keep the authored order: the notice board before Ling).
- **Tests:** `test_round25_quest_log` 9/9; the two E-target tests fail without the fix.
- **Browser:** `tools/web_r25_quest_check.py` against the Web export in Chrome, zh and en, 18/18 each. It takes A-Che's tool roll, tracks it with the keyboard, follows the trail to Yan, hands it over from the spot where E used to open the forge, sees the guide return to the main quest, then tracks the forest with the mouse.
- **Details:** [quest log report](../qa/Quest_Log_20261122_zh.md).

## AI conversation memory and quality round (2026-11-22, on `4eb5796`)

User choice after the playthrough: the NPC forgot its own previous line. Request v1 DRAFT r5 adds `context.recent_turns` (the conversation now open, only accepted and shown replies); the gateway shows them in zh/en v7/v8 just before the new line, swaps out quotes and section brackets, and drops the oldest turns before refusing an oversized input. Real SenseNova with Ling's real context: with the turns she named the place from her previous answer 3/3, without them 0/3. Found while checking it: enemies kept attacking during a conversation; now enemies hold and no hit lands while the dialogue box is open.

Then (user: tokens are unlimited, make the AI quality right): no token-saving limits (8 turns kept whole, SenseNova `maxIn` 16000); replies are hedged after 8 s and retried on network errors, reasoning overrun, unparsable, unfinished or secret-leaking output and on account rate limits (at most 3 calls, each budgeted). Four rounds of real full-chapter evaluation (SenseNova, zh and en, 69 lines per run, every reply read) found and fixed: Qi called "he" by other NPCs (residents line in the world lore); first-person stage brackets (en 50/105 → 0); plans re-written when recalling an agreement; a second errand agreed while one is still to run (one errand at a time in the prompt, next to the plan status; the game now says it was not taken on); a failed errand forgotten once a later plan replaced it (every agreed errand is now remembered as a promise bound to its plan); an appointment agreed with decision none; and, in the browser, an NPC setting off on an errand while Lian was still talking with her (no step starts during the talk). Final round: 0 leaks, 100% JSON, 0 network errors, 0 first-person brackets, wait p50 4.1–4.5 s. Details: [AI quality report](../qa/AI_Quality_Eval_20261122_zh.md), [playthrough report](../qa/Browser_Playthrough_20261121_zh.md) (last two sections).

## Round 24 browser playthrough (2026-11-22, on `8e72356`)

A full chapter played in the Claude desktop browser pane against the Web export with real SenseNova (warrior; forest and mine investigations; Stabilize ending; chapter complete, Ling joins). 26 issues found; 12 fixed with tests (one more, the collector brightness, only partly) and rechecked in the browser where the state allowed: near strip fades when Lian walks behind it; dream silhouette visible; Lian's portrait in free-text input; opened chests say Examine on screen; forest guide points at the unread contacts first; choice options sit side by side and wrap (box top 370 px with two options, 342 px with five); class cards clear of the C04 box; emptied supply crate yields to Yan; faster camera on long drops; Boss bar name used the OS font (boxes on the Web); tower anchor first touched after the Warden offers travel. Native suite 389 run / 368 passed / 0 failed / 21 skipped. Open (design/art): mine rock is flat black, the elite guard is switched off at a console, A-Che walks home one leg per area change (the player waits at the square with no hint), AI has no conversation history (confirmed in play), the receiver answer is in its option text, the Stabilize ending is two lines. Details: [playthrough report](../qa/Browser_Playthrough_20261121_zh.md).

## Round 24 (2026-11-21, committed as `8e72356`)

First P0 group from the [2026-11-21 review](../qa/Game_Review_20261121_zh.md): framing and hit feel. The camera is lifted and may show six painted ground rows below the map, so feet sit 60–70% down the screen in every main area (above the action bar and the dialogue box); look-ahead stays inside the map; opaque, darker near strip; open pits get a dim back wall. During scenes the bottom HUD hides and system notices wait, including ones already on screen. Hitstop (2–6 physics frames), deterministic camera shake (Settings toggle), enemy hurt state with poise; armoured enemies and the Warden keep super armour. Native suite 379 run / 358 passed / 0 failed / 21 skipped; playthrough 10/10; Web export loads to the prologue (real-time Web play NOT TESTED). How the feel lands in human hands is not tested. Details: [Round 24 report](../progress/Round_24_Framing_Feel.md).

## Round 23 (2026-11-20)

Opening scenes rewritten for background and motive; world relinked (east gate → forest → tower road at the forest's end; mine head dug into the town); AI prompts `zh-v8`/`en-v8` with shared world lore and per-NPC life; spells burst on walls; guide trail, NPC markers and a reworked map. Native suite 367 run / 346 passed / 0 failed / 21 skipped; playthrough 10/10; gateway 55/55. Real SenseNova probe of zh-v8/en-v8: 18/18 replies in-world and inside knowledge limits after one lore fix (v7 baseline failed three world questions). The guide trail is a world-anchored line from Lian to the objective. New lines await writer review; Web build checked only for load and Continue. Details: [Round 23 report](../progress/Round_23_World_Story_Guide.md).

## QA follow-up verification (2026-11-20)

- The first-evidence guidance and bundled Chinese toast font each reproduced a failure before the fix and passed in the full run after it. In town, the HUD now asks the player to find a second evidence category. The outdoor return option and two-evidence convergence guidance have regression coverage.
- The HUD toasts inherit the bundled CJK theme. The Chinese screenshot in `build/qa-fixes-20261120/browser-final/chrome/02-town-hud.png` shows readable guidance and the library notification. The current export also passed old-save import, Alt/map input, IndexedDB and refresh/Continue checks.
- The Godot runner stops audio and drains it on real-time frames before quitting. `tools/run_tests.sh` treats late shutdown errors as failures and forces local mock providers for e2e runs. The final native log `build/test-logs/20261120-035551-full.txt` and all five e2e logs with prefix `20261120-035616-e2e-` had clean shutdowns. The runner's intentional setup-error self-check, gateway unit tests (54/54), and contract checks also passed.
- The local launcher served HTML, JavaScript, PCK and WASM with hashes matching the promoted package, and stopped its HTTP server on exit. See the [playtest kit](../qa/Playtest_Chapter1.md) for the build fingerprint.
- The full Chrome run used S → F → tower → Stabilize → free exploration, then checked all six optional events. The [browser QA report](../qa/Real_AI_Browser_QA_20261120.md) records the real dialogue timings, visible decisions, saved progress, presentation findings and hardware measurements.
- The browser run exposed stale dialogue above a new choice and a return line that assumed A-Che was away. The current local package includes both fixes. The new N03 regression failed on the old panel state and passed after the fix, consecutive keyboard choices passed 5/5 real-time runs, and the updated package passed Chrome and Edge smoke checks.

## Remaining work

- [ ] **T20 · Timed human playthroughs.** Start a new game with each class on Standard. Take two investigation routes through the ending, record active play, story reading, confusion and defeats, and exclude side events and AI wait from the mainline time. Compare the results with the ~60-minute target and revise substantive content if needed. The [playtest kit](../qa/Playtest_Chapter1.md) has the timing sheet.
- [ ] **T16–T18 · Narrative and presentation review.** Approve the bilingual `-X-` connecting lines, check the remaining branches in play and rate pacing, combat warnings, music and rain by ear. Confirm the remaining prop-state and tile/weather scope. See [final art integration](../progress/Final_Art_Integration.md#known-gaps).
- [ ] **T20 · Browser and performance acceptance.** Extend the Chrome measurements to the target devices and browser matrix. Check native Chinese IME, restricted/private storage, and Firefox Alt behavior and embedding if included in the supported matrix. Review the observed E-target competition when NPCs and props cluster.
- [ ] **T11 · Real-model failure and latency acceptance.** The local Chrome success path is verified in both languages. Exercise the Chinese wait and timeout experience, cancellation and recovery with the fixed model or controlled failure conditions.
- [ ] **T05/T19 · Public AI and host acceptance.** Check rate limits and budget sharing under the intended public load. Exercise online dialogue, failure fallback and IndexedDB save persistence in the actual embedded page before public release.
- [ ] **T21 · Release evidence and rights.** Reconcile the shipped assets against the licence register, include required notices, record applicable organiser answers, and prepare the final gameplay screenshots, video, creator's notes and WeChat article from the accepted build.

## Environment (audited 2026-11-14)

| Item | Real result |
|---|---|
| OS | Windows 11 Pro 10.0.26300 |
| Godot | `Godot_v4.7.2-stable_win64.exe\` is a **folder**; console exe `--version` → `4.7.2.stable.official.ed1daf0bf`. Folder was found in the Recycle Bin mid-session and restored to the root at the user's request. |
| Renderer | Windowed run: `OpenGL API 3.3.0 NVIDIA 621.14 - Compatibility - NVIDIA GeForce RTX 5060 Laptop GPU` |
| Web export templates | **Not installed** (`%APPDATA%\Godot\export_templates` empty). Official `.tpz` (1,281,349,702 bytes) downloading to `.cache/` with user approval — slow link. |
| Node / npm | v20.19.5 / 11.6.2 |
| Git | 2.50.1; repo initialised on `main` with user approval |
| Python | 3.10.11 (Pillow 10.1.0, jsonschema 4.25.0) |
| Browser | Built-in browser pane available (not yet used — needs a Web export) |

## Tasks (Implementation_Plan.md IDs)

| ID | Status | Evidence / gaps |
|---|---|---|
| T00 | VERIFIED | Audit above; docs extracted from ZIP (integrity test passed, no conflicts) |
| T01 | VERIFIED (desktop) | `game/` Godot 4.7 project, Compatibility, 960×540 canvas_items stretch, 32×32 tiles, input map (J/L conflict resolved: J attack, L journal). Windowed render + 10 screenshots in `build/evidence/visual_02/` (git-ignored). |
| T02 | BLOCKED (prepared) | `game/export_presets.cfg` (Web, single-thread, no extensions, custom shell) and `game/web_shell/shell.html` (feature check, click-to-start for audio policy, progress, `storage.persist()`) written but **not exported/tested** — Web templates still downloading. |
| T03 | VERIFIED (local mock) | `gateway/` Worker: `/v1/status`, `/v1/session`, `/v1/npc/dialogue`; `/v1/npc/decide` and `/summarize` return **501 NOT IMPLEMENTED**. `node --test` 14/14 pass. Not deployed. |
| T04 | VERIFIED (desktop) | Versioned save, sha256 integrity, tmp→verify→rotate backup, corrupt-main→backup recovery, v0→v1 migration, export/import. Web IndexedDB persistence NOT TESTED (needs T02). |
| T05 | PARTIAL | Session HMAC tokens, per-IP session limit, per-session rate limit, in-isolate atomic budget reservation, concurrency cap, Turnstile Siteverify code path (untested against Cloudflare). **Durable Object global budget NOT IMPLEMENTED** (required before any paid provider). |
| T06 | PARTIAL (VERIFIED in tests + windowed run) | Platforming (run, variable jump, coyote, buffer, dodge i-frames). Warrior: 3-hit combo with input queueing, Q block with 0.15 s perfect-parry window (front only) → stagger + rage, 70% guard. Mage: bolt, hold-to-charge piercing bolt with mana. Hurt i-frames, checkpoint respawn. Element aura/reaction rules (melt/overload/shatter) implemented as rules only — no elemental skills yet. |
| T07 | NOT IMPLEMENTED | 6 actives/class, 3 slots, ultimate, passives, library equip, resonance |
| T08 | NOT IMPLEMENTED | Equipment, affixes, smith, loot, death currency drop |
| T09 | PARTIAL | Registry: 6 NPCs (knowledge, share policy, proposed trust values), 10 event templates, claims with secret terms, locations, items. Personas server-side in gateway. Only Ling/Qi have in-world bodies. |
| T10 | VERIFIED | `ProposalValidator` + `NpcDirector`: 14 validator cases, step-wise execution, propagation as `reported_claim` with sender, fail→cancel, idempotent replay. |
| T11 | PARTIAL (VERIFIED against mock over HTTP) | Godot → HTTP → mock gateway → validator → 4-step plan executed → save → reload identical. **Real model NOT connected** (needs user key/authorization). Web build path not tested. |
| T12 | PARTIAL | Rainsleep Town development layout only (placeholder art). Forest/Mine/Tower NOT IMPLEMENTED. |
| T13 | PARTIAL | C01–C04 implemented from the script (en + zh_CN); C04 has confirm/reconsider and locks class. C00, C05 and all F/M/S scenes NOT IMPLEMENTED. |
| T14 | NOT IMPLEMENTED | |
| T15 | PARTIAL | Enemy base state machine (patrol→chase→**telegraph**→attack→punishable recover; parry→stagger), 雨蚀狼 RAIN_WOLF, training dummy at the library. 5 more commons, 2 elites, Boss NOT IMPLEMENTED. Enemy visuals are shapes (placeholder). |
| T16–T21 | NOT IMPLEMENTED | |

## Test runs

| Date | Command | Result |
|---|---|---|
| 2026-11-14 | `godot --headless --path game res://tests/test_runner.tscn` with `EOR_GATEWAY_E2E=1` and mock gateway running | **36 run, 0 failures** (incl. 3 live HTTP end-to-end) |
| 2026-11-14 | `cd gateway && node --test test/` | **14/14 pass** |
| 2026-11-14 | `python -I tools/check_contracts.py --save <real save> --gateway http://127.0.0.1:8787` | **All contract checks passed** (after schema r2) |
| 2026-11-14 | Windowed `res://tests/visual_capture.tscn` | 10 screenshots; found & fixed: bundled font not applied (Chinese would be boxes on Web), choice list overflow, journal duplicate text |
| 2026-11-14 | Full suite after combat (`EOR_GATEWAY_E2E=1`) | **44 run, 0 failures**; gateway 14/14 |
| 2026-11-14 | Windowed capture run 4 (12 shots) | Verified C04 confirm text, HUD bars, combo hit on dummy |

## Defects found and fixed this round

1. Save schema rejected real saves (`UNCHOSEN` class before C04, `metadata`, `event_log`) though `AI_NPC_Contract.md` §2 listed them → schema r2 (logged in contract §8).
2. Registry JSON numbers loaded as floats → NPC inventories `1.0` until a save round-trip → normalised at load.
3. Gateway 8 KB body cap would reject legal CJK requests (~20 KB worst case) → byte-measured 32 KB.
4. UI font: theme does not inherit through `CanvasLayer` → engine fallback font set to the bundled CJK font.
5. Dialogue choice list overflowed the screen → panel grows upward.
6. Warrior 3rd combo hit dropped when pressed during recovery (0.12 s buffer expired) → presses during a swing queue the next hit.
7. Caption/narrator lines showed raw key `SPK_CAPTION` as speaker → nameless.
8. Question text could be cut mid-typewriter when choices appeared → completed before choices.
9. HP/resource bars rendered ~4× too thick (ProgressBar theme minimums) → fixed-size pixel bars.

## Known risks / open items

- Prompt injection can still move trust by at most the per-story-beat AI budget (+5); items/flags/plans are refused. Accepted as bounded; review with real model.
- Engineering filler lines (`C01-X-*`, `*_IDLE_*`, `LING_ASK_CHE`) are not in the script — need writer review.
- Trust initial values / thresholds are proposals (GDD §15).

## Round 3 (2026-11-14) — C05 → Sunken Forest F00–F04 → E_F → back to town

Status changes (supersede the table above where they differ):

| ID | Status | Evidence / gaps |
|---|---|---|
| T07 | PARTIAL (VERIFIED for what this slice uses) | Full roster in `data/skills.json`: 6 actives × 2 classes, ultimate + 2 passives each, resonance rules. Generic executor in `player_combat.gd` (dash, heavy, spin, counter, multi, projectile+charge, area, ring, ticks, chain, starfall). Records found by exploration, learned and slotted (max 3) **only at the library skill desk**. Tested: W_A01, W_A06 (dodge window), M_A01→M_A03 melt + resonance, loadout rules. Other skills implemented but NOT individually tested; ultimates/passives have no in-game source yet. |
| T08 | PARTIAL (VERIFIED in tests) | 4 qualities, per-instance seeded random affixes (class-aware pools), 6 slots, inventory/equip UI (Tab), smith upgrades (grow existing affixes, unlock at +2/+4, never reroll), seeded loot, guaranteed chest, death drop 15 % recoverable (latest drop only). No runes. Smith UI not exercised by the bot. Balance unverified. |
| T12 | PARTIAL | Sunken Forest built (placeholder art): creek bridge, 4-tile pit with repairable bridge or canopy high route, echo glade, collector plateau, rest lamp checkpoint, town↔forest exits. Mine/Tower NOT IMPLEMENTED. |
| T13 | PARTIAL | C01–C05 and F00–F04 implemented from the script (en + zh_CN). Li-present lines are conditional; physical fallback (sign, contacts, panel) never needs Li. C00, M00–M04, S00–S04 NOT IMPLEMENTED. |
| T15 | PARTIAL | + 游离残影 ECHO_REMNANT (fixed-rhythm ground wave). 4 commons + 2 elites + Boss still NOT IMPLEMENTED. |

### Bot playthroughs (scripted controller input through real physics, not a human playtest)

`res://tests/test_playthrough.gd`, run with `--fixed-fps 60`:

| Run | Result | Path |
|---|---|---|
| Warrior, normal trust, AI unreachable | PASS | C01–C05 → forest → wolves → 2 fibers → bridge repair → F02 → chest → 3 contacts → panel → E_F → F04 → back to town → learn W_A06 at library → save → reload identical |
| Mage, normal trust | PASS | same, crossing by canopy high route, returning through the pit's escape steps; learns M_A05 |
| Warrior, **all trust 0, AI disabled** | PASS | rude choices; Li stays at the entrance; E_F still verified from physical evidence; no invented witness memory |

Bot game time for the slice ≈ 1.4 min each (skips reading, no exploration) — this is **not** a playtime measurement; the ≥60 min mainline target remains unmeasured and is not met by the content built so far.

### Defects found and fixed this round

10. Interaction target only updated on area enter/exit → wrong object used when two overlap (Ling/notice board, Qi/library door). Now re-picked each frame.
11. NPC "going ahead" arrived ~47 s after the player → off-screen catch-up speed (on-screen walking unchanged).
12. Journal listed evidence as raw `E_F` and notes under "Requests" → localized evidence + Field notes section.
13. Spellbooks could roll physical attack (and swords elemental attack) → class-aware affix pools.
14. Menu/equipment commits advanced the story beat, which would reset the AI trust budget (farming exploit) → only `story` commits advance it.
15. Gateway E2E under `--fixed-fps` timed out (game-time HTTP timeout) → E2E runs in real time (`tools/run_tests.bat`).
16. Taps could be lost when a key event landed between physics ticks (`is_action_just_pressed` read in `_physics_process`) → press edges captured in `Player._input` and consumed on the next physics step (jump, dodge, interact, attack, skills, ultimate). Verified with real key events (`tests/test_input_keys.gd`).
17. Attack pressed during a skill's busy time was silently dropped → buffered until the skill ends.

## Round 4 (2026-11-14) — Old Mine M00–M04 → E_M, route independence, save compatibility

Independent QA for `0141da6`: [test results and repair handoff](Round_4_Independent_QA.md). Local Chrome/Edge save flows were exercised; test save isolation and the stale mine callback remain open on the baseline.

| ID | Status | Evidence / gaps |
|---|---|---|
| T12 | PARTIAL | + Old Mine (two levels, placeholder art): camp with public tool cabinet + rest lamp, machine room (gear, ore, rockfall hazard), lift shaft (stuck lift, fuse plate, west climbing niche under a grate), side shaft (hole, pocket, breakable boulder, crystal sentinel), lower corridor, raised maintenance platform, inspection room with heavy guard and console. Town exit to the mine. Tower NOT IMPLEMENTED. |
| T13 | PARTIAL | + M00–M04 from the script (zh_CN + en, fixed IDs). Tools from Yan (M00) **or** the public cabinet. M01 lift repair (tools + gear + fuse) **or** side shaft. M02 note recorded as a clue only. M03 requires guard cleared (defeat or console), compare old readings → disconnect inspection circuit → observe reverse flow, in that order. M04 gives 2 ore from Yan's existing stock, once. Archive S00–S04, C00, C20+ NOT IMPLEMENTED. |
| T14 | PARTIAL | `ConvergenceRules`: any two distinct verified of E_F/E_M/E_S commits `GATHER_3` (tested for every pair and single/E_T-only negatives). No tower scene yet. |
| T15 | PARTIAL | + 采掘构装体, 晶核哨兵 (ranged, exposed core ×2 during recovery), 矿坑重装守卫 elite (frontal armour ×0.5 unless broken / from behind / reaction). Now 4 of 6 commons (雨蚀狼, 游离残影, 采掘构装体, 晶核哨兵) and 1 of 2 elites; 苔壳虫, 荆棘藤怪, 森域盘根者 and the Boss NOT IMPLEMENTED. |
| T04 | VERIFIED (desktop) | Additive save upgrade (`SaveCodec.fill_defaults`) + Yan ore id migration; a real save written by the `4f0e540` build loads, resumes in town, can enter the mine, and re-saves (`tests/fixtures/save_forest_milestone_4f0e540.json`). |
| T08 | PARTIAL | Smith UI exercised by the bot: insufficient case (buttons disabled, forced attempt refused with message) and a successful +1 upgrade that grows, not rerolls, the affix. |

Bot playthroughs (`tests/test_playthrough.gd`, scripted, **not human playtests**): Warrior Mine(lift, Yan) → Forest(bridge); Mage Forest(high route) → Mine(side shaft, cabinet, no Yan); Warrior Mine-only with all trust 0, AI disabled, no Yan (cabinet + lift) — all PASS, plus the three forest runs. Bot game time per two-route run ≈ 2.5 min (reads nothing) — not a playtime measurement.

Defects found and fixed this round:
18. Lift-shaft climbing niche exited on the far side of the open shaft, cutting players off from the lift control → niche moved to the west wall under a walk-over grate.
19. Players who dropped into the side shaft landed on a plank enclosed by rock with no way down → drop-through one-way platforms (S/↓ + Space), also shown in the controls line.
20. Cave ceilings: ground lookup returned the ceiling → surface = first solid tile with open air above.
21. Journal: literal line breaks inside two strings (shell heredoc mangling) caused blank-line runs; long journals overflowed the panel and the HUD skill line drew over it → fixed strings, scroll container, journal drawn on top; regression test added.
22. The test runner's first test ran inside `_ready`, so adding nodes to the root failed silently and one assertion was skipped → runner now yields a frame first; full log has 0 `SCRIPT ERROR` lines.
23. `tools/export_web.bat` served the previous build even if export failed → wipes the output, checks exit code and produced files, and refuses to serve on failure (failure path exercised: templates missing → stale file removed, no server).
