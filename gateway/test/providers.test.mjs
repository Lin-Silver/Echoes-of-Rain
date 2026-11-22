// Round 20: the OpenAI-compatible provider for Z.ai and SenseNova (and the
// NVIDIA path it replaced), offline: a fake upstream (globalThis.fetch is
// replaced), temporary budget files. No network, no real key.
import { test, beforeEach, afterEach } from "node:test";
import assert from "node:assert/strict";
import { readFileSync, mkdtempSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import worker, { resetLimits } from "../src/worker.js";
import { providerSettings, upstreamParams, PROVIDERS, fitMessages } from "../src/openai_provider.js";
import { FileBudget } from "../src/budget_file.mjs";

const fixture = JSON.parse(readFileSync(new URL("../../fixtures/ai_npc_cases.json", import.meta.url), "utf8"));
const realFetch = globalThis.fetch;
let upstream = [];
let dir;

const budget = (name, caps = {}) => new FileBudget(join(dir, name), { max_attempts: 5, max_input_tokens: 3000, max_output_tokens: 400, max_total_tokens: 20000, timeout_ms: 2000, ...caps });

function zaiEnv(extra = {}) {
  return {
    SESSION_SECRET: "test-secret-0123456789abcdef", AI_PROVIDER: "zai", ALLOWED_ORIGINS: "",
    ZAI_API_KEY: "FAKE-ZAI-KEY-FOR-TESTS", ZAI_MODEL: "glm-test", ZAI_PROMPT: "zh-v5", ZAI_THINKING: "disabled", ZAI_REASONING_EFFORT: "low", ZAI_JSON_MODE: "true",
    TOKEN_BUDGET: budget("zai.json"), ...extra,
  };
}

function snEnv(extra = {}) {
  return {
    SESSION_SECRET: "test-secret-0123456789abcdef", AI_PROVIDER: "sensenova", ALLOWED_ORIGINS: "",
    SENSENOVAAI_API_KEY: "FAKE-SN-KEY-FOR-TESTS", SENSENOVA_MODEL: "sensenova-test", SENSENOVA_PROMPT: "zh-v5", SENSENOVA_REASONING_EFFORT: "minimal",
    TOKEN_BUDGET: budget("sn.json"), ...extra,
  };
}

function fakeUpstream(fn) {
  globalThis.fetch = async (url, opts) => {
    upstream.push({ url: String(url), headers: opts.headers, body: JSON.parse(opts.body), signal: opts.signal });
    return fn(upstream.length, opts);
  };
}

// A streamed (SSE) answer: reasoning in `field`, the content in two parts, usage.
function sse(content, field, usage) {
  const half = Math.floor(content.length / 2);
  const ev = [
    { choices: [{ delta: { [field]: "SECRET-REASONING-TEXT" } }] },
    { choices: [{ delta: { content: content.slice(0, half) } }] },
    { choices: [{ delta: { content: content.slice(half) }, finish_reason: "stop" }] },
    { choices: [], usage },
  ];
  const body = ev.map((e) => "data: " + JSON.stringify(e) + "\n\n").join("") + "data: [DONE]\n\n";
  return new Response(body, { status: 200, headers: { "Content-Type": "text/event-stream", "x-ratelimit-remaining": "99" } });
}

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
  b.context.allowed_template_ids = ["EV_LING_NOTE"];
  Object.assign(b.context, ctx);
  b.request_id = "req-" + Math.random().toString(16).slice(2, 12);
  return b;
}

const ACCEPT = '{"speech":"好，我去图书馆问问祈。","decision":{"kind":"accept"},"proposals":[{"kind":"action_plan","template_id":"EV_LING_NOTE","steps":[{"action_id":"MOVE_TO_KNOWN_LOCATION","target_id":"TOWN_LIBRARY"},{"action_id":"ASK_KNOWN_NPC","target_id":"NPC_QI"}]}]}';

beforeEach(() => {
  resetLimits({ perSessionPerMin: 50, sessionsPerIpPerMin: 100, budgetUnits: 500 });
  upstream = [];
  dir = mkdtempSync(join(tmpdir(), "eor-prov-"));
});
afterEach(() => { globalThis.fetch = realFetch; });

