// Local development server: adapts Node's http module to the Worker's
// fetch(Request, env) interface. Random per-run secret.
// Provider: mock by default (development and every automated regression).
// The real NVIDIA provider is explicit and local only:
//   EOR_AI_PROVIDER=nvidia EOR_NVIDIA_MODEL=<id> EOR_NVIDIA_PROMPT=zh-v1|zh-v2|zh-v3 (default zh-v3)
//   EOR_NVIDIA_BUDGET_FILE=<path> (required; shared by every stage) [EOR_EVAL_LOG=<path>]
// The key is read from NVIDIA_API_KEY in this process only; it never leaves
// the server (not in responses, logs, the budget file or the eval log).
// Usage: node src/dev_server.mjs [port]

import http from "node:http";
import { randomBytes } from "node:crypto";
import { appendFileSync, mkdirSync } from "node:fs";
import { dirname } from "node:path";
import worker from "./worker.js";
import { FileBudget } from "./budget_file.mjs";
import { makeProxyFetch } from "./node_proxy_fetch.mjs";
import { DEFAULT_PROMPT } from "./nvidia_provider.js";

const port = Number(process.argv[2] || process.env.PORT || 8787);
const provider = process.env.EOR_AI_PROVIDER === "nvidia" ? "nvidia" : "mock";
const env = {
  SESSION_SECRET: randomBytes(32).toString("hex"),
  AI_PROVIDER: provider,
  ALLOWED_ORIGINS: process.env.ALLOWED_ORIGINS || "http://localhost:8060,http://127.0.0.1:8060",
  TOKEN_TTL_SEC: "900",
  BUDGET_UNITS: process.env.BUDGET_UNITS || "500",
};
if (provider === "nvidia") {
  const caps = {
    max_attempts: Number(process.env.EOR_NVIDIA_MAX_ATTEMPTS || 80),
    max_input_tokens: Number(process.env.EOR_NVIDIA_MAX_INPUT_TOKENS || 3000),
    max_output_tokens: Number(process.env.EOR_NVIDIA_MAX_OUTPUT_TOKENS || 400),
    max_total_tokens: Number(process.env.EOR_NVIDIA_MAX_TOTAL_TOKENS || 260000),
    timeout_ms: Number(process.env.EOR_NVIDIA_TIMEOUT_MS || 25000),
  };
  if (!process.env.EOR_NVIDIA_BUDGET_FILE || !process.env.EOR_NVIDIA_MODEL) {
    console.error("nvidia provider needs EOR_NVIDIA_BUDGET_FILE and EOR_NVIDIA_MODEL");
    process.exit(2);
  }
  const budget = new FileBudget(process.env.EOR_NVIDIA_BUDGET_FILE, caps);
  Object.assign(env, {
    NVIDIA_API_KEY: process.env.NVIDIA_API_KEY || "",
    NVIDIA_MODEL: process.env.EOR_NVIDIA_MODEL,
    NVIDIA_PROMPT: process.env.EOR_NVIDIA_PROMPT || DEFAULT_PROMPT,
    NVIDIA_EXTRA_BODY: process.env.EOR_NVIDIA_EXTRA_BODY || "",
    NVIDIA_MAX_INPUT_TOKENS: String(budget.s.caps.max_input_tokens),
    NVIDIA_MAX_OUTPUT_TOKENS: String(budget.s.caps.max_output_tokens),
    NVIDIA_TIMEOUT_MS: String(budget.s.caps.timeout_ms),
    TOKEN_BUDGET: budget,
  });
  const proxy = process.env.HTTPS_PROXY || process.env.https_proxy;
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
  const extra = provider === "nvidia" ? ` model=${env.NVIDIA_MODEL} prompt=${env.NVIDIA_PROMPT} key=${env.NVIDIA_API_KEY ? "present" : "MISSING"} proxy=${env.FETCH ? "env" : "none"}` : "";
  console.log(`Echoes of Rain gateway listening on http://127.0.0.1:${port} (provider=${provider}${extra})`);
});
