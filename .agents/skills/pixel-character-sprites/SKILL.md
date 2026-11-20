---
name: pixel-character-sprites
description: Drawing or redrawing in-game pixel-art CHARACTER sprites and animation strips for Echoes of Rain (Lian, NPCs, humanoid enemies) at the 2x density grid (48x64 world = 96x128 source). Use for any character frame, sprite sheet, turnaround-to-sprite conversion or animation cycle; not for backgrounds, tiles or UI.
---

# Pixel character sprites (Echoes of Rain)

Written after the first Lian sprites were rejected by the user as "strange". Read the failure list first: every rule below exists because of one of those failures.

## Why the first Lian sprites failed (do not repeat)

Measured on `game/assets/art/sprites/lian_warrior/idle.png` (de0a400 / 4416a24) against `art_source/concept/lian_turnaround.png`:

1. **Uncanny proportions.** The head (hair included) was about 34 of the 117 figure pixels: a chibi head on an adult body with long boots, so the figure is neither cute nor realistic. The concept is about 7 heads tall.
2. **Hair read as a hood or helmet.** It was one flat light-grey slab around the face, with no crown volume, parting, fringe strands, ear gap or tapered locks. Nearly one tone.
3. **Mask face.** A flat skin rectangle with a single eye pixel placed high, and no brow, jaw, chin or ear.
4. **Box body.** The tunic was a rectangle, the arms stubs, the hands 2-pixel squares, the cape a flat triangle. There was no waist, shoulder line or knee.
5. **Inconsistent outline.** Black contour on the legs, none on the hair and cape, and pure black used as an outline.
6. **Dead pose.** Straight knees, no weight shift, and the sword held at the hip like a dagger, shorter than the concept's straight sword.
7. **Flat colour.** Ramps had no hue shift, and hair, cape and skin sat at similar values, so the silhouette blurred in greyscale.
8. **Process.** Frames were placed by coordinate code without a visual approval step, and every frame was redrawn instead of edited from an approved hero frame. Stiffness and drift followed.

## Workflow (stop points are mandatory)

1. **Hero frame first.** Draw ONE idle frame (side-facing, 3/4 face) before any animation. Deliver 2–3 candidates that differ in proportion or stylisation (see "Proportion presets"). Show each next to the concept, at 1x and 4x, plus a greyscale copy, a solid silhouette and an in-scene test on `game/assets/art/backgrounds/town_mid.png` at 1x. **Stop for the user's choice.**
2. **Model sheet at sprite scale.** From the approved hero frame, make a measurement sheet: head height, eye line, shoulder, waist, crotch and knee lines, sword length, the hair silhouette with its rest and motion states, and the palette ramps. Every later frame is checked against it.
3. **Key poses, then in-betweens.** Derive frames by **editing the hero frame's layers** (move, rotate small parts, repaint the edges), never from scratch. Onion-skin against the previous frame.
4. **Review artifacts for every animation.** Produce the following, and look at them yourself before reporting:
   - the strip at 4x;
   - an animated GIF at 2x;
   - the official preview contact sheet:
     `sh tools/godot_isolated.sh --path game res://tests/anim_preview.tscn -- --sprites=res://assets/art/sprites/<name> [--vfx=...] "--out=D:/Echoes of Rain/build/art-preview/<batch>/godot/<name>"`
5. Only then the manifest, the license rows and the delivery report (as in `docs/prompts/Codex_Art_Prompt_Round18.md`).

## How to draw (method)

**Preferred: image-guided, then hand-cleaned.**
1. Generate a side-view pose with the image tool, using the approved concept as the reference: same costume, colours and hair, pixel style, plain flat background, one figure.
2. Reduce it to the 96×128 grid with an area or box filter. Never resize by a non-integer factor with nearest-neighbour.
3. Clean it **pixel by pixel**:
   - quantise to the ramps below;
   - rebuild the outline;
   - remove orphan pixels and jaggies (keep lines as 1-pixel stair steps of even length: 1-1-1, 2-2-2, 3-3; no 2-1-2);
   - fix the hands, the face and the sword.

   Keep the generated original in `art_source/` and register it as class T.

**Alternative: layered hand drawing,** in this order:
- silhouette blob;
- big colour blocks per material;
- shading ramps;
- outline and selective outline;
- details (pendant, buckles, eye highlight).

Render a 4x review image after each stage. Coordinate-placed pixels are fine as the *tool*, but every stage must be looked at.

