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
//   AI_FALLBACK_PROVIDER (optional) tried after a fast primary failure; it
//                                        needs its own FALLBACK_TOKEN_BUDGET.
//   ALLOWED_ORIGINS (comma list)          TOKEN_TTL_SEC (default 900)
//   BUDGET_UNITS (default 500)            TURNSTILE_REQUIRED ("true" to enforce)
//   TURNSTILE_SECRET (secret)

import { validateDialogueRequest, validateDialogueResponse, validProposal, validDecision } from "./contract.js";
import { leaksSecret } from "./knowledge.js";
import { mockGenerate } from "./mock_provider.js";
import { buildMessages } from "./prompts.js";
import { openaiGenerate, providerSettings, publicSettings, ProviderError, REAL_PROVIDERS } from "./openai_provider.js";
import { issueToken, verifyToken } from "./session.js";
import { Limits } from "./limits.js";

export const VERSION = "0.1.0";
// Largest legal request (12 CJK memory summaries + 48 event ids + text) is ~20 KB.
const MAX_BODY = 32 * 1024;
let limits = null;
// Provider failures that return fast and spend nothing (see handleDialogue).
const FAST_FAILURES = ["upstream_overloaded", "rate_limited", "insufficient_balance", "quota_exhausted", "auth_rejected", "no_key"];
// Not fast, but nothing usable came back and the client still waits long
// enough for the (fast) fallback: a reasoning model that used up its limit.
const RECOVERABLE = [...FAST_FAILURES, "reasoning_overrun"];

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
  let used = null;
  if (provider === "mock") {
    try {
      out = mockGenerate(body);
      lim.settle(out.usage.units);
    } catch (e) {
      lim.settle(0, true);
      return json(request, env, 503, { error: "provider_error" });
    }
  } else {
    // Primary, then (R20) the fallback provider, which is tried only after a
    // failure that came back fast and spent nothing: overloaded, throttled, no
    // balance / quota, rejected key, or a stopped / exhausted budget. A
    // timeout never falls back: a second wait would outlast the player's.
    const chain = [{ id: provider, ps, budget: env.TOKEN_BUDGET }];
    const fb = env.AI_FALLBACK_PROVIDER;
    if (fb && fb !== provider && REAL_PROVIDERS.includes(fb) && env.FALLBACK_TOKEN_BUDGET) {
      const fps = providerSettings(env, fb);
      if (fps.key && fps.model) chain.push({ id: fb, ps: fps, budget: env.FALLBACK_TOKEN_BUDGET });
    }
    let last = null;
    for (const [i, c] of chain.entries()) {
      const tb = c.budget.reserve();
      if (!tb.ok) {
        last = { status: 429, error: tb.reason };
        continue;
      }
      const meta = { provider: c.id, model: c.ps.model, prompt: c.ps.prompt, npc: body.npc_id, request_id: body.request_id, fallback: i > 0 };
      try {
        out = await openaiGenerate(body, env, c.id);
        c.budget.settle({ ...meta, ok: true, prompt_tokens: out.usage.prompt_tokens, completion_tokens: out.usage.completion_tokens,
          reasoning_tokens: out.usage.reasoning_tokens, cached_tokens: out.usage.cached_tokens, ms: out.ms });
        used = c;
        break;
      } catch (e) {
        const code = e instanceof ProviderError ? e.code : "provider_error";
        c.budget.settle({ ...meta, ok: false, code, ms: e?.detail?.timing?.total_ms || 0,
          prompt_tokens: e?.detail?.usage?.prompt_tokens || 0, completion_tokens: e?.detail?.usage?.completion_tokens || 0 });
        log({ route: "upstream", provider: c.id, model: c.ps.model, error: code, timing: e?.detail?.timing || null });
        evalLog(env, c.ps, body, { error: code, detail: e?.detail || null });
        last = { status: code === "rate_limited" ? 429 : 503, error: "provider_unavailable" };
        if (!RECOVERABLE.includes(code)) break;
      }
    }
    if (!used) {
      lim.settle(0, true);
      return json(request, env, last ? last.status : 503, { error: last ? last.error : "provider_unavailable" });
    }
    lim.settle(1);
  }
  const response = shapeResponse(body, out);
  if (used) evalLog(env, used.ps, body, { out, response, fallback: used.id !== provider });
  const bad = validateDialogueResponse(response);
  if (bad) return json(request, env, 503, { error: "invalid_model_output" });
  return json(request, env, 200, response);
}

/** Local evaluation log (dev server only; never in the deployed Worker): the
 * exact upstream messages, the raw model text, and the shaped result. */
function evalLog(env, ps, req, { out, response, error, detail, fallback }) {
  if (typeof env.EVAL_LOG !== "function") return;
  env.EVAL_LOG({ fallback: Boolean(fallback),
    request_id: req.request_id, npc_id: req.npc_id, provider: ps.id, model: ps.model, prompt: ps.prompt, settings: publicSettings(ps),
    player_text: req.player_text, context: req.context, messages: buildMessages(req, ps.prompt),
    error: error || null, raw: out ? out.raw : null, reasoning_text: out ? out.reasoning_text : null, parse_ok: out ? out.parse_ok : false, from_reasoning: out ? Boolean(out.from_reasoning) : false,
    raw_proposals: out ? out.proposals : [], usage: out ? out.usage : null, ms: out ? out.ms : 0,
    timing: out ? out.timing : detail?.timing || null, upstream_detail: detail || null,
    upstream_params: out ? out.upstream_params : detail?.upstream_params || null,
    shaped: response || null,
  });
}

function fallbackTimeout(env) {
  const fb = env.AI_FALLBACK_PROVIDER;
  return fb && REAL_PROVIDERS.includes(fb) && fb !== env.AI_PROVIDER && env.FALLBACK_TOKEN_BUDGET ? providerSettings(env, fb).timeoutMs : 0;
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
        ...(ps ? { model: ps.model, prompt: ps.prompt,
          // The client waits as long as this gateway allows its upstream call
          // (with a fallback: a fast primary failure, then the fallback's call).
          timeout_hint_sec: Math.ceil(Math.max(ps.timeoutMs, fallbackTimeout(env)) / 1000) + (fallbackTimeout(env) ? 10 : 5) } : {}) });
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
