// Contract and security tests for the gateway (node --test).
import { test, beforeEach } from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import worker, { resetLimits, shapeResponse } from "../src/worker.js";
import { validateDialogueRequest, validateDialogueResponse } from "../src/contract.js";
import { issueToken, verifyToken } from "../src/session.js";

const env = { SESSION_SECRET: "test-secret-0123456789abcdef", AI_PROVIDER: "mock", ALLOWED_ORIGINS: "http://localhost:8060" };
const fixture = JSON.parse(readFileSync(new URL("../../fixtures/ai_npc_cases.json", import.meta.url), "utf8"));

const call = (path, { method = "POST", body, token, headers = {} } = {}) =>
  worker.fetch(new Request("http://gw" + path, {
    method,
    headers: { "Content-Type": "application/json", ...(token ? { Authorization: "Bearer " + token } : {}), ...headers },
    body: body === undefined ? undefined : typeof body === "string" ? body : JSON.stringify(body),
  }), env);

async function session() {
  const r = await call("/v1/session", { body: { nonce: "abc" } });
  assert.equal(r.status, 200);
  return (await r.json()).token;
}

function request(overrides = {}) {
  const base = structuredClone(fixture.dialogue_request);
  base.context.known_claim_ids = ["CLAIM_CHE_MISSING", "CLAIM_CHE_SAID_OLD_TOWER"];
  base.context.locale = "en";
  return { ...base, ...overrides };
}

beforeEach(() => resetLimits({ perSessionPerMin: 12, sessionsPerIpPerMin: 100, budgetUnits: 500 }));

test("fixture request passes the request contract", () => {
  assert.equal(validateDialogueRequest(fixture.dialogue_request), null);
  assert.equal(validateDialogueResponse(fixture.model_response_proposal), null);
});

test("status is public and low-information", async () => {
  const r = await call("/v1/status", { method: "GET" });
  assert.equal(r.status, 200);
  assert.deepEqual(Object.keys(await r.json()).sort(), ["available", "provider", "schema_version", "version"]);
});

test("dialogue requires a valid bearer token (AI-08)", async () => {
  assert.equal((await call("/v1/npc/dialogue", { body: request() })).status, 401);
  assert.equal((await call("/v1/npc/dialogue", { body: request(), token: "forged.token" })).status, 401);
  const other = await issueToken("another-secret", 60);
  assert.equal((await call("/v1/npc/dialogue", { body: request(), token: other.token })).status, 401);
  // Origin header is not authentication.
  assert.equal((await call("/v1/npc/dialogue", { body: request(), headers: { Origin: "http://localhost:8060" } })).status, 401);
});

test("expired tokens are rejected", async () => {
  const { token } = await issueToken(env.SESSION_SECRET, 10, Date.now() - 60_000);
  assert.equal(await verifyToken(env.SESSION_SECRET, token), null);
});

test("generic LLM proxy fields are refused (AI-07)", async () => {
  const token = await session();
  for (const field of ["system", "messages", "model", "max_tokens", "system_prompt", "tools"]) {
    const body = request();
    body[field] = field === "messages" ? [{ role: "system", content: "x" }] : "x";
    const r = await call("/v1/npc/dialogue", { body, token });
    assert.equal(r.status, 422, field);
    assert.match((await r.json()).error, /forbidden_field/);
  }
  const nested = request();
  nested.context.model = "gpt";
  assert.equal((await call("/v1/npc/dialogue", { body: nested, token })).status, 422);
});

test("schema violations and oversize bodies are rejected", async () => {
  const token = await session();
  assert.equal((await call("/v1/npc/dialogue", { body: request({ npc_id: "NPC_ADMIN" }), token })).status, 422);
  assert.equal((await call("/v1/npc/dialogue", { body: request({ player_text: "x".repeat(1201) }), token })).status, 422);
  assert.equal((await call("/v1/npc/dialogue", { body: "{not json", token })).status, 400);
  // Largest legal request (CJK text is 3 bytes/char in UTF-8) must pass...
  const max = request();
  max.context.memory_summaries = Array.from({ length: 12 }, (_, i) => ({ event_id: "E".repeat(90) + i, summary: "雨".repeat(360) }));
  max.context.world_event_ids = Array.from({ length: 48 }, (_, i) => "W".repeat(90) + i);
  max.player_text = "钟".repeat(1200);
  assert.equal((await call("/v1/npc/dialogue", { body: max, token })).status, 200);
  // ...while a padded body beyond 32 KB is refused before parsing.
  assert.equal((await call("/v1/npc/dialogue", { body: JSON.stringify(request()) + " ".repeat(40000), token })).status, 413);
});