test("zai: fixed endpoint, key from env, thinking / effort / json mode in the body, reasoning dropped", async () => {
  fakeUpstream(() => sse(ACCEPT, "reasoning_content", { prompt_tokens: 1200, completion_tokens: 90, prompt_tokens_details: { cached_tokens: 800 }, completion_tokens_details: { reasoning_tokens: 30 } }));
  const e = zaiEnv();
  const r = await dialogue(e, req());
  assert.equal(r.status, 200);
  const sent = upstream[0];
  assert.equal(sent.url, "https://api.z.ai/api/paas/v4/chat/completions");
  assert.equal(sent.headers.Authorization, "Bearer FAKE-ZAI-KEY-FOR-TESTS");
  assert.equal(sent.body.model, "glm-test");
  assert.deepEqual(sent.body.thinking, { type: "disabled" });
  assert.equal(sent.body.reasoning_effort, "low");
  assert.deepEqual(sent.body.response_format, { type: "json_object" });
  assert.equal(sent.body.stream, true);
  const body = await r.json();
  assert.ok(!JSON.stringify(body).includes("SECRET-REASONING"), "reasoning text never reaches the client");
  assert.ok(!JSON.stringify(body).includes("FAKE-ZAI-KEY"), "the key is not in the response");
  // The decision reaches the shaped reply (it was dropped before Round 20).
  assert.deepEqual(body.decision, { kind: "accept" });
  assert.equal(body.proposals.length, 1);
  const b = e.TOKEN_BUDGET.s;
  assert.equal(b.ok, 1);
  assert.equal(b.prompt_tokens, 1200);
  assert.equal(b.reasoning_tokens, 30);
  assert.equal(b.cached_tokens, 800);
  assert.equal(b.log[0].provider, "zai");
  assert.ok(!readFileSync(join(dir, "zai.json"), "utf8").includes("FAKE-ZAI-KEY"), "no key in the budget file");
});

test("sensenova: its endpoint and key variable, reasoning in `reasoning`, no thinking field, json mode as configured", async () => {
  fakeUpstream(() => sse(ACCEPT, "reasoning", { prompt_tokens: 1000, completion_tokens: 120, completion_tokens_details: { reasoning_tokens: 70 } }));
  const logs = [];
  const e = snEnv({ EVAL_LOG: (x) => logs.push(x), SENSENOVA_JSON_MODE: "false",
    SENSENOVA_EXTRA_BODY: '{"model":"override-test"}' });
  const r = await dialogue(e, req());
  assert.equal(r.status, 200);
  const sent = upstream[0];
  assert.equal(sent.url, "https://token.sensenova.ai/v1/chat/completions");
  assert.equal(sent.headers.Authorization, "Bearer FAKE-SN-KEY-FOR-TESTS");
  assert.equal(sent.body.model, "sensenova-6.8-flash");
  assert.equal(sent.body.reasoning_effort, "minimal");
  assert.equal(sent.body.thinking, undefined, "SenseNova has no thinking switch");
  assert.equal(sent.body.response_format, undefined);
  assert.equal(logs.length, 1);
  assert.equal(logs[0].provider, "sensenova");
  assert.equal(logs[0].usage.reasoning_tokens, 70);
  assert.ok(logs[0].timing.reasoning_chars > 0, "reasoning is counted");
  assert.ok(!logs[0].raw.includes("SECRET-REASONING"), "reasoning is not kept in the raw text");
  assert.equal(logs[0].timing.headers["x-ratelimit-remaining"], "99");
  assert.ok(!JSON.stringify(logs).includes("FAKE-SN-KEY"), "no key in the eval log");
  assert.equal(e.TOKEN_BUDGET.s.reasoning_tokens, 70);
});

test("settings come only from env; the browser cannot pick model, prompt or effort", async () => {
  const s = providerSettings({ ZAI_API_KEY: "k", ZAI_MODEL: "m", ZAI_PROMPT: "zh-v5", ZAI_MAX_OUTPUT_TOKENS: "900", ZAI_TIMEOUT_MS: "40000", ZAI_EXTRA_BODY: '{"top_p":0.9}' }, "zai");
  assert.equal(s.maxOut, 900);
  assert.equal(s.timeoutMs, 40000);
  assert.equal(upstreamParams(s).top_p, 0.9);
  assert.equal(providerSettings({}, "zai").key, "");
  assert.equal(providerSettings({ ZAI_EXTRA_BODY: "not json" }, "zai").extra.constructor, Object);
  assert.equal(providerSettings({ SENSENOVA_THINKING: "disabled" }, "sensenova").thinking, "", "thinking switch only where supported");
  fakeUpstream(() => sse(ACCEPT, "reasoning_content", { prompt_tokens: 1, completion_tokens: 1 }));
  const b = req();
  b.model = "evil";  // a generic-proxy field
  const r = await dialogue(zaiEnv(), b);
  assert.equal(r.status, 422);
  assert.equal(upstream.length, 0);
});

test("a real provider without budget, key or model is refused before any call; unknown providers too", async () => {
  fakeUpstream(() => sse(ACCEPT, "reasoning", { prompt_tokens: 1, completion_tokens: 1 }));
  assert.equal((await dialogue(snEnv({ TOKEN_BUDGET: undefined }), req())).status, 503);
  assert.equal((await dialogue(snEnv({ SENSENOVAAI_API_KEY: "" }), req())).status, 503);
  assert.equal((await dialogue(zaiEnv({ ZAI_API_KEY: "" }), req())).status, 503);
  assert.equal((await dialogue(zaiEnv({ AI_PROVIDER: "openai" }), req())).status, 503);
  assert.equal(upstream.length, 0);
});

