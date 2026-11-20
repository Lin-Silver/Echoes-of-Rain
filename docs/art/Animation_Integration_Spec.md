# Animation Integration Spec — Lian (璃安) & Rain Wolf (雨蚀狼)

> v1 · 2026-11-14 · Baseline commit `2e9cdaf` + forest slice. For Codex (formal assets + isolated test-fitting). All timings below are copied from the **current code constants**; if art needs different timings, change the constant in the listed file in the same commit and re-run the tests — never stretch the art alone, because hit/parry/i-frame windows are simulated in fixed 60 Hz physics independent of the sprite.

## 0. Common rules

| Item | Rule |
|---|---|
| Engine | Godot 4.7, nearest-neighbour filtering, pixel snap on, 960×540 internal canvas |
| Delivery | One **horizontal PNG strip per animation**, transparent background (true alpha, no matte), no padding between frames, every frame the same size |
| Facing | All frames face **right**. The game mirrors for left (`flip_h`). Do not ship left-facing duplicates |
| Foot anchor | The character's feet touch the **bottom pixel row** of the frame, horizontally centred on the frame's centre column. Code places the sprite at `(0, -frame_h/2)` relative to the body origin, which is the feet point |
| Frame rate | Author at the fps listed per animation. Gameplay timing never depends on fps (see §0.1) |
| Files | `game/assets/sprites/<character>/<anim>.png` + `game/assets/sprites/<character>/manifest.json` (format in §3). Placeholder art stays in `game/assets/placeholder/` until the new sheets pass the preview scene |
| Licence | Each file gets a row in `Asset_License_Register.md` (generator/tool, prompt/reference source, edits, hash) before it ships |

### 0.1 Timing contract

Gameplay windows (wind-up, active hitbox, recovery, parry, i-frames, telegraph) are fixed in physics seconds. Animation must make them **readable**, not define them:

- The **hit frame** (the frame where the blade/teeth visibly connect) must be on screen at the **start of the active window** (± 1 frame at the authored fps).
- Wind-up frames must cover the whole wind-up; recovery frames must not show the attack still travelling.
- If an animation ends before its gameplay phase does, hold the last frame. If it is longer, the code cuts it at the phase change.

## 1. Lian (player)

Frame size **48 × 64**. Body collision 18 × 50 from the feet up; hurtbox 16 × 46 (`scenes/player/player.gd`). Sprite offset `(0, -32)`.
Visual invariants (Art guide §1): silver-grey **long** hair, grey-blue eyes, deep navy short cape, old silver pendant, same proportions in every frame and both class variants (sword / spellbook in hand).

| Anim name | Frames | fps | Loop | Gameplay timing it must match | Notes |
|---|---:|---:|:---:|---|---|
| `idle` | 4–6 | 6 | yes | — | Breathing; pendant and hair move slightly |
| `run` | 8 | 12 | yes | run speed 210 px/s → one 8-frame cycle ≈ 140 px (≈ 70 px per step) | Avoid foot sliding at this speed |
| `jump` | 2 | 10 | no | shown while vertical velocity < 0; max rise 112 px, ~0.375 s | Frame 1 take-off, frame 2 rising |
| `fall` | 2 | 10 | yes | shown while velocity > 0 | |
| `land` | 2 | 15 | no | optional, ≤ 0.13 s (must not lock input) | Code currently has no landing lock |
| `dodge` | 4 | 18 | no | duration **0.22 s**; **i-frames first 0.15 s** (`DODGE_TIME`, `DODGE_IFRAMES`) | Frames 1–3 should read as "invulnerable" (blur/low pose); frame 4 recovery |
| `hurt` | 2 | 10 | no | hurt i-frames **0.5 s** (`PlayerCombat.HURT_IFRAMES`); knockback from the hit | Game blinks the sprite during i-frames (planned) |
| `death` | 6 | 10 | no | — | Then respawn at checkpoint |
| `interact` | 2 | 8 | no | — | Optional |

### 1.1 Warrior (sword) — `core/combat_rules.gd` `WARRIOR.combo`

| Anim | Frames | fps | Wind-up | Active (hitbox on) | Recovery | Hit frame | Reach (hitbox w×h, from body centre) |
|---|---:|---:|---|---|---|---|---|
| `attack_1` | 5 | 24 | 0.08 s (frames 1–2) | 0.10 s (frames 3–4) | 0.16 s (hold/last frame) | **frame 3** | 40×30, centre +28 px forward, −28 px up |
| `attack_2` | 5 | 24 | 0.07 s (frames 1–2) | 0.10 s (frames 3–4) | 0.18 s | **frame 3** | 44×30 |
| `attack_3` | 7 | 24 | 0.12 s (frames 1–3) | 0.12 s (frames 4–6) | 0.30 s | **frame 4** | 52×34, heavy knockback |
| `block` | 2 + loop 2 | 12 | press → parry window **0.15 s** | — | release → 0.25 s block cooldown | frame 1 = guard up | Perfect parry only vs. attacks from the front |
| `parry_flash` | 3 | 24 | plays on a successful perfect parry | — | — | — | Effect layer, separate strip |
| `skill_dash` (W_A01/W_A06) | 4 | 24 | 0 | dash 0.15 s, hits along the path | ~0.03 s | frame 2 | W_A01 dash 130 px, W_A06 150 px |
| `skill_heavy` (W_A02/W_A04) | 6 | 20 | **0.25 s** (W_A02) / 0.1 s (W_A04) | instant hit after wind-up | 0.2 s | frame 4 | 60×48 in front |
| `skill_spin` (W_A03, ult W_U01) | 4 | 24 | 0 | hits every 0.12 s (3 hits; ult 6) | — | each loop frame 1 | radius 56 (ult 72) |
| `skill_multi` (W_A05) | 6 | 20 | 0 | 3 hits at 0, 0.15, 0.30 s | — | frames 1, 3, 5 | 64×48 in front |