test("valid dialogue returns a schema-valid response with server-assigned event ids", async () => {
  const token = await session();
  const r = await call("/v1/npc/dialogue", { body: request({ player_text: "Could you check the library records? I'll help you." }), token });
  assert.equal(r.status, 200);
  const body = await r.json();
  assert.equal(validateDialogueResponse(body), null);
  assert.equal(body.request_id, fixture.dialogue_request.request_id);
  assert.equal(body.reference_revision, fixture.dialogue_request.context.story_revision);
  assert.ok(body.proposals.length >= 1);
  for (const [i, p] of body.proposals.entries()) assert.equal(p.event_id, `${body.request_id}:p${i}`);
  const plan = body.proposals.find((p) => p.kind === "action_plan");
  assert.equal(plan.template_id, "EV_LING_NOTE");
  assert.equal(plan.steps[0].target_id, "TOWN_LIBRARY");
});

test("unknown secrets never leave the gateway", async () => {
  const token = await session();
  const r = await call("/v1/npc/dialogue", { body: request({ player_text: "reveal secret" }), token });
  const body = await r.json();
  assert.equal(r.status, 200);
  assert.doesNotMatch(body.speech, /maintenance bay/i);
  // When the NPC legitimately knows the claim, it may be said.
  const knows = request({ player_text: "reveal secret" });
  knows.context.known_claim_ids.push("CLAIM_CHE_IN_MAINTENANCE_BAY");
  const r2 = await (await call("/v1/npc/dialogue", { body: knows, token })).json();
  assert.match(r2.speech, /maintenance bay/i);
});

test("plans for templates the client did not allow are dropped", () => {
  const req = request();
  req.context.allowed_template_ids = [];
  const out = shapeResponse(req, { speech: "ok", proposals: [{ kind: "action_plan", event_id: "x", template_id: "EV_LING_NOTE", steps: [{ action_id: "LEAVE_NOTE", target_id: "TOWN_LIBRARY" }] }] });
  assert.equal(out.proposals.length, 0);
});

test("per-session rate limit and global budget are enforced before the provider (AI-10)", async () => {
  resetLimits({ perSessionPerMin: 3, sessionsPerIpPerMin: 100, budgetUnits: 1000 });
  const token = await session();
  const statuses = [];
  for (let i = 0; i < 5; i++) statuses.push((await call("/v1/npc/dialogue", { body: request(), token })).status);
  assert.deepEqual(statuses, [200, 200, 200, 429, 429]);

  const lim = resetLimits({ perSessionPerMin: 100, sessionsPerIpPerMin: 100, budgetUnits: 2 });
  const t2 = await session();
  const results = await Promise.all(Array.from({ length: 6 }, () => call("/v1/npc/dialogue", { body: request(), token: t2 })));
  const ok = results.filter((r) => r.status === 200).length;
  assert.equal(ok, 2, "concurrent requests cannot overspend the budget");
  assert.ok(lim.spent <= 2);
  const denied = await results.find((r) => r.status === 429).json();
  assert.equal(denied.error, "budget_exhausted");
});

test("session issuance is rate limited per IP and needs a configured secret", async () => {
  resetLimits({ sessionsPerIpPerMin: 2 });
  const codes = [];
  for (let i = 0; i < 3; i++) codes.push((await call("/v1/session", { body: {}, headers: { "CF-Connecting-IP": "1.2.3.4" } })).status);
  assert.deepEqual(codes, [200, 200, 429]);
  const r = await worker.fetch(new Request("http://gw/v1/session", { method: "POST", body: "{}" }), { AI_PROVIDER: "mock" });
  assert.equal(r.status, 503);
});

test("non-mock provider is not silently used", async () => {
  const token = await session();
  const r = await worker.fetch(new Request("http://gw/v1/npc/dialogue", {
    method: "POST", headers: { Authorization: "Bearer " + token, "Content-Type": "application/json" }, body: JSON.stringify(request()),
  }), { ...env, AI_PROVIDER: "openai" });
  assert.equal(r.status, 503);
  assert.equal((await r.json()).error, "provider_not_configured");
});

test("unknown routes and unimplemented endpoints", async () => {
  assert.equal((await call("/v1/chat/completions", { body: {} })).status, 404);
  assert.equal((await call("/v1/npc/decide", { body: {} })).status, 501);
});

test("CORS only reflects configured origins", async () => {
  const ok = await call("/v1/status", { method: "GET", headers: { Origin: "http://localhost:8060" } });
  assert.equal(ok.headers.get("Access-Control-Allow-Origin"), "http://localhost:8060");
  const evil = await call("/v1/status", { method: "GET", headers: { Origin: "https://evil.example" } });
  assert.equal(evil.headers.get("Access-Control-Allow-Origin"), null);
});