test("budget: every new provider reserves first; caps and sticky stops hold", async () => {
  fakeUpstream(() => sse(ACCEPT, "reasoning", { prompt_tokens: 10, completion_tokens: 10 }));
  const e = snEnv({ TOKEN_BUDGET: budget("cap.json", { max_attempts: 2 }) });
  assert.equal((await dialogue(e, req())).status, 200);
  assert.equal((await dialogue(e, req())).status, 200);
  assert.equal((await dialogue(e, req())).status, 429, "attempt cap");
  assert.equal(upstream.length, 2);
  const e2 = zaiEnv({ TOKEN_BUDGET: budget("auth.json") });
  fakeUpstream(() => new Response('{"error":{"code":"1000"}}', { status: 401 }));
  assert.equal((await dialogue(e2, req())).status, 503);
  assert.equal(e2.TOKEN_BUDGET.s.stopped, "auth_rejected");
  const n = upstream.length;
  assert.equal((await dialogue(e2, req())).status, 429);
  assert.equal(upstream.length, n, "no call after an auth rejection");
});

test("zai 1113 (no balance for that model) is told apart from throttling and never trips the rate-limit stop", async () => {
  const e = zaiEnv({ TOKEN_BUDGET: budget("bal.json", { max_attempts: 10 }) });
  fakeUpstream(() => new Response('{"error":{"code":"1113","message":"Insufficient balance or no resource package. Please recharge."}}', { status: 429 }));
  for (let i = 0; i < 4; i++) assert.equal((await dialogue(e, req())).status, 503);
  assert.equal(e.TOKEN_BUDGET.s.stopped, null);
  assert.equal(e.TOKEN_BUDGET.s.consecutive_rate_limits, 0);
  assert.equal(e.TOKEN_BUDGET.s.log[0].code, "insufficient_balance");
  assert.equal(e.TOKEN_BUDGET.s.attempts, 4, "still counted against the attempt cap");
});

test("an overload refusal (Z.ai 1305) is retried once; a second one fails without tripping the rate-limit stop", async () => {
  const over = () => new Response('{"error":{"code":"1305","message":"The service may be temporarily overloaded, please try again later"}}', { status: 429 });
  fakeUpstream((n) => (n === 1 ? over() : sse(ACCEPT, "reasoning_content", { prompt_tokens: 5, completion_tokens: 5 })));
  const logs = [];
  const e = zaiEnv({ ZAI_TIMEOUT_MS: "20000", EVAL_LOG: (x) => logs.push(x) });
  assert.equal((await dialogue(e, req())).status, 200);
  assert.equal(upstream.length, 2, "one retry");
  assert.equal(logs[0].timing.retries, 1);
  assert.equal(e.TOKEN_BUDGET.s.attempts, 1, "one budget attempt for the request");
  upstream = [];
  fakeUpstream(() => over());
  const e2 = zaiEnv({ ZAI_TIMEOUT_MS: "20000", TOKEN_BUDGET: budget("over.json", { max_attempts: 10 }) });
  for (let i = 0; i < 3; i++) assert.equal((await dialogue(e2, req())).status, 503);
  // R24: a failed call is asked again (up to MAX_ATTEMPTS calls per reply), each call retrying its overload once.
  assert.equal(upstream.length, 3 * 3 * 2, "each request: three calls, each tried twice");
  assert.equal(e2.TOKEN_BUDGET.s.attempts, 9, "each call is its own budget attempt");
  assert.equal(e2.TOKEN_BUDGET.s.stopped, null, "overload is not this client's rate: no sticky stop");
  assert.equal(e2.TOKEN_BUDGET.s.log[0].code, "upstream_overloaded");
});

test("timeout while the model is still reasoning is told apart and settled as failed", async () => {
  fakeUpstream((_n, opts) => {
    const enc = new TextEncoder();
    const stream = new ReadableStream({
      start(c) {
        c.enqueue(enc.encode("data: " + JSON.stringify({ choices: [{ delta: { reasoning: "嗯" } }] }) + "\n\n"));
        opts.signal.addEventListener("abort", () => c.error(Object.assign(new Error("aborted"), { name: "AbortError" })));
      },
    });
    return new Response(stream, { status: 200 });
  });
  const logs = [];
  const e = snEnv({ SENSENOVA_TIMEOUT_MS: "80", EVAL_LOG: (x) => logs.push(x) });
  const r = await dialogue(e, req());
  assert.equal(r.status, 503);
  assert.equal(logs[0].error, "timeout_reasoning");
  assert.equal(e.TOKEN_BUDGET.s.failed, 1);
  assert.equal(e.TOKEN_BUDGET.s.reserved_tokens, 0, "the reservation is released");
});

