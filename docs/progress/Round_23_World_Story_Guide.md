# Round 23 · Story setup, world layout, AI world lore, spell walls, guidance

Date: 2026-11-20. User requests: the chapter gives no background and feels like a string of errands; put the world background into the AI system prompt (different knowledge, same persona); spells should burst on walls; the area links feel awkward (mine reached by a passage dug down in town, the forest beyond a village gate on the town's right with a "go to the forest?" prompt, the final challenge at the forest's far end); prettier map and character markers; a glowing trail on the ground toward the objective.

## What was done

| Request | Result |
|---|---|
| Story pacing and background | Opening reordered as motive → world → witnessed anomaly → why Lian → why two kinds of evidence. New/changed lines in `c00_dream.json` (inked bell on Lian's map), `c01_c03_town_arrival.json` (town, rain belt, the bell's folk saying, sealing notice; Ling's role and A-Che's trade; the half-toll anomaly now happens in front of Lian during C02; Qi's briefing: two weeks of lapses, "rain can't steal paper", why an outsider, the "bell net", where each site is, the seal and its two-record rule), `c04_class_choice.json` (why Yan arms her; where everything is), S04 invitation with a reason, Lian's own thread at F02 and C22, C20 lines for the forest fence. Old saves that never saw C05 still get it at their first exit. Story bible §0.1 and a revision box in the full script record the changes; all new lines await writer review. |
| AI world lore | New prompt versions `zh-v8` / `en-v8` (default for SenseNova and Z.ai): v7 plus a shared world brief (`WORLD_ZH`/`WORLD_EN`, common knowledge only), one rule to speak inside the world and keep the same personality whatever the NPC knows, and each NPC's own life (`LIFE`). Gu's life holds no secret; specific knowledge still comes only from the per-turn blocks. A heavy request stays under the 3000-token input cap (typical ≈2000). |
| Spells and walls | Bolts never stopped at walls (probe: x 2466→2712 through a wall at 2560). Projectiles now ask the tile map each step and burst at the wall; enemy shots get an impact ring; area spells (fire burst, frost field, starfall) land on Lian's side of the first wall. |
| Area links | Town: the old tower hill is replaced by an open mine head dug five tiles down (stepped both sides), the mine portal at the bottom (`to_mine`), NPCs crossing on a back trestle; the east village gate at the right end (`to_forest`). Forest: extended to a far end with the sealed tower-road fence (`tower_road`); the tower's west exit leads back into the forest. Ways on show a floating "Go to …?" banner when Lian walks up. The S04 fallback offer moved to the east gate (Lian is still in town). Built pieces are drawn from data (`area_structure.gd`). |
| Guidance, map, markers | `GuideRules` (pure) names the objective; the world turns it into a point here or the door toward it. `GuideTrail` lays glowing motes on the ground toward it (follows steps, stops at cliffs) and a beacon at the target; follows the quest-tracker setting. The objective NPC gets a bobbing marker; every main NPC a nameplate when Lian is near, in their own colour. Map: route graph of visited areas as the tabs (objective area starred), shaded terrain per area, people as coloured badges, Lian as a facing arrow, a gold star on the objective. |

## Verification (commands actually run)

| Check | Result |
|---|---|
| `sh tools/run_tests.sh` (native full) | 367 run, 346 passed, 0 failed, 21 skipped (same e2e/network skips as before). Log `build/test-logs/20261120-180907-full.txt`. |
| `sh tools/run_tests.sh test_playthrough` | 10/10, including all six two-route orders through the new east gate → forest → tower road. |
| New tests `test_round23_spell_walls.gd`, `test_round23_world.gd` | 2/2 and 6/6. |
| `gateway` `npm test` | 55/55 (new zh-v8/en-v8 test). |
| Windowed native capture `tests/r23_shots.tscn` | Screens in `build/evidence/r23-shots/`: trail to Ling, mine head, portal banner, east gate banner, map, forest fence. |
| Web export | `build/web-r23` (promoted to `build/playtest-web`, PCK SHA-256 `14ed2531…0fec`). In the browser pane: loads, menu, new game, prologue lines, Continue from IndexedDB. The pane ran in the background at 1 fps, so real-time play there is **NOT TESTED**. |

Not done: real-model replies with zh-v8/en-v8 (no upstream call made this round); human playtest of the new opening and timing; writer approval of the new lines.

## Changed files

`game/scenes/areas/area.gd`, `game/scenes/areas/area_structure.gd` (new), `game/scenes/combat/projectile.gd`, `game/scenes/player/player_combat.gd`, `game/scenes/npc/npc.gd`, `game/scenes/world/world.gd`, `game/scenes/world/guide_trail.gd` (new), `game/core/guide_rules.gd` (new), `game/core/npc_routes.gd`, `game/scenes/ui/map_screen.gd`, `game/data/world/areas/{town,forest,tower}.json`, `game/data/dialogue/*.json` (7 files), `game/data/i18n/ui.json`, `gateway/src/{knowledge,prompts,prompts_en,openai_provider}.js`, `gateway/test/providers.test.mjs`, tests (`playthrough_bot.gd`, `test_playthrough.gd`, `t07_route_case.gd`, and five others updated for the layout; two new), `docs/story/*`, `docs/qa/Playtest_Chapter1.md`, this report.
