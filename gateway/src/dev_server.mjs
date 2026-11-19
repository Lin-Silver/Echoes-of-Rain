// Local development server: adapts Node's http module to the Worker's
// fetch(Request, env) interface. Random per-run secret.
// Provider: mock by default (development and every automated regression).
// A real provider is explicit and local only:
//   EOR_AI_PROVIDER=nvidia|zai|sensenova
//   EOR_<P>_BUDGET_FILE=<path> (required; shared by every stage)   P = NVIDIA | ZAI | SENSENOVA
//   optional overrides of the provider defaults (openai_provider.js PROVIDERS):
//   EOR_<P>_MODEL, _PROMPT, _REASONING_EFFORT, _THINKING, _JSON_MODE, _JSON_FROM_REASONING, _TEMPERATURE,
//   _EXTRA_BODY, _MAX_INPUT_TOKENS, _MAX_OUTPUT_TOKENS, _TIMEOUT_MS,
//   budget caps _MAX_ATTEMPTS, _MAX_TOTAL_TOKENS        [EOR_EVAL_LOG=<path>]
//   EOR_AI_FALLBACK_PROVIDER=<another provider> (optional, same EOR_<P>_* settings,
//   its own budget file): tried after a fast primary failure (see worker.js)
//   EOR_DIRECT=1 ignores HTTPS_PROXY (direct upstream connection)
// The key is read from the provider's own variable (NVIDIA_API_KEY, ZAI_API_KEY,
// SENSENOVAAI_API_KEY) in this process only; it never leaves the server (not in
// responses, logs, the budget file or the eval log).
// Usage: node src/dev_server.mjs [port]

import http from "node:http";
import { randomBytes } from "node:crypto";
import { appendFileSync, mkdirSync } from "node:fs";
import { dirname } from "node:path";
import worker from "./worker.js";
import { FileBudget } from "./budget_file.mjs";
import { makeProxyFetch } from "./node_proxy_fetch.mjs";
import { PROVIDERS, providerSettings } from "./openai_provider.js";

const port = Number(process.argv[2] || process.env.PORT || 8787);
const provider = PROVIDERS[process.env.EOR_AI_PROVIDER] ? process.env.EOR_AI_PROVIDER : "mock";
const env = {
  SESSION_SECRET: randomBytes(32).toString("hex"),
  AI_PROVIDER: provider,
  ALLOWED_ORIGINS: process.env.ALLOWED_ORIGINS || "http://localhost:8060,http://127.0.0.1:8060",
  TOKEN_TTL_SEC: "900",
  BUDGET_UNITS: process.env.BUDGET_UNITS || "500",
};
// One real provider's env (overrides first, so the budget caps below follow
// the provider defaults) and its own budget file.
function setupProvider(id) {
  const P = PROVIDERS[id].prefix;
  const ev = (k) => process.env[`EOR_${P}_${k}`];
  for (const k of ["MODEL", "PROMPT", "REASONING_EFFORT", "THINKING", "JSON_MODE", "JSON_FROM_REASONING", "TEMPERATURE", "EXTRA_BODY", "MAX_INPUT_TOKENS", "MAX_OUTPUT_TOKENS", "TIMEOUT_MS"]) {
    if (ev(k) !== undefined) env[`${P}_${k}`] = ev(k);
  }
  env[PROVIDERS[id].keyVar] = process.env[PROVIDERS[id].keyVar] || "";
  const s0 = providerSettings(env, id);
  if (!ev("BUDGET_FILE") || !s0.model) {
    console.error(`${id} provider needs EOR_${P}_BUDGET_FILE and a model (EOR_${P}_MODEL or a provider default)`);
    process.exit(2);
  }
  const budget = new FileBudget(ev("BUDGET_FILE"), {
    max_attempts: Number(ev("MAX_ATTEMPTS") || 80),
    max_input_tokens: s0.maxIn,
    max_output_tokens: s0.maxOut,
    max_total_tokens: Number(ev("MAX_TOTAL_TOKENS") || 260000),
    timeout_ms: s0.timeoutMs,
  });
  // An existing budget file keeps its own caps (the round's limits hold across
  // restarts): a run may ask for less than a cap, never more.
  const c = budget.s.caps;
  Object.assign(env, {
    [`${P}_MAX_INPUT_TOKENS`]: String(Math.min(s0.maxIn, c.max_input_tokens)),
    [`${P}_MAX_OUTPUT_TOKENS`]: String(Math.min(s0.maxOut, c.max_output_tokens)),
    [`${P}_TIMEOUT_MS`]: String(Math.min(s0.timeoutMs, c.timeout_ms)),
  });
  return budget;
}

if (provider !== "mock") {
  env.TOKEN_BUDGET = setupProvider(provider);
  const fb = process.env.EOR_AI_FALLBACK_PROVIDER;
  if (PROVIDERS[fb] && fb !== provider) {
    env.AI_FALLBACK_PROVIDER = fb;
    env.FALLBACK_TOKEN_BUDGET = setupProvider(fb);
  }
  // EOR_DIRECT=1: call the provider directly (R20: the local proxy dropped long streams).
  const proxy = process.env.EOR_DIRECT === "1" ? "" : process.env.HTTPS_PROXY || process.env.https_proxy;
  if (proxy) env.FETCH = makeProxyFetch(proxy);  // Node's fetch ignores proxy env vars
  if (process.env.EOR_EVAL_LOG) {
    const path = process.env.EOR_EVAL_LOG;
    mkdirSync(dirname(path), { recursive: true });
    env.EVAL_LOG = (entry) => appendFileSync(path, JSON.stringify(entry) + "\n");
  }
}

const server = http.createServer(async (req, res) => {
  const chunks = [];
  for await (const c of req) chunks.push(c);
  const body = chunks.length ? Buffer.concat(chunks) : undefined;
  const request = new Request(`http://127.0.0.1:${port}${req.url}`, {
    method: req.method,
    headers: req.headers,
    body: ["GET", "HEAD"].includes(req.method) ? undefined : body,
  });
  const response = await worker.fetch(request, env);
  // Test aid (mock only): answer dialogue requests late, as a slow model
  // would, to check waiting, cancelling and late replies without a model.
  const delay = Number(process.env.EOR_MOCK_DELAY_MS || 0);
  if (delay > 0 && provider === "mock" && req.url.startsWith("/v1/npc/dialogue")) await new Promise((r) => setTimeout(r, delay));
  res.writeHead(response.status, Object.fromEntries(response.headers));
  res.end(Buffer.from(await response.arrayBuffer()));
});

server.listen(port, "127.0.0.1", () => {
  let extra = "";
  if (provider !== "mock") {
    const s = providerSettings(env, provider);
    extra = ` model=${s.model} prompt=${s.prompt} effort=${s.effort || "-"} thinking=${s.thinking || "-"} json=${s.jsonMode} max_out=${s.maxOut} timeout_ms=${s.timeoutMs} key=${s.key ? "present" : "MISSING"} proxy=${env.FETCH ? "env" : "none"}`;
    if (env.AI_FALLBACK_PROVIDER) extra += ` fallback=${env.AI_FALLBACK_PROVIDER}:${providerSettings(env, env.AI_FALLBACK_PROVIDER).model}`;
  }
  console.log(`Echoes of Rain gateway listening on http://127.0.0.1:${port} (provider=${provider}${extra})`);
});
