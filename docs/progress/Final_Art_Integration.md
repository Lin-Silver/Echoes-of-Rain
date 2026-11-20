# Final Art Integration Record (2026-11-19)

Basis: Codex's final art batch (`3ab1bed`, `14ffeda`, `5a6e48d`, `c1311f3`), its first maintenance pass, and the user's "Commit and wire".

**Not pushed or published, no branch.** Other sessions were working in the same checkout while this ran:

- a documentation reorganisation, 44 renames still staged;
- AI gateway and eval work: uncommitted `gateway/` and `game/tests/ai_*` files, and the Round 20 commits.

None of their changes is in these commits. Every commit here was made with a separate index containing only this work's files.

## Commits

| Commit | Content |
|---|---|
| `96ef77c` | Codex's maintenance fixes (24 PNGs plus 6 report and license files), committed for it: Lian's fixed look on both covers and the pendant cutscene, the Warden cutscene redrawn to match the game sprite, NPC faces, A-Che's weak idle, effect shading |
| `e62d932` | All delivered art wired into the game |
| (this record) | Title notice text no longer says "placeholder art" |

## What is wired (`e62d932`)

**Loader (`ArtSprites`).** One loader now also builds props, effects and interface art:

- props and buildings, as a body plus an optional additive glow, with a state picked by name;
- one-shot or looping effects, centre-anchored;
- 9-slice panels and icons at true size (the 2× art is halved with nearest-neighbour).

**Characters:**

- the six NPCs: idle, walk, and talk while they are the speaker;
- A-Che's weak idle until the `CHE_ARRIVED_TOWN` flag;
- three townsfolk looks, used in turn;
- unarmed Lian until a class is chosen;
- the child silhouette in the dream. It only has an idle strip, so it glides when moving, as a memory figure.

**Props and buildings.** Every placeholder prop or building name maps to its art: decor, interactables, chests, pickups and the lift.

- Chests open once looted.
- Travel pillars light once activated.
- Checkpoints get a post that lights once used. Checkpoints had no visual before.

**Tiles.**

- **All 8 areas:** a visual-only layer paints the tile art; the collision layer is unchanged and hidden.
- **Tile choice:** each cell's role comes from its solid neighbours (top left/middle/right/isolated, sides, underside, fill, planks).
- **Fill:** fill, side and underside tiles are drawn darker than the walkable surface.
- **Not used yet:** corner, wall and inset tiles.

**Backgrounds:**

- far and mid layers for all 8 areas, with their bottom edge on the street line;
- foregrounds for town, forest and mine at 50% opacity;
- a fog band in the rainy outdoor areas.

The busy far layers are hazed toward their own average colour, in proportion to their measured contrast, so the calm town is untouched. Busy mid layers are dimmed slightly, by the same measure.

**Effects:**

- hit sparks by material (normal, heavy, stone, metal);
- element reactions, and auras that stay on enemies while the element clings;
- parry flash, block hit, hurt flash, Lian's fall;
- dodge afterimage and landing dust;
- Lian's bolts, flying and impacting, by element and charge. Enemy shots keep their own look, so they can't be mistaken for hers;
- the Warden's sweep, slam, echo, ripple, both crystal waves, and the exposed core;
- interaction effects on the real events: chest, pickup, checkpoint, pillar, travel, evidence.

**Interface:**

- framed panels for dialogue, menus, settings, the journal and the HUD bars;
- skill and item icons in the inventory and skill-desk lists;
- title background and logo;
- the two class cards during the class choice;
- story illustrations behind their dialogue lines. The Warden's image shows on C25-06, the last line before the fight, because its own C26 lines are fight captions.

## Verification (all actually run)

- **Native suite:** 326 run, 305 passed, 0 failed, 21 skipped (`sh tools/run_tests.sh`).
- **`test_art_integration`:** 10 tests, 3 of them new this round:
  - NPC art, walking, A-Che weak, townsfolk, unarmed and dream sets;
  - building, lamp and checkpoint art, tile art with surface and fill, a chest opening on its event, haze on the forest far layer;
  - hit spark, fire aura, fire-bolt art, enemy shot without it, dialogue frame, icon size, cutscene line mapping.
- **In-game captures** (`tests/art_shots.tscn`, `build/art-review/shots3/`, local): areas, combat, Warden, inventory icons, class cards, the C00 illustration. The title capture in that scene isn't representative, because it creates the menu outside its scene; the browser screenshot below is the title evidence.
- **Web build:**
  - Folder: `build/r21-web-e62d932`, exported from a clean `git archive` of `e62d932`, not the working tree.
  - PCK: SHA-256 `cbe49f2040205998979798086eb376c883921a9f6adc262a2dc66f01dd0b6b61`, 23.6 MB (was 19.5 MB).
  - Audio and town checks: 12/12 in Chrome 157, 12/12 in Edge 157.
  - Dialogue: 46/46 in Chrome. Mock AI loop: 24/24 in Chrome.
  - Screenshots: `build/r21-evidence/web/audio/*/01-title-with-music.png`, `02-town.png`.
  - This build still shows the old "placeholder art" notice; the text fix came after it.
- **Not run:** the epilogue browser suite, Edge dialogue and AI loop, and a full timed playthrough. **Human playtest with the art: NOT TESTED.**

## Known gaps

- **Corner, wall and inset tiles** are delivered but not placed. The map data doesn't mark them.
- **Static prop states:** levers, breakers, doors and the receiver show their resting state. Their story flags aren't mapped to art states yet. Chests, pillars and checkpoints do change.
- **The child silhouette glides** in the dream (idle only).
- **Weather layers** rain strips, lamp halo, window light and puddle aren't used. The existing particle rain and the prop glows cover rain and light.
- **HUD layout:** the bars moved slightly to fit their frames, and the skill line moved down 6 px.
- **Download size:** the Web package is 23.6 MB. Compression and atlases are a later optimisation.