### 1.2 Mage (spellbook) — `CombatRules.MAGE`, `data/skills.json`

| Anim | Frames | fps | Timing | Release frame | Notes |
|---|---:|---:|---|---|---|
| `cast` (bolt) | 4 | 20 | projectile spawns **on button release**; bolt cooldown 0.28 s | frame 2 | Spawn point +18 px forward, −30 px up |
| `charge` | 2 + loop 4 | 12 | charged when held ≥ **0.45 s** (bolt) / **0.5 s** (M_A01, M_A05); move speed ×0.6 while fully charged | — | Loop must clearly change at full charge (glow) |
| `cast_charged` | 5 | 20 | on release | frame 2 | |
| `skill_area` (M_A02, M_A04, M_U01) | 5 | 16 | M_A02 detonation delay **0.35 s**; M_A04 4 ticks every 0.5 s; M_U01 3 waves 0.2 s apart | frame 3 | Target areas are drawn by the game as coloured rectangles |
| `skill_ring` (M_A03) | 4 | 20 | instant ring, radius 64 | frame 2 | |
| `skill_chain` (M_A06) | 4 | 20 | instant | frame 2 | Lightning VFX separate |

Element readability (Art guide): fire / frost / lightning must differ in **shape and motion**, not only colour.

## 2. Rain Wolf (雨蚀狼) — `scenes/enemies/enemy.gd`, `enemy_types.gd` (`RainWolf`)

Frame size **64 × 40**. Body collision **40 × 26** from the feet up; hurtbox same. Sprite offset `(0, -20)`. Facing right. The telegraph marker (red triangle) is drawn by code at `body_h + 22` px above the feet — keep the head below that line.

| Anim | Frames | fps | Loop | Gameplay timing | Key frame / notes |
|---|---:|---:|:---:|---|---|
| `idle` | 4 | 6 | yes | patrol ±64 px around spawn | |
| `walk` | 6 | 10 | yes | patrol speed 55 px/s | |
| `run` | 6 | 14 | yes | chase speed 88 px/s (1.6×) | |
| `telegraph` | 4 | 9 | no (hold last) | **0.45 s** warning before every attack; no damage during it | Crouch + bared teeth; must read even without the red marker (colour-blind safe) |
| `pounce` | 4 | 12 | no | lunge **380 px/s, 0.35 s**; hitbox **active the whole 0.35 s** (52×26 centred 13 px up) | Frame 1 = take-off (hit possible from here) |
| `recover` | 4 | 6 | no | **0.7 s** punish window (stands still) | Visibly off-balance |
| `stagger` | 3 | 6 | no | **0.9 s** after being perfect-parried; knocked back 160 px/s | Distinct from `recover` |
| `hurt` | 1–2 | 12 | no | white flash 0.12 s (code) | |
| `death` | 5 | 10 | no | code fades out over 0.4 s then frees | |

Damage reference: pounce 14 base (Warrior takes 10 after defence 4). Elemental auras (fire/frost/lightning) should be visible as an overlay on the wolf; frost slow is ×0.6 movement and timers.

## 3. Manifest format (for the loader and the preview scene)

```json
{
  "character": "lian_warrior",
  "frame_size": [48, 64],
  "anchor": "feet_bottom_center",
  "animations": {
    "attack_1": {"file": "attack_1.png", "frames": 5, "fps": 24, "loop": false, "events": {"hit": 3}},
    "idle":     {"file": "idle.png",     "frames": 6, "fps": 6,  "loop": true}
  }
}
```

`events` uses 1-based frame numbers (`hit`, `release`, `telegraph_end`, `takeoff`). The preview scene checks that each strip's width equals `frames × frame_w` and its height equals `frame_h`.

## 4. Isolated test-fitting (no gameplay code changes needed)

1. Put strips + `manifest.json` under `game/assets/sprites/<character>/`.
2. Run (from repo root):
   `Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe --path game res://tests/anim_preview.tscn -- --sprites=res://assets/sprites/<character> --out=<dir>`
3. The preview plays every animation over a 32-px grid with the **collision box (green), hurtbox (blue), the attack hitbox during its active window (red)** and the foot line, then writes one PNG per animation (hit frame) plus a contact sheet into `--out`. It prints `SIZE_MISMATCH` / `MISSING_ANIM` errors for anything malformed.
4. Only after the preview is clean are the sheets wired into `Player` / `Enemy` (separate change, with the playthrough tests re-run).

## 5. Acceptance checklist per delivery

- [ ] Strip sizes exact; transparent background; no anti-aliased halos on the edge pixels.
- [ ] Feet on the bottom row in every frame (no bobbing of the contact point while standing).
- [ ] Hit frame visible at the start of the active window; telegraph readable without colour.
- [ ] Lian's hair length, cape, pendant, eye colour consistent in every frame (`ART-01`).
- [ ] Licence register row added.