## Proportion presets (96×128 source, figure about 116–120 px tall, feet on the bottom row)

| Preset | Heads tall | Head incl. hair | Legs (crotch to sole) | Feel |
|---|---|---|---|---|
| A · stylised (recommended default) | 5.5 | 21–23 px | 52–56 px | readable, still adult |
| B · semi-realistic | 6.5 | 18–19 px | 58–62 px | closest to the concept, small face |
| C · chibi | 3.5 | 32–34 px | 36–40 px | cute; then the body must also be short and simple |

**Never mix presets** (the original failure: a C head on a B body).

Shoulders about 1.6 head widths. Hands 4–5 px with a visible thumb. Lian's straight sword blade is 36–42 px with a 6 px cross-guard and an 8 px grip, held at about 30° forward in idle. Her book is about 14×18 px.

## Fixed look per character

**Lian.** Never drift on these:
- **Hair:** silver-grey, waist-length.
- **Eyes:** grey-blue.
- **Cape:** deep navy, short and asymmetric, reaching the lower ribs.
- **Clothes:** pale charcoal tunic, leather belt and boots.
- **Pendant:** small aged silver drop at the sternum, visible in idle.
- **Same person in both classes:** sword for the warrior, book for the mage.

**Other characters:** Ling (option A: dark chestnut chin bob, cinnamon jacket, ochre apron, satchel, winding key) and the portraits in `game/assets/art/portraits/` are the references for their sprites.

## Rendering rules

**Hair** (the most visible part of Lian):
- The silhouette sits 2–4 px above the scalp, with a crown highlight and a parting.
- Fringe strands break the forehead line, and an ear gap or side lock frames the face.
- The back mass is split into 3–5 tapered locks with uneven tips.
- Ramp of 4 tones, hue-shifted: shadow cool grey-violet, midtone, light grey, warm off-white highlight.
- **Motion:** the tips lag the body by 1–2 frames; when running they stream back and rise 2–4 px on the up pose.

**Face:**
- **Facing:** 3/4 profile.
- **Eye:** 2×3 px with a 1 px highlight, plus a brow.
- **Shape:** a jaw-to-chin line, a 1 px nose, and an ear 2–3 px under the hair edge.
- **Skin:** a 3-tone ramp.
- **Mood:** expression comes from the brow and the mouth corner.

**Outline:**
- 1 px, using the darkest tone of the local ramp, never #000.
- Selective outline: lighter contour on lit edges.
- Inside the figure, only where two shapes overlap at a similar value.

**Colour:**
- Each material gets a 3–5 tone ramp, with hue shifts: shadows cooler and more saturated, highlights warmer.
- About 28 colours or fewer for the whole character.
- Check greyscale: hair, cape, skin and tunic must be distinct values.

**Clusters:** no single orphan pixels except deliberate highlights. Anti-aliasing only inside the figure, never against transparency (alpha stays 0 or 255).

## Animation rules

- **Idle (6 @ 6 fps):**
  - breathing of 1 px on the chest and shoulders;
  - the hair and cape hem sway 1 px, offset in time;
  - knees soft, weight on the back leg.
- **Run (8 @ 12 fps):**
  - frame order: contact, down, passing, up, then the same on the other leg;
  - the body bobs 2–3 px;
  - the arms counter-swing;
  - the cape and hair lag;
  - the feet move about RUN_SPEED / 12 per frame, so they don't slide (check in the preview against the 32 px grid).
- **Attacks:**
  - anticipation (wind-up opposite to the strike);
  - a smear or strike frame on the event frame from the manifest;
  - follow-through;
  - recovery.
  The sword path is an arc. The slash VFX (`game/assets/art/vfx/warrior_slashes`) carries the reach; the body sells the force.
- **Timing:** the frame counts, fps and event frames come from `docs/art/Animation_Integration_Spec.md` and the code. Change art, not timing.

## Self-check before reporting (write the answers in the report)

- [ ] Hero frame approved by the user? (Name the candidate.)
- [ ] Proportions match the chosen preset on the model sheet, in every frame?
- [ ] Hair, face, outline and colour rules above, checked at 4x?
- [ ] Greyscale and silhouette readable at 1x, in-scene on the town background?
- [ ] Fixed look intact in every frame (sheet of all frames side by side)?
- [ ] Official preview contact sheet attached, 0 errors, no foot sliding visible?
- [ ] Nothing integrated into game code. Integration is Claude Code's job after approval.
