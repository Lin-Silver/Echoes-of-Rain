// Echoes of Rain — game-specific AI gateway (Cloudflare Worker).
// NOT a generic LLM proxy: fixed routes, fixed NPC set, server-owned prompts,
// whitelisted request fields, pre-call rate/budget gates, output validation.
//
// Env (wrangler vars / secrets):
//   SESSION_SECRET (secret, required)    AI_PROVIDER ("mock" only for now)
//   ALLOWED_ORIGINS (comma list)          TOKEN_TTL_SEC (default 900)
//   BUDGET_UNITS (default 500)            TURNSTILE_REQUIRED ("true" to enforce)
//   TURNSTILE_SECRET (secret)

import { validateDialogueRequest, validateDialogueResponse, validProposal } from "./contract.js";
import { leaksSecret } from "./knowledge.js";
import { mockGenerate } from "./mock_provider.js";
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
  if ((env.AI_PROVIDER || "mock") !== "mock") return json(request, env, 503, { error: "provider_not_configured" });
  const reservation = lim.reserve();
  if (!reservation.ok) return json(request, env, 429, { error: reservation.reason });

  let out;
  try {
    out = mockGenerate(body);
    lim.settle(out.usage.units);
  } catch (e) {
    lim.settle(0, true);
    return json(request, env, 503, { error: "provider_error" });
  }
  const response = shapeResponse(body, out);
  const bad = validateDialogueResponse(response);
  if (bad) return json(request, env, 503, { error: "invalid_model_output" });
  return json(request, env, 200, response);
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
  return { schema_version: 1, request_id: req.request_id, reference_revision: req.context.story_revision, speech, proposals };
}

export default {
  async fetch(request, env) {
    const started = Date.now();
    const url = new URL(request.url);
    let res;
    if (request.method === "OPTIONS") {
      res = new Response(null, { status: 204, headers: corsHeaders(request, env) });
    } else if (url.pathname === "/v1/status" && request.method === "GET") {
      res = json(request, env, 200, { available: Boolean(env.SESSION_SECRET), provider: env.AI_PROVIDER || "mock", schema_version: 1, version: VERSION });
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
