# Chapter 1 playtest kit (first human session)

**Status: human result NOT TESTED yet.** Fill this in after playing; until then, no time, feel or stuck point here is a measurement. Automated bot runs never replace it.

The separate [Chrome and real-model QA run](Real_AI_Browser_QA_20261120.md) reached the warrior ending and completed N01–N06. This kit is for timed human runs with scripted dialogue and the local offline launcher.

Goal: measure, as a first-time player, how long Chapter 1 really takes, where the game's guidance works or fails, and how it feels. Nothing here gives away a puzzle answer or what happens later. The checkpoints are only things you will see on screen anyway.

## Start

Double-click `tools\playtest_web.bat`, or run it from a terminal:

```
tools\playtest_web.bat
```

- It serves `build\playtest-web` on `http://127.0.0.1:8070/`.
- **If 8070 is already in use**, it says by which process and starts nothing; nothing gets stopped. Close the earlier window, or use another port: `tools\playtest_web.bat 8071`.
- It opens Chrome only once its own server really answers, with the project-local profile `build\playtest-profile`. Your normal Chrome profile and its data are not touched.
- Press Enter in the window when you are done. That stops only the server this launcher started, and your saves in the profile are kept.
- For a new run, choose **New Game**. If the profile contains a run you want to keep, export that save first. Keep a separate export for each timed run.

Doing the same by hand (two terminals):

```
python -m http.server 8070 --bind 127.0.0.1 --directory "D:\Echoes of Rain\build\playtest-web"
"C:\Program Files\Google\Chrome\Application\chrome.exe" --user-data-dir="D:\Echoes of Rain\build\playtest-profile" --no-first-run http://127.0.0.1:8070/
```

**Build for the next timed run** is the Round 23 export (2026-11-20): new world layout (east gate → forest → tower road; mine head dug into the town), reworked opening scenes, guide trail (a world-anchored line from Lian to the objective), map and spell-wall fixes. PCK SHA-256 `d7f6b869bcb5da33938f04df1112e581476a4aee5a162557c9e832676b425c7f`. The previous package (`d384d10…`, based on `75becd1`) is kept in `build/playtest-web-d384d10/`; the build used for the real-model playthrough is archived in `build/evidence/real-ai-browser-20261120/tested-web/`, and the `cba1540` package remains in `build/playtest-web-cba1540/`. The Round 23 export was checked only for loading, the menu and continuing an IndexedDB save in the browser; the real-time route was checked in the native windowed build (see `docs/progress/Round_23_World_Story_Guide.md`). The browser profile has its own directory.

**Language:** English in a fresh profile. Choose Settings → Language → 简体中文 on the title screen.

**Saving:**
- The game autosaves at checkpoints. Esc → Save works too.
- Saves live in the playtest profile's browser storage.
- Esc → Export Save makes a file copy, useful if you want to resume elsewhere.

## What works offline in this build

- **Works offline:** the whole Chapter 1 main path:
  - prologue, town, the investigations, the tower;
  - fights, saves, endings and the free exploration after the chapter;
  - all scripted dialogue and choices.
- **Free AI talk is offline:** no gateway runs and there is no model budget this round. If you pick free talk, the game says "Free AI dialogue is currently unavailable. Scripted conversation still works." The **AI wait** column should therefore stay at 0.
- **Not part of this session:**
  - a Chinese input method (free talk is offline);
  - a real private/incognito window (record separately if you try one: the game should warn that the browser keeps no saves);
  - real-model waiting times.

## Controls

A/D move · Space jump · S+Space drop through · Shift dodge · J attack · Q block · 1–3 skills · 4 ultimate · E use/talk · Tab bag · L journal · M explored map · Esc menu · hold Alt for the pointer

## How to time

- One stopwatch for the whole session. Write the clock time at each checkpoint, then fill in the minutes of each kind for that segment. Rough is fine; nearest minute.
- Use a separate new-game run for each class. Keep both runs on Standard, choose two investigation routes and stop the mainline timer at the chapter completion notice. Record any optional event separately.
- **Main-path active:** moving and acting toward the current goal line (top left), including fights.
- **Free exploration:** looking around, side paths, chests, talking to people with no goal in mind.
- **Reading story:** dialogue and cutscene text.
- **AI wait:** waiting for a free-talk answer (offline here: 0).
- **Stuck:** you did not know what to do or how; count from when you noticed until you got going again. Note where.
- Breaks away from the game are not counted; pause with Esc.
- Do not look up answers. If you would normally give up, write it down as a stuck point and say what made you continue.

## Timing sheet

| # | Segment ends when… | Clock at end | Main-path active (min) | Free exploration (min) | Reading story (min) | AI wait (min) | Stuck (min) and where | Defeats | Notes |
|---|---|---|---|---|---|---|---|---|---|
| 0 | You press New Game | | — | — | — | — | — | — | |
| 1 | You first control Lian freely in the town | | | | | | | | |
| 2 | The goal line first lists places to investigate | | | | | | | | |
| 3 | First site: the goal line says the evidence is secured (site: ______) | | | | | | | | |
| 4 | Second site: evidence secured (site: ______) | | | | | | | | |
| 5 | Third site, if you do it (site: ______) | | | | | | | | |
| 6 | The goal line first sends you somewhere that is not one of those sites | | | | | | | | |
| 7 | The screen says Chapter 1 is complete | | | | | | | | |
| | **Totals** | | | | | | | | |

Free exploration after the chapter is optional; time it separately if you do it: ______ min.

## Stuck-point log

| Clock | Where | What I was trying to do | How long | Did I go on? (yes: what got me going / **no: I stopped here**) |
|---|---|---|---|---|
| | | | | |
| | | | | |
| | | | | |

If you stopped playing at a stuck point, keep that row; it is a result, not a gap. Leave the later timing rows empty and mark them "not reached".

## After the session (1 = poor, 5 = good)

| | 1–5 | One sentence why |
|---|---|---|
| Moving and jumping | | |
| Fighting (reading attacks, hits, dodging, blocking) | | |
| Knowing what to do next (goal line, people, places) | | |
| Story pacing (too much or too little text, when) | | |
| Length: did any part feel padded or rushed? | | |

Which ending did you get, without naming it in the sheet if you share it before others play: ______

## Reading the result

- Mainline target: about 60 minutes, excluding side content.
  - Compare it with **Main-path active + Reading story + Stuck** for rows 1–7.
  - Exploration is reported separately.
- Automated bot runs are **not** a substitute for this number; they don't read, explore or get stuck.
- Nothing will be padded to reach a time. If the chapter is short, the useful outcome is knowing which parts are thin.
