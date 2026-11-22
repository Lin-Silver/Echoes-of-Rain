// Echoes of Rain — game-specific AI gateway (Cloudflare Worker).
// NOT a generic LLM proxy: fixed routes, fixed NPC set, server-owned prompts,
// whitelisted request fields, pre-call rate/budget gates, output validation.
//
// Env (wrangler vars / secrets):
//   SESSION_SECRET (secret, required)    AI_PROVIDER ("mock" default; "nvidia" | "zai" |
//                                        "sensenova" only with an injected TOKEN_BUDGET,
//                                        i.e. the local dev server)
//   Real-provider settings (key, model, prompt, thinking, caps): see
//   openai_provider.js PROVIDERS (e.g. ZAI_API_KEY secret, ZAI_MODEL var).
//   ALLOWED_ORIGINS (comma list)          TOKEN_TTL_SEC (default 900)
//   BUDGET_UNITS (default 500)            TURNSTILE_REQUIRED ("true" to enforce)
//   TURNSTILE_SECRET (secret)

import { validateDialogueRequest, validateDialogueResponse, validProposal, validDecision } from "./contract.js";
import { leaksSecret } from "./knowledge.js";
import { mockGenerate } from "./mock_provider.js";
import { buildMessages } from "./prompts.js";
import { openaiGenerate, providerSettings, publicSettings, promptFor, ProviderError, REAL_PROVIDERS } from "./openai_provider.js";
import { issueToken, verifyToken } from "./session.js";
import { Limits } from "./limits.js";

export const VERSION = "0.1.0";
// Largest legal request (12 CJK memory summaries + 48 event ids + text) is ~20 KB.
const MAX_BODY = 32 * 1024;
let limits = null;

export function resetLimits(opts) {
  limits = new Limits(opts);
  return limits;
}

function getLimits(env) {
  if (!limits) limits = new Limits({ budgetUnits: Number(env.BUDGET_UNITS || 500) });
  return limits;
}

function corsHeaders(request, env) {
  const origin = request.headers.get("Origin");
  const allowed = String(env.ALLOWED_ORIGINS || "").split(",").map((s) => s.trim()).filter(Boolean);
  const h = { "Vary": "Origin" };
  // CORS is browser access control only; it is never treated as authentication.
  if (origin && allowed.includes(origin)) {
    h["Access-Control-Allow-Origin"] = origin;
    h["Access-Control-Allow-Headers"] = "Content-Type, Authorization";
    h["Access-Control-Allow-Methods"] = "GET, POST, OPTIONS";
    h["Access-Control-Max-Age"] = "600";
  }
  return h;
}

function json(request, env, status, body) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { "Content-Type": "application/json; charset=utf-8", "Cache-Control": "no-store", ...corsHeaders(request, env) },
  });
}

function log(entry) {
  // Minimal operational log: no player text, no NPC memories, no tokens.
  console.log(JSON.stringify({ t: new Date().toISOString(), ...entry }));
}

async function readJson(request) {
  const len = Number(request.headers.get("Content-Length") || 0);
  if (len > MAX_BODY) return { error: 413 };
  const text = await request.text();
  if (new TextEncoder().encode(text).length > MAX_BODY) return { error: 413 };
  try {
    return { body: JSON.parse(text) };
  } catch {
    return { error: 400 };
  }
}

async function bearer(request, env) {
  const h = request.headers.get("Authorization") || "";
  if (!h.startsWith("Bearer ")) return null;
  return verifyToken(env.SESSION_SECRET, h.slice(7));
}

async function verifyTurnstile(env, token, ip) {
  if (typeof token !== "string" || token.length < 10 || token.length > 2048) return false;
  const form = new FormData();
  form.append("secret", env.TURNSTILE_SECRET || "");
  form.append("response", token);
  if (ip) form.append("remoteip", ip);
  const r = await fetch("https://challenges.cloudflare.com/turnstile/v0/siteverify", { method: "POST", body: form });
  const data = await r.json().catch(() => ({}));
  return data.success === true;
}

async function handleSession(request, env) {
  if (!env.SESSION_SECRET) return json(request, env, 503, { error: "not_configured" });
  const ip = request.headers.get("CF-Connecting-IP") || "local";
  if (!getLimits(env).allowSessionIssue(ip)) return json(request, env, 429, { error: "rate_limited" });
  const { body, error } = await readJson(request);
  if (error) return json(request, env, error, { error: error === 413 ? "too_large" : "bad_json" });
  if (env.TURNSTILE_REQUIRED === "true" && !(await verifyTurnstile(env, body?.turnstile_token, ip))) {
    return json(request, env, 403, { error: "turnstile_failed" });
  }
  const ttl = Number(env.TOKEN_TTL_SEC || 900);
  const { token } = await issueToken(env.SESSION_SECRET, ttl);
  return json(request, env, 200, { token, expires_in: ttl });
}

