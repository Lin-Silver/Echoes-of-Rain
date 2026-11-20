# Claude Code Next Prompt — Round 7

下面正文可以直接发给 Claude Code。

---

Yes — start C25–C26 next as local development. Read `docs/qa/Round_6_Independent_QA.md` first, then follow the canonical C25/C26 screenplay and the existing project rules. The independent review confirmed R6-01/R6-02, reran the native suite (101/98/0/3, plus HTTP 3/3), and reran Chrome and Edge (43/43 each). It also completed an extra Chrome keyboard path from the pre-decoding tower entry save through C22, the actual C23 platform jumps and gates, and C24 (12/12). These are scripted tests, not human playtests or final chapter acceptance.

Keep working on the existing branch, preserve all unrelated uncommitted changes, and continue through implementation, verification and reporting. Leave the existing ledger/four QA-prompt docs and the new Codex Round 6 report/this prompt out of your commits unless separately authorized. Do not create branches/worktrees, publish, push, call a paid model or require a global template installation.

1. First make the two small Round 6 corrections, then proceed without another routine approval stop:
   - R7-01: align the receiver lamp with the timing records and caption. The current eight 0.44 s slots plus 0.9 s gap repeat in 4.42 s, while the caption says twenty seconds. Either reproduce the actual interval or clearly label a compressed rhythm preview. Cancel an existing lamp tween before replaying it. Preserve retryability and the rule that E_T does not confirm A-Che alive now.
   - R7-02: do not say A-Che is already resting in the watch room while his body is still walking there. A truthful “rescued and heading to the watch room” caption is sufficient; avoid a broad NPC refactor.

2. Build C25's accessible core entrance/arena, final checkpoint and authored Warden introduction. Use the fixed lines and the correct first full title **守钟者·残响**. Support class-specific presentation, optional legitimate preparation, a skippable/retry-safe introduction and a clear entry interaction. No damage during a mandatory scene that disables player control; no AI/NPC dialogue may cancel or win the fight. Ling's location and consent must remain real, without forcing companionship.

3. Implement three materially different playable phases:
   - P1: sweeps, mechanical slam and ground waves with readable, stable telegraphs, parry opportunities and punish windows.
   - P2: deterministic delayed waves, crystals and limited memory remnants; remnants do not invent or reveal inaccessible secrets.
   - P3: faster but readable overdrive with recurring exposed-core damage windows. Normal weapon/elemental abilities must work for both classes; no unique class key and no permanent freeze/control loop.
   Record tuning as implementation parameters, not user-confirmed numbers. Both classes must win with the minimum guaranteed progression from any two investigation routes, with AI off and low trust. Do not require rare random equipment, a third investigation or repetitive farming. Keep the existing six learnable active / three equipped skill design, safe-station restrictions and no chapter-one class switching or runes.

4. Make the victory and retry boundaries reliable. `BOSS_ENCOUNTER_STARTED` grants nothing. Only actual completion of all three phases and valid HP zero can trigger one idempotent state transaction for `WARDEN_6`, `BOSS_DEFEATED`, the corresponding world fields, `FAST_TRAVEL_UNLOCKED` and victory rewards. Persist successfully before advancing. Save failure/retry, refresh/reload, death, leaving/reentering and duplicate callbacks must not create half-victory state, duplicate rewards or early travel. Decide and document an explicit mid-fight reload policy; ensure it is consistent with the checkpoint, currency recovery and preserved permanent progress.

5. Implement usable travel immediately after victory: from a physically reached, activated fixed node to another discovered/activated fixed node, never from arbitrary positions or in combat/cutscenes. Keep respawn checkpoints separate from travel nodes. Update callers, versioned contracts and fixtures together if the state interface changes. C27/endings/epilogue remain clearly NOT IMPLEMENTED if outside this round; do not mark T15/T16 or the chapter complete.

6. Verify the actual release build and provide reviewable evidence:
   - Focused phase/telegraph/damage/control, death/retry, victory idempotence and save-failure regressions; rerun the affected full suite, contracts and gateway checks.
   - Continue all six two-route bot orders through the fight and check both classes against minimum guaranteed preparation. A winning acceptance run must use normal player actions and damage; do not zero Boss HP, inject victory/evidence, heal secretly or grant invulnerability. State setup/fault injection is appropriate only for explicitly labelled rule tests.
   - In actual Chrome and Edge, exercise keyboard Boss combat for both classes, failure/retry, save/refresh/reload, victory and fixed-node travel boundaries. Imported real-route saves are acceptable starting points; record which sections were played and which came from fixtures. At least one browser regression must run C23's actual jumps/gates before C24 rather than importing an already-open door.
   - Check a genuine loss of browser/window focus and held-key recovery when available. Record observed blur/focus events; an attempted switch without a blur is NOT TESTED.
   - Isolate APPDATA and new browser profiles, preserve the player's real save, link logs/screenshots/recordings to source commit and build hashes, and label all automation honestly. A full timed human playthrough and production/model validation remain pending; do not infer playtime from bot frame counts.

Carry forward S04 free-text responses, the off-town Ling fallback, persistent important-memory content, remaining enemies/skills and art/audio in the backlog. Report actual changed files, real commands and results, failures and limits, any commit made, and the next dependency-ready task. Complete the safe local work rather than stopping after a plan or first phase.
