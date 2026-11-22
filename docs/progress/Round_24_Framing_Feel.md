# Round 24 · Framing, HUD during scenes, hit feel

Date: 2026-11-21. Follows the review [Game_Review_20261121_zh.md](../qa/Game_Review_20261121_zh.md). The user chose its first P0 group: camera framing, HUD overlap, the view during dialogue, system notices during scenes, hitstop and screen shake, and hit stagger.

## What was done

| Problem (review) | Cause found | Change |
|---|---|---|
| Ground line about 80% down the screen, upper ~60% empty sky, characters under the action bar | 18-row areas (576 px) with a 540 px view: `limit_bottom` = map bottom put Lian's feet at 76–82% of the height, below `Hud.BAR_Y` | The camera is lifted (`CAMERA_LIFT` −88) and may show `VIEW_PAD_ROWS` (6) rows below the map, painted as more ground fill (never walkable). Feet now sit at 60–70% in town, archive, forest, tower, tower inner and core. The fill layer fades toward the bottom and top screen edges (small canvas shader), so the extra ground recedes. The town's per-area `camera_floor_row` / `near_bottom_row` overrides were removed. |
| Characters covered by the dialogue box | Same framing | With the feet at about 65%, speakers stand above the box (top at 370 px of 540). |
| Half-transparent foreground read as ghosting | Near strip at partial alpha across the action | The near strip is opaque, slightly darker, and stands in the ground band below the walking line (its top just reaches it). |
| Open pits and the gap under the forest bridge showed a flat navy block | Background art ends at the walking line; nothing behind open cells below it | A dim earth back wall (`PitBackArt`, z −6) fills open cells below the lowest walking line. |
| The view ran past the end of the map (core arena right wall and repeating background) | The 56 px look-ahead is a camera `offset`, which the camera limits do not hold | Look-ahead clamped so the view stays inside 0..map width; a one-screen arena gets none. |
| HUD and system notices over story scenes ("checkpoint recorded / fixed node registered" during the arrival narration; "class not chosen") | Notices raised just before or during a scene; area line printed the class placeholder | While the dialogue box is open, the controls line, prompt, menu bar and skill bar are hidden; notices raised during the scene wait and show (one chime) when it ends; notices already on screen when a scene starts step aside and come back after it. Before a class is chosen the area line shows only the place. |
| No hit weight | No hitstop, shake or time scaling in the code | `CombatFeel` (new): hitstop counted in physics frames at `Engine.time_scale` 0.05 (light 2, normal 3, heavy/kill/parry 5, Lian hurt 6), deterministic camera shake on heavy blows, kills, parries, Lian taking damage, Boss slam/echo/crystal strikes and phase changes. Shake follows a new Settings toggle (镜头震动 / Screen shake, default on); hitstop always plays. |
| Ordinary blows did not interrupt enemies | Knock-back overwritten each frame, no hurt state | Enemies have a short `hurt` state (`flinch_time` 0.2 s). Light enemies flinch while idle or closing in; a wind-up breaks only once its `poise` is spent (wolf 20, echo remnant 18, crystal sentinel 16, reset at each new wind-up); recovery windows are never shortened. Super armour (no flinch): mining construct, heavy guard, forest rootbinder, breakable rock, the Warden. The moss shell flinches only when struck from behind its shell. |

Found in passing and fixed: `TrainingDummy`'s colour assignment sat after a `return` and never ran (`enemy_types.gd`).

## Verification (commands actually run)

| Check | Result |
|---|---|
| `sh tools/run_tests.sh round24` | 12/12 (`tests/test_round24_feel.gd`, new): feet 60–70% in six areas and above the bar and box; margin rows painted; pit back wall; look-ahead inside the map at both ends of the core and town; near strip opaque and below the walking line; HUD hidden and notices held/returned; area line without class; hitstop frame count; blows/hurts reach the feel, shake follows the setting; flinch, poise, armour, moss shell. Log `build/test-logs/20261121-223520-round24.txt`. |
| `sh tools/run_tests.sh` (native full) | 379 run, 358 passed, 0 failed, 21 skipped (the usual gateway/real-model skips); scripted playthrough 10/10 inside it; 0 `SCRIPT ERROR`. Log `build/test-logs/20261121-224312-full.txt`. The run before it had one failure, `test_r8_03_captions_queue_and_stay_readable`: four 3.2 s captions queue there and the last one already appeared about 5 frames before the end of the 14 s window, so the heavy blow's 5-frame hitstop pushed it out (confirmed by switching hitstop off: pass with the same timeline). The window is now 15 s; the assertions are unchanged. |
| Web export (`--export-release Web` through `tools/godot_isolated.sh`) | `build/web-r24`, PCK SHA-256 `b37d43cf55bb6866ec1edf7a4104e2b0dbdec9fb68a38a857df004236f739f37`. In the browser pane: loader, title menu, Settings shows the new Screen shake toggle, New Game reaches the prologue with the walking line about two thirds down, above the dialogue box, bottom HUD hidden. The pane was hidden (background-throttled), so real-time play there is **NOT TESTED**. Not promoted to `build/playtest-web`. |
| Windowed native capture `tests/feel_shots.tscn` (new) | Before/after sets in `build/feel-shots/before` and `build/feel-shots/after5`: arrival narration (no notices over it), town street, Ling's line over the street, archive, forest, mine, tower forecourt, core arena. |

**NOT TESTED:** how the hitstop, shake and flinch timings feel in human hands (screenshots cannot show them); real-time Web play of this build; target-device frame timing with `Engine.time_scale` changes.

Still open from the review's visual list: edge and corner tiles are still not placed (only the fill pattern), one-screen areas show their bounding wall column as a plain dark band at each side, the 2× background vs 1× tile/sprite density mismatch, prop scale/saturation and the Boss silhouette.

## Changed files

`game/scenes/world/world.gd`, `game/scenes/areas/area.gd`, `game/scenes/ui/hud.gd`, `game/scenes/ui/settings_menu.gd`, `game/autoload/settings.gd`, `game/scenes/combat/combat_feel.gd` (new), `game/scenes/player/player_combat.gd`, `game/scenes/enemies/{enemy,enemy_types,warden_boss}.gd`, `game/data/world/areas/town.json`, `game/data/i18n/ui.json`, `game/tests/test_round24_feel.gd` (new), `game/tests/test_round8_regressions.gd` (caption window), `game/tests/feel_shots.gd/.tscn` (new), `docs/qa/Game_Review_20261121_zh.md` (new), this report.

## Follow-up: browser playthrough (2026-11-22)

The whole chapter was played in the browser against this build; the findings and the 12 fixes made from them are in [Browser_Playthrough_20261121_zh.md](../qa/Browser_Playthrough_20261121_zh.md). One regression from this round was found there and fixed: the opaque near strip stood in front of Lian on the town's mine-head steps; it now fades to 30% while her feet are below its top.
