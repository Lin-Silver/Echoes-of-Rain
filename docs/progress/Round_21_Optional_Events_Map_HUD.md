# Round 21 · Optional events N01–N06, explored map, action bar, fixed difficulty

Date: 2026-11-19/20. User request: fill the gameplay gaps found by the completion audit (verification and release are out of scope for this round).

## What was done

| Request | Result |
|---|---|
| 1. N01–N06 optional character events | Implemented as data (`game/data/dialogue/n01_n06_optional.json`) plus routing in `world.gd` (`optional_event()`). The 16 fixed lines `[N0x-0y]` are word for word from `docs/story/Chapter_01_Full_Script.md` (a test compares them). Lines with `-X-` are engineering text (offers, choices, captions, connecting lines) **pending writer review**. |
| 2. Difficulty | Fixed at Standard: `difficulty` is in `Settings.FIXED_KEYS` (never read from or written to `settings.cfg`); no settings row. |
| 3. Map | Explored-area map on M (and the bar button): `game/scenes/ui/map_screen.gd`. Drawn from each area's own tile map; only terrain the camera has shown is drawn (4×4-tile chunks saved in `world.explored`); entrances, checkpoints, travel nodes, people and Lian appear only where seen. Left/Right or A/D switch between visited areas; M/Esc closes; the game pauses while it is open. No new art is needed; an optional frame and icons can be added later (change order `docs/prompts/Codex_Art_Order_Map_HUD.md`). |
| 4. Shortcuts under icons, Alt for the pointer | HUD action bar: four skill slots (existing slot and skill-icon art) and Bag/Log/Map/Menu buttons, with the key under each (1 2 3 4 · Tab L M Esc). The pointer is hidden during free play and shown while Alt is held, or while any menu, dialogue or pause screen is up. Alt+click works the buttons and never attacks; a plain click still attacks. No key remapping (as requested). |

### The six events

| Event | Trigger | Where | Choices and consequences |
|---|---|---|---|
| N01 Ling's second notebook | after the library night (S04) | blank testimony book on the square → Ling | help sort two accounts by source (quiz) or let her do it; trust, memory, journal note |
| N02 Qi's two notices | E_S | Qi (or the library door with Qi beside it) | annotated heading, or a scare headline that Qi crosses out; the notice board then shows the notice and a resident's reaction; the notice is public knowledge |
| N03 the apprentice's toolbox | E_M or A-Che rescued | A-Che's cabinet by the smithy → Yan | put it back or ask Yan to keep it; Yan's preset reward (3 ore), trust, memory |
| N04 Li's letter to Gu | E_F | Li → (optional) Qi checks it → Gu | Gu answers the sourced parts; the letter never forces Gu's confession |
| N05 Gu's blank repair form | after S02 with Gu's confession, or after the battle (Gu then volunteers it) | Gu → (optional) Qi | file it with Qi, keep it technical, or refuse to hide it (Gu posts it himself, public) |
| N06 A-Che's next departure | after the resolution and the reunion | A-Che walks to the smithy for real → Yan | Lian adds who knows his route or a latest return time; both remember |

Every offer has an "another time" answer that falls through to the ordinary talk. Story beats (endings reactions, C30 lines, S02, M00/M04) still come first. None is needed to finish the chapter (tested). AI knowledge: each new flag has an explicit source in `registry.json` `event_knowledge` and a prompt text in both languages (`gateway/src/knowledge.js`, `prompts_en.js`); a gateway test now requires text for every knowable event.

## Also fixed

- Journal said "Nothing recorded yet." when it held only notes or evidence, and ran it into the next heading (visible once N notes existed).
- Library door: Qi's offers were missed when E picked the door next to her.
- Alt released while the game had no focus (Alt+Tab, a click outside the game) left the pointer out and clicks not attacking until Alt was pressed again (found in the browser). `InputConfig.release_held_keys()` now forgets held keys on focus loss (desktop notifications; on the Web also the window and canvas `blur` events).

