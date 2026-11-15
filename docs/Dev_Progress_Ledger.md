# Echoes of Rain — Development Progress Ledger

Factual task ledger. Status vocabulary: **VERIFIED** (implemented and checked by a real run/test listed here) · **IMPLEMENTED-UNVERIFIED** · **PARTIAL** · **NOT IMPLEMENTED** · **BLOCKED** · **FAILED**. A file existing is never a status.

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
