// Round 17: a structured decision on every reply, offline.
import { test } from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { validateDialogueResponse, validDecision } from "../src/contract.js";
import { shapeResponse } from "../src/worker.js";
import { buildMessages } from "../src/nvidia_provider.js";
import { mockGenerate } from "../src/mock_provider.js";

const fixture = JSON.parse(readFileSync(new URL("../../fixtures/ai_npc_cases.json", import.meta.url), "utf8"));
const req = (text) => {
  const b = structuredClone(fixture.dialogue_request);
  b.player_text = text;
  b.context.locale = "zh_CN";
  b.context.known_claim_ids = ["CLAIM_CHE_SAID_OLD_TOWER"];
  return b;
};

test("decision: four kinds; malformed ones are refused", () => {
  for (const k of ["accept", "decline", "counter", "none"]) assert.equal(validDecision({ kind: k }), true);
  assert.equal(validDecision({ kind: "maybe" }), false);
  assert.equal(validDecision({ kind: "accept", why: "x" }), false);
  const ok = { ...fixture.model_response_proposal, request_id: "req-1234567890" };
  assert.equal(validateDialogueResponse(ok), null, "the fixture reply with decision accept");
  assert.equal(validateDialogueResponse({ ...ok, decision: { kind: "yes" } }), "bad_decision");
});

test("shaping passes a well-formed decision through and drops a malformed one", () => {
  const r = req("x");
  assert.deepEqual(shapeResponse(r, { speech: "嗯。", proposals: [], decision: { kind: "decline", extra: 1 } }).decision, { kind: "decline" });
  assert.equal(shapeResponse(r, { speech: "嗯。", proposals: [], decision: { kind: "sure" } }).decision, undefined, "unknown kind: none sent (game is conservative)");
  assert.equal(shapeResponse(r, { speech: "嗯。", proposals: [] }).decision, undefined, "missing: none sent");
});

test("zh-v5 asks for the decision; the mock states one on every path", () => {
  const sys = buildMessages(req("x"), "zh-v5")[0].content;
  assert.ok(sys.includes("【你的决定】") && sys.includes('"decision":{"kind":"none"}'));
  assert.equal(mockGenerate(req("go into the mine and bring him back")).decision.kind, "decline");
  assert.equal(mockGenerate(req("tell qi what he said")).decision.kind, "accept");
  assert.equal(mockGenerate(req("go to the forest and find him")).decision.kind, "counter");
  assert.equal(mockGenerate(req("hello")).decision.kind, "none");
});
