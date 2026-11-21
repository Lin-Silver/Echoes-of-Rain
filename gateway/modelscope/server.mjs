import { createReadStream } from "node:fs";
import { stat } from "node:fs/promises";
import { timingSafeEqual } from "node:crypto";
import { createServer } from "node:http";
import { dirname, join, resolve } from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";
import router from "../src/worker.js";
import { openStudioBudget, provisionStudioBudget } from "./budget.mjs";

const MAX_BODY = 32 * 1024;
const exportFiles = new Map([
  ["index.html", "text/html; charset=utf-8"],
  ["index.js", "text/javascript; charset=utf-8"],
  ["index.audio.worklet.js", "text/javascript; charset=utf-8"],
  ["index.audio.position.worklet.js", "text/javascript; charset=utf-8"],
  ["index.wasm", "application/wasm"],
  ["index.pck", "application/octet-stream"],
  ["index.png", "image/png"],
  ["index.icon.png", "image/png"],
  ["index.apple-touch-icon.png", "image/png"],
  ...["Godot-COPYRIGHT", "Godot-LICENSE", "ark-pixel-OFL", "cubic-11-OFL", "fusion-pixel-OFL", "galmuri-LICENSE"]
    .map((name) => [`notices/${name}.txt`, "text/plain; charset=utf-8"]),
]);
const apiMethods = new Map([
  ["/v1/status", "GET"], ["/v1/session", "POST"], ["/v1/npc/dialogue", "POST"],
]);

function sendJson(res, status, data) {
  res.writeHead(status, { "Content-Type": "application/json; charset=utf-8", "Cache-Control": "no-store", "Connection": "close" });
  res.end(JSON.stringify(data));
}

async function boundedBody(req) {
  if (Number(req.headers["content-length"] ?? 0) > MAX_BODY) return null;
  const chunks = [];
  let size = 0;
  for await (const chunk of req.iterator({ destroyOnReturn: false })) {
    size += chunk.length;
    if (size > MAX_BODY) return null;
    chunks.push(chunk);
  }
  return Buffer.concat(chunks, size);
}

export function createStudioServer({ origin, webRoot, env, available, unavailableReason, configureBudget }) {
  const server = createServer({ requestTimeout: 15000, headersTimeout: 10000 }, async (req, res) => {
    try {
      const { pathname } = new URL(req.url, origin);
      if (pathname === "/ops/initialize-budget" && configureBudget) {
        if (req.method !== "POST") return sendJson(res, 405, { error: "method_not_allowed" });
        return sendJson(res, configureBudget(req.headers["x-eor-budget-setup"]) ? 200 : 403,
          { status: "budget_initialization" });
      }
      const method = apiMethods.get(pathname);
      if (method) {
        if (req.method !== method) return sendJson(res, 405, { error: "method_not_allowed" });
        if (req.headers.origin && req.headers.origin !== origin) return sendJson(res, 403, { error: "origin_not_allowed" });
        const readiness = typeof available === "function" ? available() : { available, reason: unavailableReason };
        if (!readiness.available) {
          if (pathname === "/v1/status") return sendJson(res, 200, { available: false, provider: "sensenova", reason: readiness.reason });
          return sendJson(res, 503, { error: "provider_unavailable" });
        }
        const headers = new Headers();
        if (typeof req.headers["x-eor-session"] === "string") {
          headers.set("Authorization", `Bearer ${req.headers["x-eor-session"]}`);
        }
        let body;
        if (method === "POST") {
          if (!/^application\/json(?:;|$)/i.test(req.headers["content-type"] ?? "")) {
            return sendJson(res, 415, { error: "expected_json" });
          }
          body = await boundedBody(req);
          if (body === null) return sendJson(res, 413, { error: "too_large" });
          headers.set("Content-Type", "application/json");
        }
        const requestEnv = readiness.budget ? { ...env, TOKEN_BUDGET: readiness.budget } : env;
        const response = await router.fetch(new Request(origin + pathname, { method, headers, body }), requestEnv);
        res.writeHead(response.status, Object.fromEntries(response.headers));
        return res.end(Buffer.from(await response.arrayBuffer()));
      }

      const name = pathname === "/" ? "index.html" : pathname.slice(1);
      const mime = exportFiles.get(name);
      if (!mime) return sendJson(res, 404, { error: "not_found" });
      if (req.method !== "GET" && req.method !== "HEAD") return sendJson(res, 405, { error: "method_not_allowed" });
      const file = join(webRoot, name);
      const info = await stat(file).catch(() => null);
      if (!info?.isFile()) return sendJson(res, 404, { error: "not_found" });
      res.writeHead(200, { "Content-Type": mime, "Content-Length": info.size, "Cache-Control": "no-cache", "X-Content-Type-Options": "nosniff" });
      if (req.method === "HEAD") return res.end();
      const stream = createReadStream(file);
      stream.on("error", () => res.destroy());
      res.on("close", () => stream.destroy());
      stream.pipe(res);
    } catch {
      if (res.headersSent) return res.destroy();
      sendJson(res, 503, { error: "request_unavailable" });
    }
  });
  return server;
}

function run() {
  const origin = new URL(process.env.EOR_STUDIO_ORIGIN ?? "https://raidensilver-echoes-of-rain.ms.show").origin;
  const env = {
    AI_PROVIDER: "sensenova",
    SESSION_SECRET: process.env.EOR_SESSION_SECRET,
    SENSENOVAAI_API_KEY: process.env.SENSENOVAAI_API_KEY,
  };
  const available = () => {
    if (!(env.SESSION_SECRET?.length >= 32 && env.SENSENOVAAI_API_KEY)) {
      return { available: false, reason: "missing_runtime_secrets" };
    }
    try {
      const budget = openStudioBudget();
      return { available: Boolean(budget), reason: "budget_not_provisioned", budget };
    } catch {
      return { available: false, reason: "persistent_budget_unavailable" };
    }
  };
  const setupSecret = process.env.EOR_BUDGET_SETUP_SECRET;
  const configureBudget = setupSecret?.length >= 32 ? (provided) => {
    if (typeof provided !== "string") return false;
    const proof = Buffer.from(provided);
    const secret = Buffer.from(setupSecret);
    if (proof.length !== secret.length || !timingSafeEqual(proof, secret)) return false;
    provisionStudioBudget();
    return true;
  } : undefined;
  const webRoot = resolve(dirname(fileURLToPath(import.meta.url)), "../../web");
  const server = createStudioServer({ origin, webRoot, env, available, configureBudget });
  server.listen(7860, "0.0.0.0", () => {
    const status = available();
    console.log(`Echoes of Rain Studio listening on 7860; AI ${status.available ? "ready" : status.reason}`);
  });
}

if (process.argv[1] && import.meta.url === pathToFileURL(resolve(process.argv[1])).href) run();
