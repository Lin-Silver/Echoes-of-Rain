import assert from "node:assert/strict";
import { once } from "node:events";
import { spawn } from "node:child_process";
import { mkdtemp, readFile, rm, writeFile } from "node:fs/promises";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { test } from "node:test";
import { createStudioServer } from "../modelscope/server.mjs";
import { openStudioBudget, provisionStudioBudget, StudioBudget } from "../modelscope/budget.mjs";

const fixture = JSON.parse(await readFile(new URL("../../fixtures/ai_npc_cases.json", import.meta.url)));
const origin = "https://studio.example.com";

async function temp(t) {
  const directory = await mkdtemp(join(process.env.EOR_NODE_TMP || tmpdir(), "eor-studio-"));
  t.after(() => rm(directory, { recursive: true, force: true }));
  return directory;
}

async function listen(t, options) {
  const server = createStudioServer({ origin, ...options });
  server.listen(0, "127.0.0.1");
  await once(server, "listening");
  t.after(() => server.close());
  return `http://127.0.0.1:${server.address().port}`;
}

test("Studio serves the game and forwards the game session header", async (t) => {
  const webRoot = await temp(t);
  await writeFile(join(webRoot, "index.html"), "<title>Echoes of Rain</title>");
  await writeFile(join(webRoot, "index.wasm"), Buffer.from([0, 97, 115, 109]));
  const base = await listen(t, { webRoot, env: { AI_PROVIDER: "mock", SESSION_SECRET: "a".repeat(32) }, available: true });
  assert.match(await (await fetch(base)).text(), /Echoes of Rain/);
  assert.equal((await fetch(`${base}/index.wasm`, { method: "HEAD" })).headers.get("content-type"), "application/wasm");
  const request = (path, body, extra) => fetch(base + path, {
    method: "POST", body, headers: { Origin: origin, "Content-Type": "application/json", ...extra },
  });
  assert.equal((await request("/v1/session", "{}", { Origin: "https://other.example" })).status, 403);
  assert.equal((await request("/v1/session", "x".repeat(33 * 1024))).status, 413);
  const session = await request("/v1/session", "{}");
  assert.equal(session.status, 200);
  const { token } = await session.json();
  const body = JSON.stringify(fixture.dialogue_request);
  assert.equal((await request("/v1/npc/dialogue", body, { Authorization: `Bearer ${token}` })).status, 401);
  const reply = await request("/v1/npc/dialogue", body, { "X-EOR-Session": token });
  assert.equal(reply.status, 200);
  assert.equal((await reply.json()).request_id, fixture.dialogue_request.request_id);
});

test("missing runtime configuration leaves the game up and AI unavailable", async (t) => {
  const base = await listen(t, { webRoot: await temp(t), available: false, unavailableReason: "missing_runtime_secrets" });
  const status = await (await fetch(`${base}/v1/status`)).json();
  assert.equal(status.available, false);
  assert.equal((await fetch(`${base}/v1/session`, { method: "POST", body: "{}" })).status, 503);
});

test("Studio budget slots are exclusive across processes and survive restart", async (t) => {
  const directory = await temp(t);
  const script = `import { StudioBudget } from ${JSON.stringify(new URL("../modelscope/budget.mjs", import.meta.url).href)};
    process.exit(new StudioBudget(process.argv[1], 3).reserve().ok ? 0 : 1);`;
  const results = await Promise.all(Array.from({ length: 6 }, async () => {
    const processHandle = spawn(process.execPath, ["--input-type=module", "-e", script, directory]);
    return (await once(processHandle, "exit"))[0];
  }));
  assert.equal(results.filter((code) => code === 0).length, 3);
  assert.equal(new StudioBudget(directory, 3).reserve().reason, "budget_exhausted");
});

test("the runtime does not initialize its own budget on a fresh volume", async (t) => {
  const directory = await temp(t);
  const budgetDirectory = join(directory, "budget");
  assert.equal(openStudioBudget(budgetDirectory), null);
  provisionStudioBudget(budgetDirectory);
  assert.equal(openStudioBudget(budgetDirectory).reserve().ok, true);
  provisionStudioBudget(budgetDirectory);
  assert.notEqual(await readFile(join(budgetDirectory, "1")), null);
  assert.equal(openStudioBudget(join(directory, "replacement")), null);
});
