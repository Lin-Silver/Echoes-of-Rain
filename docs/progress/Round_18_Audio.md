# Round 18 Audio Record (2026-11-18)

Basis: the user's request to make the audio ("Start the audio"), after choosing code-generated sound over recorded or licensed material. The spec is `docs/art/Art_Audio_Production_List.md` §6.

**No NVIDIA call was made** (budget file unchanged at 80/80). The playtest build `build/playtest-web` (source `cba1540`) and `build/playtest-profile` are untouched; this round's build has its own folder.

**Human listening has NOT been done.** Everything below that says "passes" is measured by code: files, loudness, which sounds the game asks for, and that a real signal reaches the browser's audio output. Whether the sounds are pleasant, balanced and easy to tell apart needs your ears. Listening page: `build/audio-preview/index.html` (opens from disk; nothing is uploaded).

## Commits

All on the existing `main`: no branch or worktree, nothing pushed or published, no attribution lines.

The following are not in any commit:
- your ledger (`docs/project/Dev_Progress_Ledger.md`);
- the independent QA files, the old prompts and the real save;
- `Contest_QA.md`, which someone else changed during this round;
- the Godot `.import` files for Codex's art batch 0 PNGs. My import run created them; they are left for that work.

| Commit | Content |
|---|---|
| `85cbea5` | Synthesis toolkit and all audio assets, the Audio autoload, buses, settings, game hooks, tests, browser check, license rows, the art/audio list and the art prompt |
| (this record) | |

Web build, exported through `tools/godot_isolated.sh`. WASM `fc74679e…` and JS `33c94cb3…` are unchanged from Round 17.

| Folder | Source | PCK SHA-256 | PCK size |
|---|---|---|---|
| `build/r18-web-85cbea5` | `85cbea5` | `8549260cda87d4ed60c949953b7f3c89fea4a29c02b51bd6e39e86a732e0df9f` | 17.07 MB |
| `build/playtest-web` (unchanged) | `cba1540` | `e94c3c81d3f82117794740b8d95f1f4cf74722bc6666b9d227b1293c5d5f0fce` | 3.1 MB |

The PCK grows by about 14 MB:
- about 11.7 MB of Ogg audio;
- Codex's art batch 0, about 1.2 MB of PNGs, which is exported but not yet used by the game;
- Godot's resource overhead.

## 1. How the sound is made

`tools/audio/` is a small synthesizer written for this project:
- **`synth.py`:** oscillators, filtered noise, Karplus–Strong plucked strings, FM bells, pads, a convolution reverb whose impulse response is itself generated noise, loudness tools.
- **`sfx.py`, `ambience.py`, `music.py`:** one function per sound or piece.
- **`build_all.py`:** renders everything, encodes Ogg Vorbis with FFmpeg, measures loudness (EBU R128) and true peak, and writes `game/assets/audio/audio_manifest.json`.
- **`license_rows.py`:** writes one register row per file.
- **`audition.py`:** writes the listening page.

**No recordings, samples, sound libraries, third-party music or audio-generation models are used.** The code, melodies and chords were written by Claude Code for this project. That is AI-assisted creation and is disclosed in `Asset_License_Register.md` (rows AUD-001…201, class P). Every sound's random seed is the CRC32 of its id, so rebuilding gives the same audio.

Rebuild:

```
python tools/audio/build_all.py
python tools/audio/license_rows.py
python tools/audio/audition.py
```

The full render takes about 2–3 minutes.

### What exists

| Group | Count | Size | Notes |
|---|---|---|---|
| Music | 11 pieces + 3 combat layers + (victory, emotion are one-off) = 16 files | 8.5 MB, 1047 s | Vorbis q1. Integrated loudness −16.0 to −16.2 LUFS; combat layers sit 1–2 dB under their track by design |
| Ambience | 10 looping beds, 24 s each | 1.7 MB | −23.4 to −24.3 LUFS; seamless crossfaded loop point |
| Sound effects | 124 ids, 174 files (variations) | 1.4 MB | Mono, peak-normalised per id; 14 of them are interface sounds on the UI bus |
| **Total** | **200 files** | **11.7 MB** | Every file ≤ −1.2 dBTP (measured after encoding) |

**Music.** One leitmotif, the "rain motif" (A D E F · E D C A), runs through several tracks:
- **Title (80 s):** D minor, piano and strings.
- **Dream (64 s):** bent and slow on wobbling bells.
- **Town (91 s):** F major on flute and piano, with plucked guitar.
- **Forest (85 s):** E minor flute and plucks.
- **Mine (84 s):** C minor drones and metal bells.
- **Archive (73 s):** sparse piano and celesta.
- **Tower (77 s):** clock ticks and a 16th-note ostinato.
- **Boss:** three phases of 40 s each, all at 120 BPM in D minor. Phase 2 gives the motif to brass; phase 3 plays the motif upside down.
- **Victory:** 12 s.
- **Resolution theme ("emotion"):** 32 s, played once.
- **Epilogue (82 s):** the motif in major.
- **Combat layers:** forest, mine and tower each have one, the same length and tempo as their track. They start together, silent, and are faded in, so they never drift out of sync.

