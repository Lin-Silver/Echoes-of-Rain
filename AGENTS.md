# Echoes of Rain — Shared Agent Repository Entry

> **v4.0｜2026-11-14，Claude Code 唯一开发、Codex 独立实机QA、GPT 编剧/美术。本文件不是已经实现的功能或测试通过证明。**

## Mandatory reading order

1. `Agent.md` — security, compliance, Git and acceptance rules (highest project-level constraint).
2. `docs/story/Chapter_01_Story.md` — canonical lore, NPC knowledge limits and evidence DAG; **`docs/story/Chapter_01_Full_Script.md`** — newly written full production screenplay, fixed scene lines, branches and three endings.
3. `docs/story/Narrative_Audit_v4.md` — reviewed coverage and proposed authored details; `docs/design/Godot_Local_Setup.md` — native Godot/CLI/export setup; MCP optional.
4. `docs/design/GDD.md` — 43 confirmed decisions, gameplay specification, deployment and QA criteria.
5. `docs/design/Implementation_Plan.md` — ID-based backlog, dependency DAG, file ownership, deliverables.
6. `docs/design/AI_NPC_Contract.md`, `contracts/*.json` — proposed Godot/Worker interface contract; align schemas before implementation.
7. `docs/design/Verification_Plan.md` — tests and evidence, `docs/art/Art_Production_Guide.md` — GPT art/asset checks, `docs/art/Asset_License_Register.md` — license template.
8. `docs/project/Agent_Handoff_Prompts.md` — Claude Code development prompt, GPT author/art role, Codex independent code review and actual playtest.
9. `docs/project/History_Audit.md` — previous-draft conflicts; `docs/project/Contest_QA.md` — organizer unknowns.
10. `docs/project/Post_Release_WeChat_Prompt.md` — execute **only after** real playable build and evidence are available.

If a file is missing or this is only a planning directory, report that fact; do not pretend a Godot repository, Web release, Cloudflare Worker or running test already exists.

## Hard design guardrails

- Deliver a **large, complete first chapter**, main story **>= approximately 60 minutes target, requiring actual timed playthrough**. Six hours is aspirational only; never pad playtime artificially.
- Female protagonist **璃安 (Lian)**, long silver-gray hair and old silver pendant; central bond with **铃 (Ling)**, friendship/optional organic romance, trust-dependent voluntary companionship.
- Author-fixed truth; three order-independent cross-influencing investigation routes F/M/S; any **two distinct verified evidence categories** unlock main convergence. Keep alternate evidence paths; never softlock due to AI, NPC refusal or class.
- First chapter **warrior + mage**, no class switching until **early chapter two in the full game**. Warrior: physical combos/parry/rage; mage: fire/frost/lightning application/reactions/resonance/hold-to-charge.
- **6 learnable active skills per class, exactly 3 simultaneously equipped**, plus one ultimate and two passives in first version. Equipping only at library/designated safe stations, never in combat or ordinary wilderness.
- Four equipment qualities: 普通/精良/稀有/独特; individual random numeric affixes, upgrades increase or unlock numeric affixes. **No runes in first-chapter Demo.** Random loot + guaranteed exploration rewards.
- **6 common enemies, 2 elites, one mandatory three-phase Boss 守钟者·残响.** Boss defeat unlocks **travel only between discovered/activated fixed nodes**, not arbitrary teleporting.
- Death: small recoverable currency drop; autosave and checkpoints. Chapter 1 uses fixed Standard difficulty (user decision 2026-11-19). Mission guidance can be disabled; explored map/journal remain accessible.
- **960x540 internal, 32x32 base tiles**, cinematic high-detail pixel art, cold rain/warm lights, key frame-by-frame animation, reusable ordinary animation, layered rain/SFX, exploration/combat music. **No character voice or TTS.**
- AI NPC: player free text, structured long-term memories, layered knowledge, hidden trust, constrained event-driven multi-step actions and propagation; proposals only, deterministic Validator commits actual actions, duplicate events never double-apply.
- Browser-first local save via Godot `user://`/IndexedDB with export/import and tests. Godot Web + lightweight HTML/JS launcher + ModelScope **Static** studio; **Cloudflare Workers custom game-business API**, Secrets and strict pre-call cost/abuse controls, no VPS or generic LLM proxy. Offline fallback must allow main-story completion.

## Workflow and truthfulness

- Inspect actual filesystem, repo status, configs and source code before proposing architectural or implementation changes. Do not invent or claim command/test execution, deployments, performance or external account access.
- **Do not create any new Git branch unless the user explicitly asks.** Never force-push, discard user changes or modify releases without authorization. Use English filenames. Any `.bat` created must end with `pause`.
- Preserve existing changes; edit narrowly, report every changed file and actual executable tests with success/failure details. Mark unrun tests **NOT RUN** and unfinished features **NOT IMPLEMENTED**.
- Avoid model-driven game-state mutation, prompt-as-authentication, client API Keys, unlimited upstream spending, unauthorized third-party assets, and fake screenshots.
- Code license, asset license, external Cloudflare inference contest eligibility, AI NPC open-source timing/scope and promotion rights require organizer/user decisions: read `docs/project/Contest_QA.md` and preserve outstanding questions.
- Keep the user-confirmed design intact; separate **confirmed requirements**, **implementation proposals**, **verified implementation**, and **acceptance evidence**.

## Claude Code developer, GPT narrative/art and Codex independent QA

- **Claude Code is the sole implementation and integration lead** for `game/**`, `web/**`, `gateway/**`, `contracts/**`, NPC data, tests, and build/release preparation. This supersedes older Codex/Claude directory-owner assignments. Codex has the **dedicated independent reviewer / real-run QA role** at playable milestones; it should test actual builds, report reproducible defects and retest after Claude Code fixes. Codex does not co-own source files or replace Claude Code as implementer.
- **GPT** is the author of the full scene-by-scene draft and preferred creator of original concept art, art direction and image drafts. Those images are not automatically production-ready tiles/sprites or authentic gameplay screenshots; Claude Code must validate sizes, transparent pixels, frame grids, rights and Godot imports.
- Maintain one versioned `contracts/**` interface and update both Godot and Worker callers plus tests when it changes; no unsynchronized fork. New branches/worktrees require explicit user permission.
- First perform real repository audit `T00`, then implement and verify the next dependency-ready task. See `docs/project/Agent_Handoff_Prompts.md` for a full-project first prompt. Report actual changed paths, tested outcomes, commit if made, and blockers. Production publication requires user approval.

## Immediate scope

When given actual project files, implement the explicitly requested work and verify it. Without actual project source, only author/update specs and plans. The presence of these Markdown documents does **not** establish a running Godot game or Worker.