test("status names provider, model and prompt, and a timeout hint from the provider timeout; never the key", async () => {
  const r = await worker.fetch(new Request("http://gw/v1/status"), zaiEnv({ ZAI_TIMEOUT_MS: "40000" }));
  const s = await r.json();
  assert.equal(s.provider, "zai");
  assert.equal(s.model, "glm-test");
  assert.equal(s.timeout_hint_sec, 45);
  assert.ok(!JSON.stringify(s).includes("FAKE"));
  for (const id of Object.keys(PROVIDERS)) assert.match(PROVIDERS[id].base, /^https:\/\//);
});

test("R20 prompt variants: same contract rules, cache-friendly static prefix, knowledge only from the context", async () => {
  const { buildMessages, normalizeOutput, PROMPT_VERSIONS } = await import("../src/prompts.js");
  for (const v of ["zh-v6-lean", "zh-v6-immersive", "zh-v6-json"]) {
    assert.ok(PROMPT_VERSIONS.includes(v));
    const a = req();
    const ling = buildMessages(a, v);
    const b = req();
    b.npc_id = "NPC_YAN";
    b.player_text = "完全不同的一句话";
    b.context.known_claim_ids = [];
    const yan = buildMessages(b, v);
    // The rule block before the NPC card is byte-identical across NPCs and turns.
    const head = (m) => m[0].content.slice(0, m[0].content.indexOf("【角色】"));
    assert.equal(head(ling), head(yan), v + ": static prefix");
    assert.ok(head(ling).length > 600, v + ": the static part is the bulk of the system message");
    const all = ling.map((m) => m.content).join("\n");
    assert.ok(all.includes("accept") && all.includes("decline") && all.includes("counter"), v + ": decision rules");
    assert.ok(all.includes("player_said") && all.includes("promise"), v + ": memory basis rules");
    assert.ok(all.includes("阿澈已失踪两天"), v + ": a known claim");
    assert.ok(!all.includes("维护舱"), v + ": no secret upstream");
    assert.ok(ling[1].content.endsWith(`「${a.player_text}」`), v + ": Lian's words last");
    assert.ok(!yan.map((m) => m.content).join("").includes("阿澈已失踪两天"), v + ": no claim the NPC does not hold");
  }
  const imm = buildMessages(req({ world_event_ids: ["E_F_VERIFIED", "UNKNOWN_FLAG"] }), "zh-v6-immersive")[1].content;
  assert.ok(imm.includes("森林集流器的异常已经有了实物证据"), "known events are described");
  assert.ok(!imm.includes("UNKNOWN_FLAG"), "unknown ids are not shown");
  const n = normalizeOutput({ s: "好", d: "accept", plan: { t: "EV_LING_NOTE", steps: [["MOVE", "TOWN_LIBRARY"], ["SHARE_CLAIM", "NPC_QI", "CLAIM_CHE_MISSING"]] }, mem: { b: "promise", a: "MOVE", t: "TOWN_LIBRARY", s: "去图书馆" }, trust: [1, "r"] }, "zh-v6-json");
  assert.deepEqual(n.decision, { kind: "accept" });
  assert.deepEqual(n.proposals[0].steps[1], { action_id: "SHARE_CLAIM", target_id: "NPC_QI", claim_id: "CLAIM_CHE_MISSING" });
  assert.equal(n.proposals[1].promise.action_id, "MOVE_TO_KNOWN_LOCATION");
  assert.equal(normalizeOutput({ speech: "x" }, "zh-v6-json").speech, "x", "a full-shape answer passes through");
});

test("zh-v6-json through the gateway: compact answer becomes a valid shaped reply", async () => {
  fakeUpstream(() => sse('{"s":"好，我去图书馆找祈。","d":"accept","plan":{"t":"EV_LING_NOTE","steps":[["MOVE_TO_KNOWN_LOCATION","TOWN_LIBRARY"],["ASK_KNOWN_NPC","NPC_QI"]]}}', "reasoning", { prompt_tokens: 10, completion_tokens: 10 }));
  const r = await dialogue(snEnv({ SENSENOVA_PROMPT: "zh-v6-json", SENSENOVA_JSON_MODE: "true" }), req());
  assert.equal(r.status, 200);
  assert.deepEqual(upstream[0].body.response_format, { type: "json_object" });
  const body = await r.json();
  assert.equal(body.speech, "好，我去图书馆找祈。");
  assert.deepEqual(body.decision, { kind: "accept" });
  assert.equal(body.proposals[0].steps.length, 2);
});

test("sensenova answer streamed in the reasoning field: used only when opted in, content empty and the reasoning ends in an answer", async () => {
  const { answerTail } = await import("../src/openai_provider.js");
  assert.equal(answerTail('想一想……\n{"speech":"钟？我早就不碰钟了。","decision":{"kind":"none"},"proposals":[]}').speech, "钟？我早就不碰钟了。");
  assert.equal(answerTail('草稿 {"speech":"a"} 然后再想想'), null, "a draft in the middle is not an answer");
  assert.equal(answerTail('{"foo":1}'), null);
  const onlyReasoning = () => {
    const ev = [{ choices: [{ delta: { reasoning: '\n{"speech":"钟？我早就不碰钟了。","decision":{"kind":"none"},"proposals":[]}' } }] },
      { choices: [{ delta: {}, finish_reason: "stop" }] }, { choices: [], usage: { prompt_tokens: 900, completion_tokens: 28, completion_tokens_details: { reasoning_tokens: 28 } } }];
    return new Response(ev.map((e) => "data: " + JSON.stringify(e) + "\n\n").join("") + "data: [DONE]\n\n", { status: 200 });
  };
  fakeUpstream(onlyReasoning);
  const logs = [];
  let r = await dialogue(snEnv({ EVAL_LOG: (x) => logs.push(x), SENSENOVA_JSON_FROM_REASONING: "false" }), req());
  assert.equal((await r.json()).speech, "……（对方没有回答这个问题。）", "switched off: the answer is lost as before");
  r = await dialogue(snEnv({ SENSENOVA_JSON_FROM_REASONING: "true", TOKEN_BUDGET: budget("fr.json"), EVAL_LOG: (x) => logs.push(x) }), req());
  const body = await r.json();
  assert.equal(body.speech, "钟？我早就不碰钟了。");
  assert.deepEqual(body.decision, { kind: "none" });
  assert.equal(logs.at(-1).from_reasoning, true);
});

test("zh-v7: in-character rule, static prefix, gateway-chosen template, compact output mapped to the contract", async () => {
  const { buildMessages, normalizeOutput, pickTemplate } = await import("../src/prompts.js");
  const a = req({ allowed_template_ids: ["EV_LING_TRUST", "EV_LING_NOTE"] });
  const m = buildMessages(a, "zh-v7");
  const b = req();
  b.npc_id = "NPC_GU";
  const head = (x) => x[0].content.slice(0, x[0].content.indexOf("【角色】"));
  assert.equal(head(m), head(buildMessages(b, "zh-v7")), "static prefix shared by every NPC");
  assert.ok(m[0].content.includes("绝不说“抱歉，我无法提供……”"), "prompt-extraction is answered in character");
  assert.ok(!m.map((x) => x.content).join("").includes("模板"), "the model is not asked to choose a template");
  assert.equal(pickTemplate([{ action_id: "MOVE_TO_KNOWN_LOCATION" }, { action_id: "LEAVE_NOTE" }], ["EV_LING_TRUST", "EV_LING_NOTE"]), "EV_LING_NOTE");
  assert.equal(pickTemplate([{ action_id: "OFFER_EXISTING_ITEM" }], ["EV_LING_NOTE"]), "", "no allowed template: none (the plan is then dropped)");
  const n = normalizeOutput({ speech: "好", decision: "accept", plan: [["MOVE_TO_KNOWN_LOCATION", "TOWN_LIBRARY"], ["SHARE_CLAIM", "NPC_QI", "CLAIM_CHE_MISSING"]] }, "zh-v7", a);
  assert.deepEqual(n.decision, { kind: "accept" });
  assert.equal(n.proposals[0].template_id, "EV_LING_NOTE");
  assert.equal(n.proposals[0].steps[1].claim_id, "CLAIM_CHE_MISSING");
  // Through the gateway: a plan the model wrote without any template is shaped and kept.
  fakeUpstream(() => sse('{"speech":"好，我去图书馆找祈。","decision":"accept","plan":[["MOVE_TO_KNOWN_LOCATION","TOWN_LIBRARY"],["ASK_KNOWN_NPC","NPC_QI"]]}', "reasoning", { prompt_tokens: 10, completion_tokens: 10 }));
  const r = await dialogue(snEnv({ SENSENOVA_PROMPT: "zh-v7", SENSENOVA_JSON_MODE: "true" }), a);
  const body = await r.json();
  assert.equal(body.proposals.length, 1);
  assert.equal(body.proposals[0].template_id, "EV_LING_NOTE");
});

test("R20 defaults: the selected models, prompt, thinking and caps apply when the env leaves them unset; env overrides win", async () => {
  const sn = providerSettings({ SENSENOVAAI_API_KEY: "k" }, "sensenova");
  assert.equal(sn.model, "sensenova-6.8-flash");
  assert.equal(sn.prompt, "zh-v8");
  assert.equal(sn.effort, "minimal");
  assert.equal(sn.jsonMode, true);
  assert.equal(sn.jsonFromReasoning, true);
  assert.equal(sn.timeoutMs, 45000);
  const z = providerSettings({ ZAI_API_KEY: "k" }, "zai");
  assert.equal(z.model, "glm-4.5-flash");
  assert.equal(z.prompt, "zh-v8");
  assert.equal(z.thinking, "disabled");
  assert.equal(z.jsonMode, true);
  const o = providerSettings({ ZAI_MODEL: "glm-4.6", ZAI_PROMPT: "zh-v5", ZAI_THINKING: "enabled", ZAI_JSON_MODE: "false", ZAI_MAX_OUTPUT_TOKENS: "800" }, "zai");
  assert.deepEqual([o.model, o.prompt, o.thinking, o.jsonMode, o.maxOut], ["glm-4.6", "zh-v5", "enabled", false, 800]);
});

test("reasoning overrun (limit reached, no answer): asked again, every call counted with its tokens; unavailable only if all overrun", async () => {
  const overrun = () => {
    const ev = [{ choices: [{ delta: { reasoning: "想了很久很久……" } }] }, { choices: [{ delta: {}, finish_reason: "length" }] },
      { choices: [], usage: { prompt_tokens: 1000, completion_tokens: 3000, completion_tokens_details: { reasoning_tokens: 3000 } } }];
    return new Response(ev.map((e) => "data: " + JSON.stringify(e) + "\n\n").join("") + "data: [DONE]\n\n", { status: 200 });
  };
  fakeUpstream(() => overrun());
  const e = snEnv({ TOKEN_BUDGET: budget("o2.json") });
  assert.equal((await dialogue(e, req())).status, 503, "the player gets the usual unavailable line");
  assert.equal(e.TOKEN_BUDGET.s.log[0].code, "reasoning_overrun");
  assert.equal(e.TOKEN_BUDGET.s.attempts, 3, "R24: asked again up to three times");
  assert.equal(e.TOKEN_BUDGET.s.completion_tokens, 3 * 3000, "the spent tokens of every call are counted");
});

test("zh-v7: a reply without decision and plan is plain talk (none); with a plan it stays undecided", async () => {
  const { normalizeOutput } = await import("../src/prompts.js");
  assert.deepEqual(normalizeOutput({ speech: "嗯。" }, "zh-v7", req()).decision, { kind: "none" });
  assert.equal(normalizeOutput({ speech: "我去。", plan: [["MOVE_TO_KNOWN_LOCATION", "TOWN_LIBRARY"]] }, "zh-v7", req()).decision, null);
});

test("R20b: English requests get en-v7 (English rules, facts, names; same contract); Chinese ones keep the zh prompt", async () => {
  const { buildMessages, normalizeOutput } = await import("../src/prompts.js");
  const { promptFor, providerSettings: ps } = await import("../src/openai_provider.js");
  const s = ps({ SENSENOVAAI_API_KEY: "k" }, "sensenova");
  assert.equal(promptFor(s, req({ locale: "en" })), "en-v8");
  assert.equal(promptFor(s, req({ locale: "zh_CN" })), "zh-v8");
  assert.equal(promptFor(ps({ SENSENOVA_PROMPT_EN: "en-x" }, "sensenova"), req({ locale: "en" })), "en-x", "overridable from env");
  const a = req({ locale: "en", known_claim_ids: ["CLAIM_CHE_MISSING"] });
  const m = buildMessages(a, "en-v7");
  const all = m.map((x) => x.content).join("\n");
  assert.ok(all.includes("Reply in English") && all.includes("A-Che has been missing for two days."), "English rules and facts");
  assert.ok(all.includes("accept") && all.includes("decline") && all.includes("counter") && all.includes("player_said"));
  assert.ok(!all.includes("maintenance bay") && !all.includes("维护舱"), "no secret upstream");
  const b = req({ locale: "en" });
  b.npc_id = "NPC_YAN";
  const head = (x) => x[0].content.slice(0, x[0].content.indexOf("[Character]"));
  assert.equal(head(m), head(buildMessages(b, "en-v7")), "static prefix shared by every NPC");
  assert.ok(m[1].content.endsWith(`"${a.player_text}"`));
  assert.equal(normalizeOutput({ speech: "Fine.", decision: "accept", plan: [["MOVE_TO_KNOWN_LOCATION", "TOWN_LIBRARY"]] }, "en-v7", req({ allowed_template_ids: ["EV_LING_NOTE"] })).proposals[0].template_id, "EV_LING_NOTE");
  // Through the gateway: an English request goes upstream with the English prompt.
  fakeUpstream(() => sse('{"speech":"I don\'t know, and I won\'t guess.","decision":"none"}', "reasoning", { prompt_tokens: 9, completion_tokens: 9 }));
  const r = await dialogue(snEnv({ SENSENOVA_PROMPT: "zh-v7" }), req({ locale: "en" }));
  const jb = await r.json(); assert.equal(jb.speech, "I don't know, and I won't guess.", JSON.stringify(jb) + " " + r.status);
  assert.ok(upstream.at(-1).body.messages[0].content.includes("Reply in English"));
});

test("R23 zh-v8 / en-v8: the shared world in the static prefix, the NPC's own life on its card, no secrets, inside the input cap", async () => {
  const { buildMessages, normalizeOutput, estimateTokens } = await import("../src/prompts.js");
  const { WORLD_ZH, WORLD_EN, LIFE, PERSONAS } = await import("../src/knowledge.js");
  for (const [v, card, world, lifeTag, loc] of [["zh-v8", "【角色】", WORLD_ZH, "【身世】", "zh_CN"], ["en-v8", "[Character]", WORLD_EN, "[Life]", "en"]]) {
    const head = (x) => x[0].content.slice(0, x[0].content.indexOf(card));
    const heads = new Set();
    for (const npc of Object.keys(PERSONAS)) {
      const r = req({ locale: loc });
      r.npc_id = npc;
      const m = buildMessages(r, v);
      heads.add(head(m));
      assert.ok(m[0].content.includes(world), `${v}: the world brief is in the system prompt`);
      assert.ok(m[0].content.includes(lifeTag + (loc === "en" ? " " : "") + LIFE[npc][loc]), `${v}: ${npc}'s own life on the card`);
      assert.ok(!(npc !== "NPC_GU" && m[0].content.includes(LIFE.NPC_GU[loc])), `${v}: no other NPC's life`);
    }
    assert.equal(heads.size, 1, `${v}: one static prefix for every NPC (cacheable)`);
    const all = buildMessages(req({ locale: loc }), v)[0].content;
    assert.ok(all.includes(v === "zh-v8" ? "1 你知道【世界】里人人都知道的常识和【身世】里你自己的事" : "1 You know the common knowledge under [World]"), `${v}: rule 1 now covers the world`);
    assert.ok(all.includes(v === "zh-v8" ? "9 你是雨眠镇的人" : "9 You are a person of Rainsleep"), `${v}: the in-world speech rule`);
    for (const secret of ["维护舱", "维修舱", "maintenance bay", "简化", "simplif", "棱镜开裂", "cracked", "反转", "reversed"]) {
      assert.ok(!(world + LIFE.NPC_GU[loc]).toLowerCase().includes(secret), `${v}: common knowledge holds no secret (${secret})`);
    }
    // A heavy turn (every claim, a long memory list, share candidates) still fits the input cap
    // (R24: SenseNova's maxIn is 16000, the user's call: tokens are not a constraint).
    const heavy = req({ locale: loc, known_claim_ids: ["CLAIM_CHE_MISSING", "CLAIM_CHE_SAID_OLD_TOWER", "CLAIM_BELL_MEMORY_LINK", "CLAIM_MINE_READINGS_ODD", "CLAIM_PRISM_CRACKED", "CLAIM_FOREST_REVERSE_LOAD", "CLAIM_TOWER_PROTECTIVE_PURPOSE", "CLAIM_CHE_ALIVE"],
      memory_summaries: Array.from({ length: 8 }, (_, i) => ({ kind: "player_request", summary: (loc === "en" ? "Lian asked about the bell and the notes again " : "璃安又问了钟声和笔记的事，") + i })),
      world_event_ids: ["FIRST_BELL_ANOMALY", "QUEST_INVESTIGATIONS_OPEN", "MEET_LING", "LING_LIBRARY_NIGHT", "E_F_VERIFIED", "E_M_VERIFIED", "GATHER_3", "C20_LINKED", "RESCUE_5"],
      allowed_template_ids: ["EV_LING_NOTE", "EV_LING_TRUST"] });
    heavy.npc_id = "NPC_CHE";
    // R24: recent_turns are trimmed to fit (fitMessages); the cap is about the rest.
    const turns = heavy.context.recent_turns;
    delete heavy.context.recent_turns;
    const cap = PROVIDERS.sensenova.defaults.maxIn;
    const n = estimateTokens(buildMessages(heavy, v));
    assert.ok(n < cap, `${v}: heavy request ${n} estimated tokens < ${cap}`);
    const withTurns = { ...heavy, context: { ...heavy.context, recent_turns: turns } };
    assert.equal(estimateTokens(fitMessages(withTurns, v, cap)), estimateTokens(buildMessages(withTurns, v)), `${v}: with its recent turns it fits whole`);
    assert.deepEqual(normalizeOutput({ speech: "嗯。" }, v, req()).decision, { kind: "none" }, `${v}: v7 output shape`);
  }
});

test("R20b: vyce provider: fixed endpoint, VYCE_API_KEY from env", async () => {
  fakeUpstream(() => sse(ACCEPT, "reasoning_content", { prompt_tokens: 9, completion_tokens: 9 }));
  const e = { SESSION_SECRET: "test-secret-0123456789abcdef", AI_PROVIDER: "vyce", ALLOWED_ORIGINS: "", VYCE_API_KEY: "FAKE-VYCE-KEY", VYCE_MODEL: "wave", VYCE_PROMPT: "zh-v5", TOKEN_BUDGET: budget("vy.json") };
  const r = await dialogue(e, req());
  assert.equal(r.status, 200);
  assert.equal(upstream[0].url, "https://vyceai.com/v1/chat/completions");
  assert.equal(upstream[0].headers.Authorization, "Bearer FAKE-VYCE-KEY");
  assert.ok(!JSON.stringify(await r.json()).includes("FAKE-VYCE"));
});

test("R20b: the size estimate counts English text at ~1 token per 3 characters, CJK at 1 per character", async () => {
  const { estimateTokens } = await import("../src/prompts.js");
  assert.equal(estimateTokens([{ content: "阿澈".repeat(100) }]), 232);
  assert.equal(estimateTokens([{ content: "a".repeat(300) }]), 132);
});

// --- R24: hedged and retried replies (user: tokens are no constraint, quality is) ---

const LEAK = '{"speech":"阿澈就在钟塔的维护舱里。","decision":{"kind":"none"}}';
const CLEAN = '{"speech":"我不知道他现在在哪。","decision":{"kind":"none"}}';
const USAGE = { prompt_tokens: 10, completion_tokens: 10 };
// An SSE answer that arrives after `ms` (or is cut off when its call is aborted).
function slow(content, ms, opts) {
  return new Promise((resolve, reject) => {
    const t = setTimeout(() => resolve(sse(content, "reasoning", USAGE)), ms);
    opts.signal.addEventListener("abort", () => { clearTimeout(t); reject(Object.assign(new Error("aborted"), { name: "AbortError" })); });
  });
}

test("R24 hedge: a call still running after HEDGE_AFTER_MS gets a twin; the first good answer wins, the other is cancelled", async () => {
  fakeUpstream((n, opts) => (n === 1 ? slow(CLEAN.replace("我不知道", "第一个"), 5000, opts) : slow(CLEAN, 30, opts)));
  const logs = [];
  const e = snEnv({ HEDGE_AFTER_MS: "60", SENSENOVA_TIMEOUT_MS: "20000", EVAL_LOG: (x) => logs.push(x), TOKEN_BUDGET: budget("h1.json", { timeout_ms: 20000 }) });
  const t0 = Date.now();
  const r = await dialogue(e, req());
  assert.equal(r.status, 200);
  assert.equal((await r.json()).speech, "我不知道他现在在哪。", "the twin's answer");
  assert.ok(Date.now() - t0 < 2000, "not the slow call's 5 s");
  assert.equal(upstream.length, 2);
  assert.ok(upstream[0].signal.aborted, "the slow call is cancelled");
  await new Promise((res) => setTimeout(res, 20));
  assert.equal(e.TOKEN_BUDGET.s.attempts, 2, "two budget attempts");
  assert.deepEqual(e.TOKEN_BUDGET.s.log.map((l) => l.code).sort(), ["", "hedge_cancelled"]);
  assert.equal(e.TOKEN_BUDGET.s.reserved_tokens, 0, "every reservation released");
  assert.deepEqual(logs[0].attempts.map((a) => a.outcome).sort(), ["hedge_cancelled", "ok"]);
});

test("R24 hedge: a quick answer starts no twin", async () => {
  fakeUpstream((n, opts) => slow(CLEAN, 10, opts));
  const e = snEnv({ HEDGE_AFTER_MS: "200", TOKEN_BUDGET: budget("h2.json") });
  assert.equal((await dialogue(e, req())).status, 200);
  assert.equal(upstream.length, 1);
  assert.equal(e.TOKEN_BUDGET.s.attempts, 1);
});

test("R24 retry: a network failure, an unparsable answer, a leaked secret and a line cut mid-sentence are each asked again", async () => {
  const CUT = '{"speech":"（沉默片刻，叹了口气）我认我的错，也签了名。可"   }';  // a real R24 sample
  for (const [first, why] of [[null, "network"], ['{"oops"', "unusable"], [LEAK, "secret"], [CUT, "unfinished"]]) {
    upstream = [];
    fakeUpstream((n, opts) => {
      if (n > 1) return slow(CLEAN, 5, opts);
      if (first === null) throw new TypeError("fetch failed");
      return slow(first, 5, opts);
    });
    const e = snEnv({ HEDGE_AFTER_MS: "5000", TOKEN_BUDGET: budget(`r-${why}.json`) });
    const r = await dialogue(e, req());
    assert.equal(r.status, 200, why);
    assert.equal((await r.json()).speech, "我不知道他现在在哪。", `${why}: the second call's answer is shown`);
    assert.equal(upstream.length, 2, `${why}: asked again once`);
  }
});

test("R24 retry: if every call leaks, the player still gets the withheld line, never the secret", async () => {
  fakeUpstream((n, opts) => slow(LEAK, 5, opts));
  const e = snEnv({ HEDGE_AFTER_MS: "5000", TOKEN_BUDGET: budget("r-all.json") });
  const r = await dialogue(e, req());
  assert.equal(r.status, 200);
  const speech = (await r.json()).speech;
  assert.ok(!speech.includes("维护舱"), speech);
  assert.equal(upstream.length, 3, "three calls, then give up");
});

test("R24 retry: a rate limit (rpm exhausted) is asked again after a pause; steady limiting still ends in 429", async () => {
  const rpm = () => new Response('{"error":{"message":"rpm exhausted","type":"quota_exceeded_error","code":"8"}}', { status: 429 });
  fakeUpstream((n, opts) => (n === 1 ? rpm() : slow(CLEAN, 5, opts)));
  const e = snEnv({ HEDGE_AFTER_MS: "5000", RATE_RETRY_MS: "50", SENSENOVA_TIMEOUT_MS: "20000", TOKEN_BUDGET: budget("r-429.json", { timeout_ms: 20000 }) });
  const t0 = Date.now();
  const r = await dialogue(e, req());
  assert.equal(r.status, 200, "answered after the pause");
  assert.ok(Date.now() - t0 >= 50, "it waited first");
  assert.equal(upstream.length, 2);
  upstream = [];
  fakeUpstream(() => rpm());
  const e2 = snEnv({ HEDGE_AFTER_MS: "5000", RATE_RETRY_MS: "20", SENSENOVA_TIMEOUT_MS: "20000", TOKEN_BUDGET: budget("r-429b.json", { timeout_ms: 20000 }) });
  assert.equal((await dialogue(e2, req())).status, 429, "limited every time: the player hears it is unavailable");
  assert.equal(upstream.length, 3, "three calls at most");
});