**Shorter than the list.** Tracks run 40–91 s instead of the 1:00–2:00 in §6.1, to keep the Web download reasonable. Longer versions are only a parameter change, but each minute of stereo music adds about 0.6 MB.

**Ambience:**
- rain: light, heavy, muffled indoors, and on water;
- forest wind and drips;
- mine rumble with echoing drips;
- archive room tone;
- tower clockwork;
- core hum;
- dream overtones;
- a distant ordinary town bell, played now and then in town and outside the tower. It is a different sound from the story's "wrong bell" stinger.

**Effects.** The list in §6.3 is covered:
- footsteps on stone, wet earth, rock and metal (4 variations each);
- player movement and three swings;
- impacts by material: flesh, wood, stone, metal, crystal and spirit;
- block, plus a parry designed to be unmistakable (bright ringing strike and upward chime);
- the warrior skills and their ultimate;
- the mage bolt, charged bolt, charge hum (loop) and "charge full" cue;
- fire, frost and lightning cast and impact sounds;
- the three reactions;
- **a separately shaped warning for each enemy and for each Boss attack.** For example: the wolf's growl, the vine's accelerating creak, the rootbinder's swelling groan for its low sweep versus three tight creaks for its grasp, and the Warden's rising wind (sweep), accelerating ticks (slam), pulses (ripple), glass tremolo (crystals) and reversed bell (echo);
- interactions, menus, dialogue ticks;
- the AI-wait pulse (loop) and cancel sound;
- save OK, and a deliberately insistent save-failure alarm;
- three story stingers.

No voice acting or TTS (decision 34).

## 2. In the game

**`game/autoload/audio.gd`** (autoload `Audio`).

**Buses.** Master, Music, Ambience, SFX and UI (`game/default_bus_layout.tres`). The volume of each comes from Settings.

**Music:**
- area tracks crossfade (1.6 s);
- the tower core is quiet until the fight;
- Boss phase music follows the Warden's phase;
- defeating the Warden plays the victory piece, then silence in the core;
- the resolution plays the emotional theme once, then the epilogue;
- after the resolution, areas use the epilogue track.

**Combat layer.** Every 0.25 s the manager checks the enemies near Lian (480 px). If one is chasing, warning, attacking, recovering or staggered, the layer fades in over 1 s. It fades out 3 s after the last one stops.

**Ambience by area:**

| Area | Ambience |
|---|---|
| Town | heavy rain, rain on water, bell |
| Forest | light rain, forest |
| Mine | rumble only, no rain underground |
| Archive | muffled rain, room tone |
| Tower | heavy rain, clockwork, bell |
| Inside the tower | muffled rain, clockwork |
| Core | hum |
| Dream | dream overtones |

**Effects:**
- a pool of 16 voices (4 for the interface);
- random variation and ±3% pitch on world sounds;
- short per-id cooldowns, so bursts don't stack;
- distant world sounds are quieter, and sounds more than 960 px away are skipped.

**Hooks:** one call each at the point where the game already does the thing:
- **Player movement** (`player.gd`): jump, landing after a real fall, dodge, and footsteps every 38 px of ground run, with the surface chosen by area.
- **Combat** (`player_combat.gd`): swings, guard, parry, block impact, hurt, death, skills, refused skill, mage bolt and charge.
- **Enemies** (`enemy.gd`, `warden_boss.gd`, `rockfall_hazard.gd`): warning, attack, stagger, death, and hits by material, element or reaction.
- **Interacting** (`world.gd`): the interact press sounds by action or handler; it is a soft click unless the action itself is certain (reading, a console, a lever).
- **Story events:** doors opening, chests, pickups, checkpoints, travel pillars, mechanisms and evidence play only when the game really commits that event, so a locked door never "opens".
- **Interface:** menus, journal, toasts, dialogue advance and the AI wait loop (`hud.gd`, `dialogue_box.gd`, any button or slider).
- **Saves:** a manual save confirms; autosaves are silent; any failed save sounds the alarm.

**Settings.** New sliders for music, ambience, sound effects and interface sounds, next to master, plus a "Mute all sound" switch, in English and Chinese. The panel's rows now scroll so it still fits 540 px (screenshot `build/r18-evidence/web/audio/chrome/03-settings-mute-focused.png`).

**Web.** Browsers allow sound only after the player's first click or key press. The game's existing start button is that click. Godot creates its audio context then, so nothing waits on purpose. The read-only `?qa_observe=1` snapshot now includes the audio state.

## 3. Verification (all actually run)

