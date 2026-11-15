// Local development server: adapts Node's http module to the Worker's
// fetch(Request, env) interface. Mock provider only; random per-run secret.
// Usage: node src/dev_server.mjs [port]

import http from "node:http";
import { randomBytes } from "node:crypto";
import worker from "./worker.js";

const port = Number(process.argv[2] || process.env.PORT || 8787);
const env = {
  SESSION_SECRET: randomBytes(32).toString("hex"),
  AI_PROVIDER: "mock",
  ALLOWED_ORIGINS: process.env.ALLOWED_ORIGINS || "http://localhost:8060,http://127.0.0.1:8060",
  TOKEN_TTL_SEC: "900",
  BUDGET_UNITS: process.env.BUDGET_UNITS || "500",
};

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
  res.writeHead(response.status, Object.fromEntries(response.headers));
  res.end(Buffer.from(await response.arrayBuffer()));
});

server.listen(port, "127.0.0.1", () => {
  console.log(`Echoes of Rain mock gateway listening on http://127.0.0.1:${port} (provider=mock)`);
});