## Changed files

`game/data/dialogue/n01_n06_optional.json` (new), `game/scenes/ui/map_screen.gd` (new), `game/scenes/world/world.gd`, `game/scenes/ui/hud.gd`, `game/scenes/areas/area.gd`, `game/scenes/player/player.gd`, `game/scenes/player/player_combat.gd`, `game/scenes/world/pause_input.gd`, `game/autoload/settings.gd`, `game/autoload/input_config.gd`, `game/core/state_ops.gd` (`clear_hint` op), `game/core/save_codec.gd` (`world.explored`), `contracts/local_save.schema.json` (`explored`, optional), `game/data/world/areas/town.json` (book, cabinet), `game/data/world/registry.json` (knowledge sources), `game/data/i18n/ui.json`, `gateway/src/knowledge.js`, `gateway/src/prompts_en.js`, `gateway/test/registry_sync.test.mjs`, tests `game/tests/test_round21_optional_events.gd`, `game/tests/test_round21_map_hud.gd`, docs `docs/prompts/Codex_Art_Order_Map_HUD.md`, this report.

## Verification (commands actually run)

| Check | Result |
|---|---|
| `sh tools/run_tests.sh` (full native suite) | 354 run, 333 passed, 0 failed, 21 skipped (the same 21 skips as before; 23 new tests) |
| `sh tools/run_tests.sh --e2e` (mock gateways) | 12/12 |
| `npm test` in `gateway/` | 54/54 |
| `python tools/check_contracts.py` | all passed |
| Web export + scripted headless Chrome (Playwright, project helpers), English and Chinese | 14/14 each: pointer hidden in play and shown with Alt (canvas CSS cursor), Alt+click on the Map button opens the map and pauses, M and Esc close it, N01 and N02 played with the keyboard, journal note, no page errors. Screenshots: `build/round21-maphud/shots-en/`, `shots-zh/` (not committed). |

| Real windowed Chrome and Edge with **OS-level key presses** (Windows `keybd_event`, sent only while the game window was in front) | 9/9 each: Alt held shows the pointer, release hides it; after Alt taps the game keeps keyboard focus (no browser menu) and M still opens the map; Alt released while focus was away does not leave the pointer out |
| Missed Alt release, headless Chrome and Edge | 4/4 each (failed 3/4 before the fix) |

N03–N06 were played in the real World by the scripted bot (native), not in the browser. All of this is scripted automation, **not a human playtest**.

## Known limits and open items

- `-X-` lines need the writer's review.
- Alt in Firefox was not tested (Chrome and Edge only). Godot's Web runtime cancels the browser default for every key while the game has focus, which is why Chrome and Edge keep focus.
- The town map is wide and low (110×17 tiles), so it is drawn small; readable, but a dedicated frame and icons (change order above) would polish it.
- Pre-existing, not from this round: `tools/check_keyboard_choices.py` now fails 0/5 only because of an engine "8 resources still in use at exit" error; `--verbose` shows they are audio streams held by the `Audio` autoload (Round 18 audio). The keyboard flow itself still reaches its success marker.

## Art change order R21 (Codex, reviewed 2026-11-20)

Delivered `ui/menus/map.png` + `map.json` and `ui/icons/hud/{inventory,journal,map,pause}.png` (report `docs/art/Art_Delivery_Report_R21_Map_HUD.md`). Review: sizes, RGBA, 0/255 alpha, transparent icon backgrounds, 20 px nine-patch margins and all six SHA-256 values in the license register match. In the Web export (headless Chrome, English and Chinese, 14/14 each) the frame stretches to the map panel without distortion and the terrain, names and legend stay readable; the four icons are legible at their in-game size and sit well with the skill slots. One deviation from the order: the icons have no 1 px dark outline; on the dark buttons they still read clearly, so it was accepted without a change order.

