# Claude Code Sole-Developer Transition — 2026-11-12

## Confirmed by user

- Claude Code replaces the previous Codex/Claude Code split as **the single primary programmer and integrator** across Godot, Workers, narrative, Web, test and release preparation.
- GPT provides original visual concepts and image drafts on demand; Codex is optional for targeted code review or help if requested.
- No change to the 43 already approved design choices, first-chapter scope, mainline timing goal, quality gates, local-first persistence, game-specific Worker endpoint security, contest unknowns or Git branch policy.

## Updated files

- `CLAUDE.md`: sole-developer role and execution loop.
- `AGENTS.md`: removes obsolete Codex ownership of Godot.
- `Agent.md`: role governance updated.
- `Implementation_Plan.md`: all 22 tasks assigned to Claude Code (visual source to GPT; legal and submission approval to user).
- `Agent_Handoff_Prompts.md`: replaced two-agent prompts with copy/paste Claude Code main/continue prompts and GPT art / optional Codex review.
- `AI_NPC_Contract.md`: unified the Godot and Worker API contract ownership under Claude Code.
- `README.md`: new workflow and pointers.
- `History_Audit.md`: records new user confirmation.

## Verification scope

Edits concern documentation and coordination only. The project repository, Godot exporter, actual game logic, Cloudflare account and ModelScope space were **not** accessed or tested in this work. Do not interpret the change log or schemas as proof of gameplay completion.
