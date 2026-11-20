# Round 5 Progress Record (2026-11-15)

Commits on the existing branch (no new branch, nothing pushed or published):
`ff16878` (R5-01..R5-09 fixes), `8d0ea45` (title-screen Esc + browser check tool), `d6b262d` (S00–S04, C00, C20, C21).
Everything below is **scripted automation** (Godot bot, Playwright driving real Chrome/Edge binaries headless). No human playtest happened this round.

## Status by task

| Task | Status | Notes |
|---|---|---|
| R5-01..R5-09 fixes | Implemented, regression-tested | See `ff16878`; title-screen Esc added in `8d0ea45` (test `test_r5_09_title_escape_closes_settings`). |
| S00 archive / missing leaf | Implemented, bot-tested | Ledger + loan register; never grants E_S. |
| S01 three public records → E_S | Implemented, bot-tested | Rubbing (gallery, needs the rolling ladder), duty log (records cage, call number from the register), maintenance summary; the player must pick the supported conclusion at the collation desk. Works without Qi, at low trust, with AI off. |
| S02 Gu | Implemented, bot-tested | Gu spawns in town. Confession only if knows + share policy + verified evidence; accusation lowers trust; refusal never blocks E_S/tower. F/M-first identification lines. |
| S03 Qi–Gu argument | Implemented, bot-tested | Needs both NPCs actually present; extra line only if Qi really holds Gu's claim (witnessed/propagated). |
| S04 Ling's rainy night | **Partial**, bot-tested | Invitation after the first verified evidence of any route (Ling walks to the library); stay/decline; one pre-tower fallback; committed once; AI-offline fixed scene. **Free-text answer (intent classification) not implemented** — four fixed choices only. |
| C00 dream | Implemented, bot-tested | New games start in the dream (play or skip); DREAM_0 once; old saves continue where they were. |
| C20 linkage | Implemented, bot-tested | Player pairs two verified classes; own flag `C20_LINKED` (GATHER_3 untouched), no reward; public route map when Qi is absent; third route stays open. |
| C21 tower forecourt | Implemented, bot-tested | Real area from the tower road; fixed node registered, travel stays locked; maintenance marks vs. evidence; scaffold path to the hatch; the hatch states the interior is not built. |
| C22–C24 | **NOT IMPLEMENTED** | Tower interior, E_T decoding, maintenance bay, rescue. |
| Boss, endings, epilogue | **NOT IMPLEMENTED** | |
| ≥60 min mainline | **NOT MEASURED** | Bot frame counts are not play time. |

## Commands and results (this round, final state `d6b262d`)

| Command | Result | Log |
|---|---|---|
| `godot --headless --fixed-fps 60 --path game res://tests/test_runner.tscn` | 91 run, 88 passed, 0 failed, 3 skipped (HTTP trio), 0 engine/script errors, exit 0 | `build/r5-evidence/logs/test_log_godot_full.txt` |
| same, `EOR_GATEWAY_E2E=1 -- --filter=test_ai_integration` (real time, local mock gateway on 127.0.0.1:8787) | 3/3 passed | `build/r5-evidence/logs/test_log_godot_ai_e2e_realtime.txt` |
| `node --test test/` (gateway) | 14/14 | `build/r5-evidence/logs/test_log_gateway.txt` |
| `python -I tools/check_contracts.py` | all passed | `build/r5-evidence/logs/check_contracts.txt` |
| `python -I tools/check_test_isolation.py` | official slot/backup/settings hashes unchanged after full, filtered, HTTP and visual runs | `build/r5-evidence/logs/check_test_isolation.txt` |
| `python -I tools/web_browser_check.py --build build/r5-web-d6b262d --out build/r5-evidence/web-d6b262d --browser chrome` / `edge` | 26/26 each | `build/r5-evidence/web-d6b262d/{chrome,edge}/results.json` |
| `godot --path game res://tests/visual_archive.tscn -- --out=...` | 32 real screenshots | `build/r5-evidence/visual_archive/` |

Six two-route orders, real bot control, no injected E_S/GATHER_3 (`test_playthrough.gd`):
M→F (Warrior, Yan, lift, S04 via fallback), F→M (Mage, cabinet, side shaft, S04 practical), F→S (Warrior, Qi present, Gu confesses), S→F (Mage, S04 declined then fallback accepted), M→S (Warrior, low trust, AI off, quest tracker off, Qi absent, Gu refuses, S04 skipped), S→M (Mage, Gu accused/refuses, S04 skipped twice). Each continues to the tower forecourt and ends with save → reload → identical state.

## Web build

- Source `d6b262d`; templates from the official `Godot_v4.7.2-stable_export_templates.tpz`, SHA-512 `ca4d71c4…` matching the official SHA512-SUMS; installed **only** into project-internal `build/r5-official-appdata` (nothing installed globally). Its `web_nothreads_release.zip` is byte-identical to the QA template (SHA-256 `d3ee2f08…`).
- `index.pck` SHA-256 `61ff5615…`, `index.wasm` `fc74679e…`; full list and preset in `build/r5-evidence/web-d6b262d/BUILD_INFO.txt`. Chrome 157.0.8103.78, Edge 157.0.4341.60, isolated new profiles.
- Browser checks: launcher, Chinese via settings, Esc closes settings, keyboard focus to New Game, C00 skip by keyboard (DREAM_0 once), Esc twice resumes, keyboard movement, manual save + page refresh + Continue, three rejected imports (bad v0, bad JSON, tampered hash) leave the game unchanged, legacy import via the game's own file input, browser reopen + Continue, gateway reachable from 127.0.0.1:8060 and refused by CORS from :8061, gateway unreachable (network-level refusal) still plays and saves, real-route save → archive (Qi present) → tower forecourt (C21 committed, travel locked), no page or script errors.
- The route save is produced by a real bot route: `res://tests/make_route_fixture.tscn` → `build/r5-evidence/web-fixture/route_forest_archive_warrior.json`.

## Not tested / limits

- Human real-time play, timed ≥60 min mainline: NOT TESTED.
- Window blur / focus loss in the browser: NOT TESTED. ModelScope Static hosting: NOT TESTED. Real model provider: not used (mock only).
- `tools/export_web.bat` still expects templates under the global `%APPDATA%`; they were not installed globally this round, so that script would stop with "EXPORT FAILED" until the user installs them (`python -I tools/install_web_templates.py .cache/templates.tpz .cache/templates.sha512`).
- The mock gateway on 127.0.0.1:8787 was an already running process (not restarted this round; gateway source unchanged).
- AI-driven propagation into S03 (Qi receiving claims through an NPC plan) is supported by the condition but has no dedicated test.

## Design proposals needing review

- Gu's disclosure `min_trust` lowered 60 → 40 (registry values are proposed balance) so a respectful approach with evidence can reach it offline; accusation cannot.
- All `-X-` lines, archive mechanisms (ladder, call-number lock, collation choice), echo remnants in the archive stacks, tower scaffold/hatch, S04 invitation flow: engineering proposals pending writer review.
- Journal shows Gu's testimony as "Gu says: Gu took part in…" (wording could be smoothed).

## Art requests (placeholders in use, ART-TMP-001)

Archive interior (reading room, deep stacks, gallery, rolling ladder, records cage, collation desk, stele rubbing, duty log lectern); Gu sprite/portrait; tower forecourt (outer gate, maintenance marks, collapsed scaffold, hatch, fixed node pillar); C00 record room, child Lian silhouette, round instrument, pendant close-up; library night (lamp, wet ink sheet, eaves bell).
