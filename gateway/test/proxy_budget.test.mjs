// Round 14 robustness, offline: a proxy that drops the CONNECT tunnel must fail
// the one call (no process crash), and a budget reservation left by a process
// that died mid-call is counted as a spent, failed attempt on restart.
import { test } from "node:test";
import assert from "node:assert/strict";
import net from "node:net";
import { mkdtempSync, writeFileSync, readFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { makeProxyFetch } from "../src/node_proxy_fetch.mjs";
import { FileBudget } from "../src/budget_file.mjs";

function droppingProxy() {
  // Answers CONNECT with 200, then closes the socket before any TLS handshake.
  return new Promise((resolve) => {
    const srv = net.createServer((s) => {
      s.once("data", () => {
        s.write("HTTP/1.1 200 Connection Established\r\n\r\n");
        setTimeout(() => s.destroy(), 20);
      });
    });
    srv.listen(0, "127.0.0.1", () => resolve(srv));
  });
}

test("a dropped proxy tunnel rejects the call instead of crashing the process", async () => {
  const srv = await droppingProxy();
  const uncaught = [];
  const onErr = (e) => uncaught.push(e);
  process.on("uncaughtException", onErr);
  try {
    const f = makeProxyFetch(`http://127.0.0.1:${srv.address().port}`);
    await assert.rejects(f("https://example.invalid/v1/x", { method: "POST", body: "{}" }));
    await new Promise((r) => setTimeout(r, 100));
    assert.equal(uncaught.length, 0, "no uncaught socket error");
  } finally {
    process.off("uncaughtException", onErr);
    srv.close();
  }
});

test("a reservation left by a crashed process is a failed attempt after restart", () => {
  const dir = mkdtempSync(join(tmpdir(), "eor-bud-"));
  const p = join(dir, "budget.json");
  const caps = { max_attempts: 5, max_input_tokens: 100, max_output_tokens: 50, max_total_tokens: 10000, timeout_ms: 1000 };
  const a = new FileBudget(p, caps);
  assert.equal(a.reserve().ok, true);  // the process "dies" here, before settle()
  const b = new FileBudget(p, caps);
  assert.equal(b.s.attempts, 1, "the attempt stays counted");
  assert.equal(b.s.failed, 1, "and is recorded as failed");
  assert.equal(b.s.reserved_tokens, 0, "the reservation is released");
  assert.equal(b.s.log.at(-1).code, "unsettled_at_restart");
  assert.equal(b.reserve().ok, true, "the next call can reserve");
  const c = JSON.parse(readFileSync(p, "utf8"));
  assert.equal(c.attempts, 2);
  writeFileSync(p, JSON.stringify(c));
});
