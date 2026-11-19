# Round 19 Art Integration Record (2026-11-19)

Basis: the user approved Lian's redraw (hero A, cleaned in `1e942bc`) and asked to start writing the art into the game. Codex's batch 2 (`1c8a110`: enemies, Warden, skill effects) was reviewed in the same pass.

Not pushed, not published, no branch. Another session was reorganising `docs/` while this work ran: about 50 files were moved into `docs/art`, `docs/design` and similar folders, and that session also edited `CLAUDE.md`, `AGENTS.md`, two regression tests, `tools/audio/license_rows.py` and some manifests. Those changes are its own. They are left staged or modified as it left them, and none of them is in these commits (they were made with a separate index).

## Review before wiring

- **Lian cleanup (`1e942bc`).**
  - Isolated pixels are 0.33% overall, with the worst frame at 1.10% (was 19%).
  - No frame touches its edge.
  - The warrior's tunic now uses the mage's grey ramp, and the orange crown glow is gone.
  - All 34 strips keep their frame counts, fps and events.
- **Register.** Every tracked art file's latest row in the license register matches its SHA-256.
- **Batch 2.** 15 enemy, dummy, boulder and Warden sets and 10 skill-effect sets load and slice without errors. Codex reported a leftover check-script failure on four `skill_spin` frames (an opaque pixel at (48,127)). It was already present in the approved strip, the feet do touch the ground, and it has no effect in game.

## What is in the game now (`6415026`)

| Area | What changed |
|---|---|
| Loader | `game/scenes/common/art_sprites.gd`: any manifest → Godot animations on the source grid, drawn at 1 / density, feet on the origin; additive VFX strips. Missing art → the old placeholder stays. |
| Lian | **Sets:** warrior and mage; the warrior set is used before a class is chosen. **Strips:** idle, run, jump, fall, land, dodge, hurt, death, interact, the three swings (for their whole wind-up/active/recover window), block then block_hold, the warrior skills, and cast, cast_charged, charge then charge_hold, skill_area, skill_ring and skill_chain. **VFX:** each animation's VFX from the manifest, mirrored with her facing, including variants (long dash, ultimate spin, frost area, starfall's three waves 0.2 s apart). The placeholder swing is hidden under the art. |
| Enemies | **Common map:** idle/walk/run, telegraph, attack, recover, stagger, hurt, death. **Per kind:** wolf → `pounce`; rootbinder → `telegraph_sweep|grasp` and `sweep|grasp`; moss shell faces its shell; heavy guard shows `guard` on a blocked front hit; dummy → `hit`. Hits flash the art. **Boulders:** small, medium or tall by footprint, and intact → cracked → broken. |
| Warden | The composited set per phase (`phase_1..3`), switched when the phase changes. It faces Lian. Each attack has its own warning and strike strips; exposed, transition, stagger and dead have theirs. |
| Portraits | Lian (including inner monologue), Ling, Qi, Yan, Li, Gu and A-Che, in a 128 px slot inside the dialogue panel (256 px source, exact 2×). Shown only when the speaker has one; neutral expression for now. |
| Town | Far and mid backgrounds from art (`town_far.png`, `town_mid.png`). Their bottom edge sits on the street line, so the house fronts stand on the street. |
| Repository | 302 Godot `.import` files for the delivered art are committed. The 158 preview images force-added under `build/` in `e4974b4` are untracked; they stay on disk. |

## Verification (all actually run)

- **Native suite:** `sh tools/run_tests.sh` gives 317 run, 296 passed, 0 failed, 21 skipped. Before this round it was 310 / 289 / 0 / 21; +7 is `test_art_integration`.
- **`test_art_integration` (7):**
  - loader cell size, scale and anchor, and placeholder fallback;
  - warrior swing strip with its slash, block and block_hold, ultimate VFX variant, dodge, facing;
  - mage charge, charge_hold, charged cast, and the class switch swapping the set;
  - all 9 enemy kinds drawn with art;
  - wolf warning and pounce; rootbinder grasp warning and sweep;
  - boulder tall/intact/cracked;
  - Warden phase sets and attack strips;
  - portraits for 8 speaker ids and none for captions.
- **In-game captures** (`tests/art_shots.tscn`, windowed, isolated; `build/art-review/shots/`, local):
  - town idle;
  - Ling portrait in dialogue;
  - forest swing, wolf warning and rootbinder;
  - heavy strike;
  - mine mage fire area, guard and construct;
  - frost ring;
  - Warden slam warning and phase 3 exposed.
- **Web build:** `build/r19-web-6415026`, PCK SHA-256 `405ad4d59f06427012887205de7a4a1eae4cdefc74fbc8c607ddcac50b63283d`, 19.5 MB.

  | Check | Chrome 157 | Edge 157 |
  |---|---|---|
  | Audio check (also loads a town save) | 12/12 | 12/12 |
  | Dialogue | 46/46 | not run |
  | Mock AI loop | 24/24 | not run |

  Screenshot: `build/r19-evidence/web/audio/chrome/02-town.png`.
- **Not run this round:** the epilogue browser suite, Edge dialogue and AI loop, and a full timed playthrough. **Human playtest with the art: NOT TESTED.**

## Known gaps (the art is not delivered yet, or is a follow-up)

- **Town buildings and props** (library, smithy and other fronts) are still flat placeholder boxes, and they clash with the new backdrop. This is the most visible gap.
- **NPCs** (Ling, Qi, Yan, Li, Gu, A-Che, townsfolk) are still placeholders.
- **Ground tiles:** the town tileset exists but isn't mapped onto the area tile codes yet. Other areas have no tiles or backgrounds yet.
- **Unarmed Lian:** before choosing a class, Lian holds the warrior's sword. An unarmed set should be requested.
- **Portrait expressions:** always neutral; lines carry no mood tags yet.
- **The Warden's separate layers** (`rear_arm`, `body`, `core`, `fore_arm`) are not used; the composited strips are.