**Native (Godot 4.7.2 headless, isolated user data, `sh tools/run_tests.sh`):**
- **Full suite on the final code:** 308 run, 287 passed, 0 failed, 21 skipped. Round 17 had 300 / 279 / 0 / 21; the 8 new tests are this round's. Logs: `build/r18-evidence/logs/native-full-final.txt` and `build/test-logs/20261118-233846-full.txt`.
- **Mock-gateway network groups**, all passed:

  | Group | Passed |
  |---|---|
  | test_ai_integration | 3/3 |
  | round11 visible loop | 2/2 |
  | round15 wait | 2/2 |
  | round16 UI loop | 1/1 |
  | round17 UI | 4/4 |

  These ran on the code just before the last small change, a guard that stops a charge hum left running. After that change, the audio, combat and skill tests and the full suite were rerun.
- **`test_round18_audio` (8):**
  - Manifest files exist and load, are Ogg, have a hash, and meet the loudness and peak limits. The combat layers match their track's length.
  - Every sound id the game can ask for exists. This covers the tables in `audio.gd` and every literal `Audio.play` call in the game's scripts.
  - Buses, sliders and mute change the right bus; the settings panel has 6 sliders and a mute row and fits the screen.
  - Area music and ambience in the real World (town, mine, core, title).
  - The combat layer comes in when a wolf fights nearby and leaves afterwards.
  - Wolf warning, hit, element impact, reaction (melt), stagger and death; first swing; dodge.
  - Warden: wake, phase 1 music, the first attack's own warning, phase change sound, phase 2 music.
  - Event sounds: chest, journal update, save failure, no sound for autosaves, manual save.

Headless Godot uses a dummy audio driver, so the native tests check what is **asked** to play. Actual output is checked in the browsers below.

**Browsers (`build/r18-web-85cbea5`, Chrome 157.0.8103.79 and Edge 157.0.4341.60, new profiles):**

| Check | Chrome | Edge |
|---|---|---|
| `tools/web_audio_check.py` | 12/12 | 12/12 |
| Dialogue (`web_r16_check.py`, regression) | 46/46 | 46/46 |
| Mock AI loop (`web_r12_check.py`, regression) | 24/24 | 24/24 |
| Epilogue (`web_boss_check.py --epilogue-only`, regression) | 155/155 | 155/155 |

`tools/web_audio_check.py` checks the following (logs `build/r18-evidence/logs/web-audio-*.log`, screenshots under `build/r18-evidence/web/audio/`):
- The strict autoplay rule is on. No audio context runs before the first click, and the context is created only after user activation.
- After the click, audio runs.
- A measured, non-silent signal reaches the output: on the title screen; in the town, where the town track and the two rain layers are reported; and as footsteps on the stone street.
- The real Settings panel's mute switch, reached by keyboard, drops the output to silence (RMS 0.000000), and switching it off brings the sound back.
- No page errors.

The signal is measured by tapping every audio node the game connects to the speakers. Headless browsers still compute audio; nothing played aloud.

**First epilogue run (Chrome).** It ran under a 595 s shell time limit, which killed it at 135 checks: 134 passed, 1 failed with "Target crashed", the browser being killed. That log is kept as `logs/web-epilogue-chrome-run1-timeout.log`. The rerun, detached and with no time limit, passed 155/155 in Chrome and then in Edge (`logs/web-epilogue-*.log`, `web/run2/`). The "not tested/info" lines (9) are informational, not failures.

## 4. Not done / limits

- **Human listening (NOT TESTED).** Musical quality, mix balance in real play, whether every warning is easy to recognise, and fatigue over an hour of play. Please use `build/audio-preview/index.html` and note anything too loud, harsh, dull or unclear. Fixes are parameter or recipe changes plus one rebuild.
- **Balance in play was not tuned by ear.** Music plays 4 dB under its file level; ambience and effects are at file level. These are first guesses.
- **Untested hook paths.** Some event sounds have no dedicated test: travel, lift, rubbing, receiver, prism and the resolution/epilogue music path. They are wired to existing events and their ids are checked to exist, but they have not been heard in a real run.
- **No positional panning.** Distance only changes volume, not left/right. This keeps Web sample playback simple.
- **DaVinci Resolve was not needed.** It could still be used later for an optional listening and mixing pass.
- **Not yet in the playtest build.** The playtest build has no audio. To hear it in the game, serve `build/r18-web-85cbea5` (for example `tools/playtest_web.bat` pointed at that folder, or the manual `python -m http.server` command in `docs/qa/Playtest_Chapter1.md` with this folder). Use a different profile folder if the playtest profile should stay as it is.

## 5. Next

- Your listening pass, then one round of fixes.
- Optionally, longer music loops if the download size is acceptable.
- Art: Codex batch 0 (`d60283a`) is waiting for your "通过" (pass); wiring the art in is mine after that.