async function handleDialogue(request, env) {
  const sid = await bearer(request, env);
  if (!sid) return json(request, env, 401, { error: "unauthorized" });
  const { body, error } = await readJson(request);
  if (error) return json(request, env, error, { error: error === 413 ? "too_large" : "bad_json" });
  const invalid = validateDialogueRequest(body);
  if (invalid) return json(request, env, 422, { error: invalid });
  const lim = getLimits(env);
  if (!lim.allowCall(sid)) return json(request, env, 429, { error: "rate_limited" });
  const provider = env.AI_PROVIDER || "mock";
  if (provider !== "mock" && !REAL_PROVIDERS.includes(provider)) return json(request, env, 503, { error: "provider_not_configured" });
  // A real (paid) provider needs a reserving budget before any call. The
  // deployed Worker has no cross-instance atomic budget yet (T05), so it has
  // no TOKEN_BUDGET and refuses; only the local dev server injects one.
  const ps = provider === "mock" ? null : providerSettings(env, provider);
  if (ps && (!env.TOKEN_BUDGET || !ps.key || !ps.model)) {
    return json(request, env, 503, { error: "provider_not_configured" });
  }
  const reservation = lim.reserve();
  if (!reservation.ok) return json(request, env, 429, { error: reservation.reason });

  let out;
  if (provider === "mock") {
    try {
      out = mockGenerate(body);
      lim.settle(out.usage.units);
    } catch (e) {
      lim.settle(0, true);
      return json(request, env, 503, { error: "provider_error" });
    }
  } else {
    // One fixed model (R20b, user decision): no fallback provider.
    const meta = { provider, model: ps.model, prompt: promptFor(ps, body), npc: body.npc_id, request_id: body.request_id };
    let best;
    try {
      best = await generateBest(body, env, provider, ps, meta);
    } catch (e) {
      const code = e instanceof ProviderError ? e.code : "provider_error";
      lim.settle(0, true);
      log({ route: "upstream", provider, model: ps.model, error: code, timing: e?.detail?.timing || null, attempts: e?.attempts || null });
      evalLog(env, ps, body, { error: code, detail: { ...(e?.detail || {}), attempts: e?.attempts || null } });
      return json(request, env, code === "rate_limited" ? 429 : 503, { error: "provider_unavailable" });
    }
    if (best.refused) {
      lim.settle(0, true);
      return json(request, env, 429, { error: best.refused });
    }
    out = best.out;
    lim.settle(1);
  }
  const response = shapeResponse(body, out);
  if (ps) evalLog(env, ps, body, { out, response });
  const bad = validateDialogueResponse(response);
  if (bad) return json(request, env, 503, { error: "invalid_model_output" });
  return json(request, env, 200, response);
}

