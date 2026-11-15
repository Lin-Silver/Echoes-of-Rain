// Pre-call abuse and cost gates. This in-memory implementation is per Worker
// isolate and is suitable for local development and the mock provider ONLY.
// Production (task T05) must move the global budget to a Durable Object with
// atomic reservation before any paid upstream call.

export class Limits {
  constructor({ perSessionPerMin = 12, sessionsPerIpPerMin = 6, maxConcurrent = 8, budgetUnits = 500, maxCostPerCall = 1 } = {}) {
    this.perSessionPerMin = perSessionPerMin;
    this.sessionsPerIpPerMin = sessionsPerIpPerMin;
    this.maxConcurrent = maxConcurrent;
    this.budgetUnits = budgetUnits;
    this.maxCostPerCall = maxCostPerCall;
    this.spent = 0;
    this.reserved = 0;
    this.inFlight = 0;
    this.windows = new Map();
  }

  _hit(key, limit, now) {
    const minute = Math.floor(now / 60000);
    const w = this.windows.get(key);
    if (!w || w.minute !== minute) {
      this.windows.set(key, { minute, count: 1 });
      return true;
    }
    if (w.count >= limit) return false;
    w.count += 1;
    return true;
  }

  allowSessionIssue(ip, now = Date.now()) {
    return this._hit("ip:" + ip, this.sessionsPerIpPerMin, now);
  }

  allowCall(sid, now = Date.now()) {
    return this._hit("sid:" + sid, this.perSessionPerMin, now);
  }

  /** Reserve worst-case cost before calling upstream. Synchronous => atomic within an isolate. */
  reserve() {
    if (this.inFlight >= this.maxConcurrent) return { ok: false, reason: "concurrency" };
    if (this.spent + this.reserved + this.maxCostPerCall > this.budgetUnits) return { ok: false, reason: "budget_exhausted" };
    this.reserved += this.maxCostPerCall;
    this.inFlight += 1;
    return { ok: true };
  }

  /** Settle with actual usage (failed calls keep the conservative reservation). */
  settle(actualUnits, failed = false) {
    this.reserved -= this.maxCostPerCall;
    this.inFlight -= 1;
    this.spent += failed ? this.maxCostPerCall : Math.min(actualUnits, this.maxCostPerCall);
  }
}
