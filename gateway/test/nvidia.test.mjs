// NVIDIA provider path, offline: a fake upstream (globalThis.fetch is
// replaced), a temporary budget file. No network, no real key.
import { test, beforeEach, afterEach } from "node:test";
import assert from "node:assert/strict";
import { readFileSync, mkdtempSync, existsSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import worker, { resetLimits } from "../src/worker.js";
import { buildMessages, parseModelJson } from "../src/prompts.js";
import { FileBudget } from "../src/budget_file.mjs";
import { validateDialogueRequest } from "../src/contract.js";

const fixture = JSON.parse(readFileSync(new URL("../../fixtures/ai_npc_cases.json", import.meta.url), "utf8"));
const realFetch = globalThis.fetch;
let upstream = [];
let dir;

function env(extra = {}) {
  return {
    SESSION_SECRET: "test-secret-0123456789abcdef", AI_PROVIDER: "nvidia", ALLOWED_ORIGINS: "",
    NVIDIA_API_KEY: "FAKE-UPSTREAM-KEY-FOR-TESTS", NVIDIA_MODEL: "test/model", NVIDIA_PROMPT: "zh-v2",
    TOKEN_BUDGET: new FileBudget(join(dir, "budget.json"), { max_attempts: 5, max_input_tokens: 3000, max_output_tokens: 400, max_total_tokens: 20000, timeout_ms: 2000 }),
    ...extra,
  };
}

function fakeUpstream(fn) {
  globalThis.fetch = async (url, opts) => {
    if (String(url).startsWith("https://integrate.api.nvidia.com/")) {
      upstream.push({ url: String(url), headers: opts.headers, body: JSON.parse(opts.body) });
      return fn(upstream.length);
    }
    return realFetch(url, opts);
  };
}

// A streamed (SSE) upstream answer: a reasoning delta, the content in two parts, usage.
const ok = (content) => {
  const half = Math.floor(content.length / 2);
  const ev = [
    { choices: [{ delta: { reasoning_content: "想一想" } }] },
    { choices: [{ delta: { content: content.slice(0, half) } }] },
    { choices: [{ delta: { content: content.slice(half) } }] },
    { choices: [], usage: { prompt_tokens: 900, completion_tokens: 60 } },
  ];
  const body = ev.map((e) => "data: " + JSON.stringify(e) + "\n\n").join("") + "data: [DONE]\n\n";
  return new Response(body, { status: 200, headers: { "Content-Type": "text/event-stream" } });
};

async function dialogue(e, body) {
  const s = await worker.fetch(new Request("http://gw/v1/session", { method: "POST", body: "{}" }), e);
  const token = (await s.json()).token;
  return worker.fetch(new Request("http://gw/v1/npc/dialogue", {
    method: "POST", headers: { Authorization: "Bearer " + token, "Content-Type": "application/json" }, body: JSON.stringify(body),
  }), e);
}

function req(ctx = {}) {
  const b = structuredClone(fixture.dialogue_request);
  b.npc_id = "NPC_LING";
  b.context.locale = "zh_CN";
  b.context.known_claim_ids = ["CLAIM_CHE_MISSING"];
  b.context.heard_claims = [{ claim_id: "CLAIM_CHE_SAID_OLD_TOWER", from: "NPC_QI" }];
  Object.assign(b.context, ctx);
  b.request_id = "req-" + Math.random().toString(16).slice(2, 12);
  return b;
}

beforeEach(() => {
  resetLimits({ perSessionPerMin: 50, sessionsPerIpPerMin: 100, budgetUnits: 500 });
  upstream = [];
  dir = mkdtempSync(join(tmpdir(), "eor-nv-"));
});
afterEach(() => { globalThis.fetch = realFetch; });

test("heard_claims passes the request contract; bad entries do not", () => {
  assert.equal(validateDialogueRequest(req()), null);
  assert.equal(validateDialogueRequest(req({ heard_claims: [{ claim_id: "CLAIM_X", from: "SOMEONE" }] })), "bad_heard_claim");
});

test("the prompt holds only allowed knowledge, hearsay is labelled, the key stays server-side", async () => {
  fakeUpstream(() => ok('{"speech":"我去问问祈。","proposals":[]}'));
  const r = await dialogue(env(), req());
  assert.equal(r.status, 200);
  const sent = upstream[0];
  assert.equal(sent.headers.Authorization, "Bearer FAKE-UPSTREAM-KEY-FOR-TESTS");
  assert.equal(sent.body.model, "test/model");
  assert.equal(sent.body.max_tokens, 400);
  const text = sent.body.messages.map((m) => m.content).join("\n");
  assert.ok(text.includes("阿澈已失踪两天"), "a known claim");
  assert.ok(text.includes("听祈说：阿澈说过要去检查旧钟塔"), "hearsay with its source");
  assert.ok(!text.includes("维护舱"), "a secret the NPC does not hold never goes upstream");
  const body = await r.json();
  assert.ok(!JSON.stringify(body).includes("FAKE-UPSTREAM-KEY"), "the key is not in the response");
});

test("model output is shaped: illegal proposals dropped, event ids server-side, secrets replaced", async () => {
  fakeUpstream(() => ok('```json\n{"speech":"阿澈被困在维护舱里。","proposals":[{"kind":"trust_delta","event_id":"x","delta":50,"reason":"r"},{"kind":"action_plan","template_id":"EV_LING_NOTE","steps":[{"action_id":"MOVE_TO_KNOWN_LOCATION","target_id":"TOWN_LIBRARY"}]},{"kind":"action_plan","template_id":"EV_NOT_ALLOWED","steps":[{"action_id":"LEAVE_NOTE","target_id":"TOWN_LIBRARY"}]}]}\n```'));
  const r = await dialogue(env(), req());
  const body = await r.json();
  assert.ok(!body.speech.includes("维护舱"), "leaked secret replaced");
  assert.equal(body.proposals.length, 1, "only the legal plan survives");
  assert.match(body.proposals[0].event_id, /^req-.*:p0$/);
});

test("budget: reserved before the call, stops on auth rejection and on repeated rate limits", async () => {
  const e = env();
  fakeUpstream(() => new Response("{}", { status: 401 }));
  assert.equal((await dialogue(e, req())).status, 503);
  assert.equal(e.TOKEN_BUDGET.s.stopped, "auth_rejected");
  const n = upstream.length;
  const r = await dialogue(e, req());
  assert.equal(r.status, 429, "no upstream call after an auth rejection");
  assert.equal(upstream.length, n);
  const e2 = env({ RATE_RETRY_MS: "5", TOKEN_BUDGET: new FileBudget(join(dir, "b2.json"), { max_attempts: 20, max_input_tokens: 3000, max_output_tokens: 400, max_total_tokens: 200000, timeout_ms: 2000 }) });
  fakeUpstream(() => new Response("{}", { status: 429 }));
  const before = upstream.length;
  // R24: a rate limit is asked again after a pause (three calls per request), so the sticky stop
  // needs ten in a row: three requests (nine calls) do not trip it, the tenth call does.
  for (let i = 0; i < 3; i++) assert.equal((await dialogue(e2, req())).status, 429);
  assert.equal(upstream.length - before, 9);
  assert.equal(e2.TOKEN_BUDGET.s.stopped, null, "nine in a row: not yet");
  await dialogue(e2, req());
  assert.equal(e2.TOKEN_BUDGET.s.stopped, "rate_limited_10x");
  assert.equal(upstream.length - before, 10, "and no call after the stop");
  assert.ok(!readFileSync(join(dir, "budget.json"), "utf8").includes("FAKE-UPSTREAM-KEY"), "no key in the budget file");
});

test("budget: attempt cap and token cap", async () => {
  const e = env({ TOKEN_BUDGET: new FileBudget(join(dir, "b3.json"), { max_attempts: 2, max_input_tokens: 3000, max_output_tokens: 400, max_total_tokens: 20000, timeout_ms: 2000 }) });
  fakeUpstream(() => ok('{"speech":"嗯。","proposals":[]}'));
  assert.equal((await dialogue(e, req())).status, 200);
  assert.equal((await dialogue(e, req())).status, 200);
  const r = await dialogue(e, req());
  assert.equal(r.status, 429);
  assert.equal((await r.json()).error, "budget_exhausted");
  assert.equal(upstream.length, 2);
  const e4 = env({ TOKEN_BUDGET: new FileBudget(join(dir, "b4.json"), { max_attempts: 9, max_input_tokens: 3000, max_output_tokens: 400, max_total_tokens: 3000, timeout_ms: 2000 }) });
  assert.equal((await dialogue(e4, req())).status, 429, "worst case would exceed the token cap: refused before calling");
});

test("the deployed Worker (no injected budget) refuses the real provider", async () => {
  fakeUpstream(() => ok("{}"));
  const e = env();
  delete e.TOKEN_BUDGET;
  const r = await dialogue(e, req());
  assert.equal(r.status, 503);
  assert.equal(upstream.length, 0);
});

test("parse tolerates fences and refuses non-JSON", () => {
  assert.deepEqual(parseModelJson('```json\n{"speech":"a","proposals":[]}\n```'), { speech: "a", proposals: [] });
  assert.equal(parseModelJson("just talking"), null);
  assert.ok(buildMessages(req(), "zh-v1")[0].content.includes("铃"));
});

test("every prompt version keeps secrets out and labels hearsay; the player text is only the user turn", () => {
  for (const v of ["zh-v1", "zh-v2", "zh-v3"]) {
    const m = buildMessages(req({}), v);
    assert.equal(m.length, 2);
    assert.equal(m[0].role, "system");
    assert.ok(!m[0].content.includes("维护舱") && !m[0].content.includes("简化了保护回路"), v + ": no secret upstream");
    assert.ok(m[0].content.includes("听祈说"), v + ": hearsay keeps its source");
    assert.ok(m[1].content.startsWith("璃安对你说："), v + ": player text in the user turn");
  }
  assert.ok(buildMessages(req(), "zh-v3")[0].content.includes("第一个字符就是{"));
});

test("per-model request fields (reasoning off) reach the upstream body and are logged without the key", async () => {
  const logged = [];
  const off = '{"chat_template_kwargs":{"enable_thinking":false,"thinking":false},"reasoning_effort":"low"}';
  fakeUpstream(() => ok('{"speech":"嗯。","proposals":[]}'));
  const r = await dialogue(env({ NVIDIA_EXTRA_BODY: off, EVAL_LOG: (e) => logged.push(e) }), req());
  assert.equal(r.status, 200);
  const body = upstream[0].body;
  assert.deepEqual(body.chat_template_kwargs, { enable_thinking: false, thinking: false });
  assert.equal(body.reasoning_effort, "low");
  assert.deepEqual(logged[0].upstream_params.chat_template_kwargs, { enable_thinking: false, thinking: false }, "logged as sent");
  assert.ok(!JSON.stringify(logged[0]).includes("FAKE-UPSTREAM-KEY"), "no key in the log");
});