// R24 (user decision: tokens are no constraint, reply quality is): a reply is
// the first ACCEPTABLE answer of up to MAX_ATTEMPTS calls to the one model.
// - A call still running after HEDGE_AFTER_MS gets an identical twin: the
//   median SenseNova answer takes ~5.7 s and 90% finish within ~8 s (R24
//   evaluation, 281 calls), but some reason for 30 s or more (Round 20: 42 of
//   662), and a fresh call is usually quick.
// - A call that fails (network, reasoning overrun, timeout) or whose answer is
//   unusable (nothing parsable, a line that stops mid-sentence, or a line that
//   would give away a secret the NPC may not tell) is asked again instead of
//   showing a non-answer or half a sentence.
// - A call refused for the provider's rate (SenseNova "rpm exhausted") is
//   asked again after a pause (RATE_RETRY_MS, then twice that), while the
//   reply's time allows: the limit is per minute and soon free again.
// Each call reserves and settles its own budget attempt; a call cancelled
// because its twin answered first is settled as "hedge_cancelled".
export const HEDGE_AFTER_MS = 8000;
export const MAX_ATTEMPTS = 3;
const MIN_LEFT_MS = 3000;
// A finished line ends like a sentence. Of 1171 logged real replies (R20-R24)
// exactly one did not: "…也签了名。可" (the model stopped mid-sentence).
const FINISHED = /[。！？…!?.~～」』”"'）)—]\s*$/;
export const RATE_RETRY_MS = 3000;
const NO_RETRY = ["auth_rejected", "quota_exhausted", "insufficient_balance", "no_key", "unknown_provider", "input_too_large"];

async function generateBest(body, env, provider, ps, meta) {
  const deadline = Date.now() + ps.timeoutMs;
  const hedgeMs = Number(env.HEDGE_AFTER_MS ?? HEDGE_AFTER_MS);  // server env only (tests, tuning)
  const known = body.context.known_claim_ids || [];
  const running = new Map();  // n -> { ctrl, promise }
  const attempts = [];
  let started = 0;
  let lastLaunch = 0;
  let lastErr = null;
  let fallback = null;
  let best = null;
  let refused = null;
  let noTwin = false;  // no further call possible (attempts, time or budget)
  let pauseMs = 0;  // set after a rate limit: wait this long before the next call
  let rateHits = 0;
  const settleBudget = (n, r, outcome) => {
    const u = r.out ? r.out.usage : r.err?.detail?.usage || {};
    const code = r.out ? (outcome === "ok" ? "" : outcome) : outcome;
    env.TOKEN_BUDGET.settle({ ...meta, ok: Boolean(r.out), code, prompt_tokens: u.prompt_tokens || 0, completion_tokens: u.completion_tokens || 0,
      reasoning_tokens: u.reasoning_tokens || 0, cached_tokens: u.cached_tokens || 0, ms: Date.now() - r.t0 });
    attempts.push({ n, ms: Date.now() - r.t0, outcome });
  };
  const launch = () => {
    const left = deadline - Date.now();
    if (started >= MAX_ATTEMPTS || (started > 0 && left < MIN_LEFT_MS)) {  // the first call always runs
      noTwin = true;
      return false;
    }
    const tb = env.TOKEN_BUDGET.reserve();
    if (!tb.ok) {
      refused = refused || tb.reason;
      noTwin = true;
      return false;
    }
    const n = ++started;
    const ctrl = new AbortController();
    const t0 = Date.now();
    lastLaunch = t0;
    const promise = openaiGenerate(body, env, provider, { signal: ctrl.signal, timeoutMs: left })
      .then((out) => ({ n, out, t0 }), (err) => ({ n, err, t0 }));
    running.set(n, { ctrl, promise });
    return true;
  };
  if (!launch()) return { refused };
  while (running.size) {
    const waitMs = noTwin ? null : Math.max(0, lastLaunch + hedgeMs - Date.now());
    let timer = null;
    const tick = waitMs === null ? null : new Promise((res) => { timer = setTimeout(() => res(null), waitMs); });
    const r = await Promise.race([...[...running.values()].map((x) => x.promise), ...(tick ? [tick] : [])]);
    clearTimeout(timer);
    if (r === null) {  // still nothing after HEDGE_AFTER_MS: start a twin
      launch();
      continue;
    }
    if (handle(r)) return finish();
    if (pauseMs && !running.size) {
      const wait = Math.min(pauseMs, deadline - Date.now() - MIN_LEFT_MS);
      pauseMs = 0;
      if (wait > 0) {
        await new Promise((res) => setTimeout(res, wait));
        launch();
      }
    }
  }
  if (fallback) return finish(fallback);
  const e = lastErr instanceof ProviderError ? lastErr : new ProviderError("provider_error", 503);
  e.attempts = attempts;
  throw e;

  // true when r is the answer to keep
  function handle(r) {
    running.delete(r.n);
    if (r.err) {
      const code = r.err instanceof ProviderError ? r.err.code : "provider_error";
      settleBudget(r.n, r, code);
      lastErr = r.err;
      if (code === "rate_limited") {
        rateHits += 1;
        pauseMs = Number(env.RATE_RETRY_MS ?? RATE_RETRY_MS) * rateHits;
        return false;
      }
      if (NO_RETRY.includes(code)) {
        for (const [, x] of running) x.ctrl.abort();
        return false;
      }
      if (!running.size) launch();
      return false;
    }
    const speech = typeof r.out.speech === "string" ? r.out.speech : "";
    const why = !r.out.parse_ok || !speech ? "retry_unusable" : leaksSecret(speech, known) ? "retry_secret"
      : !FINISHED.test(speech) ? "retry_unfinished" : "ok";
    settleBudget(r.n, r, why);
    if (why === "ok") {
      best = r.out;
      return true;
    }
    fallback = fallback || r.out;
    if (!running.size) launch();
    return false;
  }

  function finish(out = best) {
    // The twins still running are cancelled; their budget attempts settle when they stop.
    for (const [n, x] of running) {
      x.ctrl.abort();
      x.promise.then((r) => settleBudget(n, r, "hedge_cancelled"));
    }
    running.clear();
    return { out: { ...out, attempts } };
  }
}

/** Local evaluation log (dev server only; never in the deployed Worker): the
 * exact upstream messages, the raw model text, and the shaped result. */
function evalLog(env, ps, req, { out, response, error, detail }) {
  if (typeof env.EVAL_LOG !== "function") return;
  env.EVAL_LOG({
    request_id: req.request_id, npc_id: req.npc_id, provider: ps.id, model: ps.model, prompt: promptFor(ps, req), settings: publicSettings(ps),
    player_text: req.player_text, context: req.context, messages: buildMessages(req, promptFor(ps, req)),
    error: error || null, raw: out ? out.raw : null, reasoning_text: out ? out.reasoning_text : null, parse_ok: out ? out.parse_ok : false, from_reasoning: out ? Boolean(out.from_reasoning) : false,
    raw_proposals: out ? out.proposals : [], usage: out ? out.usage : null, ms: out ? out.ms : 0,
    timing: out ? out.timing : detail?.timing || null, upstream_detail: detail || null,
    upstream_params: out ? out.upstream_params : detail?.upstream_params || null,
    shaped: response || null, attempts: out ? out.attempts || null : detail?.attempts || null,
  });
}

/** Server-side post-processing of raw provider output. */
export function shapeResponse(req, out) {
  const known = req.context.known_claim_ids || [];
  const allowedTemplates = req.context.allowed_template_ids || [];
  let speech = typeof out.speech === "string" ? out.speech.slice(0, 800) : "";
  if (!speech || leaksSecret(speech, known)) {
    speech = req.context.locale === "zh_CN" ? "……（对方没有回答这个问题。）" : "…(They don't answer that.)";
  }
  const proposals = [];
  for (const p of Array.isArray(out.proposals) ? out.proposals : []) {
    if (proposals.length >= 4) break;
    // Event ids are assigned server-side; the model never chooses them.
    const shaped = { ...p, event_id: `${req.request_id}:p${proposals.length}` };
    if (!validProposal(shaped)) continue;
    if (shaped.kind === "action_plan" && !allowedTemplates.includes(shaped.template_id)) continue;
    if (shaped.kind === "remember_event" && leaksSecret(shaped.summary, known)) continue;
    proposals.push(shaped);
  }
  const shapedOut = { schema_version: 1, request_id: req.request_id, reference_revision: req.context.story_revision, speech, proposals };
  // R17: the model's structured decision, if well-formed; otherwise none is
  // sent and the game treats the reply conservatively (no plan, no promise).
  const d = out.decision && typeof out.decision === "object" ? { kind: out.decision.kind } : null;
  if (d && validDecision(d)) shapedOut.decision = d;
  return shapedOut;
}

export default {
  async fetch(request, env) {
    const started = Date.now();
    const url = new URL(request.url);
    let res;
    if (request.method === "OPTIONS") {
      res = new Response(null, { status: 204, headers: corsHeaders(request, env) });
    } else if (url.pathname === "/v1/status" && request.method === "GET") {
      const ps = REAL_PROVIDERS.includes(env.AI_PROVIDER) ? providerSettings(env, env.AI_PROVIDER) : null;
      res = json(request, env, 200, { available: Boolean(env.SESSION_SECRET), provider: env.AI_PROVIDER || "mock", schema_version: 1, version: VERSION,
        ...(ps ? { model: ps.model, prompt: ps.prompt, prompt_en: ps.promptEn,
          // The client waits as long as this gateway allows its upstream call.
          timeout_hint_sec: Math.ceil(ps.timeoutMs / 1000) + 5 } : {}) });
    } else if (url.pathname === "/v1/session" && request.method === "POST") {
      res = await handleSession(request, env);
    } else if (url.pathname === "/v1/npc/dialogue" && request.method === "POST") {
      res = await handleDialogue(request, env);
    } else if ((url.pathname === "/v1/npc/decide" || url.pathname === "/v1/npc/summarize") && request.method === "POST") {
      res = json(request, env, 501, { error: "not_implemented" });
    } else {
      res = json(request, env, 404, { error: "not_found" });
    }
    log({ route: url.pathname, method: request.method, status: res.status, ms: Date.now() - started });
    return res;
  },
};
