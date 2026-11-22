// File-backed upstream budget for LOCAL real-model testing (Node dev server
// only; single process; at most MAX_IN_FLIGHT calls at once, since a reply may
// run a hedged second attempt next to a slow first one, R24). Every evaluation stage and every
// gateway restart shares the same file, so the round's caps hold across them.
// Each request reserves one attempt and its worst-case tokens BEFORE the call;
// settle() records the real usage. A stop reason (auth rejected, quota, steady
// rate limiting) is sticky: no further upstream call until a human resets it.
// No key and no player text is ever written here.

import { readFileSync, writeFileSync, existsSync, mkdirSync } from "node:fs";
import { dirname } from "node:path";

const MAX_IN_FLIGHT = 2;

export class FileBudget {
  constructor(path, caps) {
    this.path = path;
    if (existsSync(path)) {
      this.s = JSON.parse(readFileSync(path, "utf8"));
      // Single process: nothing can be in flight at start. A reservation left
      // by a process that died mid-call is still a spent attempt: count it as
      // failed (its token use is unknown) and release the reservation.
      if (this.s.reserved_tokens > 0) {
        this.s.failed += 1;
        this.s.reserved_tokens = 0;
        this.s.log.push({ n: this.s.attempts, t: new Date().toISOString(), ok: false, code: "unsettled_at_restart",
          prompt_tokens: 0, completion_tokens: 0, ms: 0 });
        this._save();
      }
    } else {
      this.s = {
        caps: {
          max_attempts: caps.max_attempts, max_input_tokens: caps.max_input_tokens,
          max_output_tokens: caps.max_output_tokens, max_total_tokens: caps.max_total_tokens, timeout_ms: caps.timeout_ms,
        },
        attempts: 0, ok: 0, failed: 0, prompt_tokens: 0, completion_tokens: 0, reserved_tokens: 0,
        consecutive_rate_limits: 0, stopped: null, log: [],
      };
      this._save();
    }
    this.inFlight = 0;
  }

  _save() {
    mkdirSync(dirname(this.path), { recursive: true });
    writeFileSync(this.path, JSON.stringify(this.s, null, 1));
  }

  used() {
    return this.s.prompt_tokens + this.s.completion_tokens;
  }

  /** Synchronous reservation (single process). */
  reserve() {
    const c = this.s.caps;
    if (this.s.stopped) return { ok: false, reason: "budget_stopped:" + this.s.stopped };
    if (this.inFlight >= MAX_IN_FLIGHT) return { ok: false, reason: "concurrency" };
    if (this.s.attempts + 1 > c.max_attempts) return { ok: false, reason: "budget_exhausted" };
    const worst = c.max_input_tokens + c.max_output_tokens;
    if (this.used() + this.s.reserved_tokens + worst > c.max_total_tokens) return { ok: false, reason: "token_budget_exhausted" };
    this.inFlight += 1;
    this.s.attempts += 1;
    this.s.reserved_tokens += worst;
    this._save();
    return { ok: true, n: this.s.attempts };
  }

  settle(entry) {
    const c = this.s.caps;
    this.inFlight = Math.max(0, this.inFlight - 1);
    this.s.reserved_tokens = Math.max(0, this.s.reserved_tokens - (c.max_input_tokens + c.max_output_tokens));
    const pt = Number(entry.prompt_tokens || 0);
    const ct = Number(entry.completion_tokens || 0);
    this.s.prompt_tokens += pt;
    this.s.completion_tokens += ct;
    if (entry.ok) {
      this.s.ok += 1;
      this.s.consecutive_rate_limits = 0;
    } else {
      this.s.failed += 1;
      if (entry.code === "rate_limited") this.s.consecutive_rate_limits += 1;
      else this.s.consecutive_rate_limits = 0;
      if (["auth_rejected", "quota_exhausted", "no_key"].includes(entry.code)) this.s.stopped = entry.code;
      // R24: the gateway now retries a rate limit after a pause, so one reply can
      // meet several in a row; ten in a row still stops (steady throttling).
      if (this.s.consecutive_rate_limits >= 10) this.s.stopped = "rate_limited_10x";
    }
    // Reasoning tokens are part of completion_tokens; cached tokens part of prompt_tokens.
    this.s.reasoning_tokens = (this.s.reasoning_tokens || 0) + Number(entry.reasoning_tokens || 0);
    this.s.cached_tokens = (this.s.cached_tokens || 0) + Number(entry.cached_tokens || 0);
    this.s.log.push({
      n: this.s.attempts, t: new Date().toISOString(), provider: entry.provider, model: entry.model, prompt: entry.prompt, npc: entry.npc,
      ok: Boolean(entry.ok), code: entry.code || "", prompt_tokens: pt, completion_tokens: ct,
      reasoning_tokens: Number(entry.reasoning_tokens || 0), cached_tokens: Number(entry.cached_tokens || 0), ms: entry.ms || 0, request_id: entry.request_id,
    });
    this._save();
  }
}
