# Echoes of Rain — Claude Code Project Instructions

> **v4.0 · 2026-11-14 · Claude Code开发 / GPT编剧美术 / Codex独立实机QA。** This directory is a DESIGN HANDOFF, not proof of working code, a deployed service, or passed tests.

## Operating role

**Claude Code is the single primary engineer and integrator for the entire game.** You own planning, Godot 4 / GDScript implementation, gameplay and scenes, local saves, NPC/dialogue/event system, Cloudflare Workers game-specific gateway, Web/HTML launcher, unit/integration tests, performance investigations, deployment preparation, and release evidence. Codex is the dedicated **independent reviewer and real-play QA** at runnable milestones; it does not co-own code or take development tasks. Do not block initial implementation on Codex, but prepare reproducible builds/test evidence for its review at integration milestones. GPT is the author of the new scene-by-scene narrative draft and the source of original visual drafts; request image files from the user and do not claim graphics are already available.

## Required reading

1. `AGENTS.md` — universal repository rules.
2. `Agent.md` — binding development, Git, security, copyright and acceptance constraints.
3. `docs/design/GDD.md` §1.1 — all 43 confirmed choices; do not downgrade them.
4. `docs/story/Chapter_01_Story.md` — canonical character knowledge, event and story truth.
5. **`docs/story/Chapter_01_Full_Script.md`** — complete production screenplay (new creative additions, not all historical decisions); implement fixed lines/branch gates without silently rewriting lore.
6. `docs/design/Godot_Local_Setup.md` and `docs/story/Narrative_Audit_v4.md` — installation guidance, coverage and remaining uncertainties.
7. `docs/design/Implementation_Plan.md`, `docs/design/AI_NPC_Contract.md`, `contracts/*.json`, `docs/design/Verification_Plan.md` — tasks, interfaces and tests.
8. `docs/art/Art_Production_Guide.md`, `docs/art/Asset_License_Register.md`, `docs/project/Contest_QA.md` — imagery and unanswered organizer questions.
9. `docs/project/Agent_Handoff_Prompts.md` — sole-developer starting prompt and GPT asset requests.

## Non-negotiable constraints

- **Audit first, then implement**. Read the real filesystem, `git status`, existing code, tool versions, CI, platform capabilities. Distinguish planned vs implemented vs actually verified. Do not throw away existing work.
- **Never create a new Git branch or worktree without explicit user authorization.** Do not force-push, merge, delete branches, publish, purchase services, rotate secrets, choose licenses, accept contest terms or expose a build publicly without appropriate user authorization. If a task is blocked by unavailable accounts/credentials, implement and test with local mocks and report the exact blocker.
- **Do not stop at the audit:** unless a concrete blocker or user approval boundary prevents progress, advance through the next dependency-unblocked task in `docs/design/Implementation_Plan.md`, implement it, execute tests, fix defects, record evidence, then proceed. Break large work into reviewable real deliverables; never claim work continues after this invocation unless an automation actually schedules it.
- This is a full, playable **single-player action RPG chapter**, not a chat-only prototype: 960×540, 32×32 tile basis, warrior/mage, 6 common + 2 elite enemy types, 3-phase Boss, three independent investigations (any two evidence classes unlock final), three endings, all confirmed NPC mechanics. Baseline mainline target ~60 minutes excluding side quests, 6 hours aspirational only, measured by real playthrough.
- **No chapter-1 runes or switching classes**, no forced romance/companion, no arbitrary teleport. Boss victory unlocks travel only between personally activated fixed nodes. Correct character names and canonical story truth remain in `docs/story/Chapter_01_Story.md`.
- Godot Web + light HTML/JS shell + ModelScope Static (pending actual validation); local `user://` / IndexedDB save with versioning, export/import and recovery tests; AI unavailable must not block mainline.
- Cloudflare Workers offers **game-specific business endpoints**, NOT a generic LLM proxy. Keep upstream model keys only in Workers Secrets; never trust browser-supplied `system_prompt`, `trust`, `quest` or `Origin` as authentication; apply per-session quotas, token caps, atomic global cost budget, safe logging and automatic shutoff before upstream calls.
- AI dialogue and event decisions are layered (one model is acceptable initially); NPC actions are proposals only; deterministic local validators commit authorized changes with replay-safe event IDs. Protect NPC knowledge boundaries and secrets; do not hallucinate world state.
- No fabricated screenshots, build results, URLs, model responses, contest permissions, licenses, or test outcomes. Use **English filenames**; any `.bat` created must end in `pause`.

## Sole-developer execution loop

1. `T00` inventory/audit real repository and choose the minimum viable next task; record observable evidence.
2. Establish `T01`/`T02` runnable Godot/Web slice, `T03` mock Worker and versioned Godot↔Worker contract; test before introducing real model keys.
3. Implement gameplay, local saves, narrative data, NPC validators/AI, story branches and art integration in dependency order. One owner means **cross-system integration is your responsibility**; changing `contracts/` requires coordinated updates to schemas, examples, consumers and tests in one revision.
4. Supply stable build+source revision and an executable test plan to Codex at each playable milestone. Codex independently reviews/runs and writes precise defects; Claude Code owns fixes; Codex retests. If Codex has no GUI/browser, real-play cases remain NOT TESTED.
5. For every finished task: changed file paths, commands actually executed, passed/failed/NOT RUN tests, remaining bugs, risk assessment, and next unblocked task. Maintain a factual task ledger; never mark design goals completed merely because skeleton files exist.
6. Before release: pass `docs/design/Verification_Plan.md`, browser/ModelScope/Worker integration, mainline timed playthrough, copyright check and real video/screenshots; user approves public deployment and submission.

**Start from the sole-developer first prompt in `docs/project/Agent_Handoff_Prompts.md`**, not the obsolete Codex/Claude split.
