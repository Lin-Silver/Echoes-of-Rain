// Round 15 contract (request v1 DRAFT r4, response v1 DRAFT r3), offline:
// memory basis, share candidates, current plan, zh-v4 rendering, mock ask/tell.
import { test } from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { validateDialogueRequest, validProposal } from "../src/contract.js";
import { buildMessages, DEFAULT_PROMPT } from "../src/nvidia_provider.js";
import { mockGenerate } from "../src/mock_provider.js";

const fixture = JSON.parse(readFileSync(new URL("../../fixtures/ai_npc_cases.json", import.meta.url), "utf8"));
const req = (ctx = {}, text = "你好") => {
  const b = structuredClone(fixture.dialogue_request);
  b.player_text = text;
  b.context.locale = "zh_CN";
  b.context.known_claim_ids = ["CLAIM_CHE_SAID_OLD_TOWER"];
  Object.assign(b.context, ctx);
  return b;
};

test("the r4 request fields pass; malformed ones do not", () => {
  assert.equal(validateDialogueRequest(req()), null, "fixture with kind, share_candidates, current_plan");
  assert.equal(validateDialogueRequest(req({ share_candidates: [{ claim_id: "CLAIM_X", to: "SOMEONE" }] })), "bad_share_candidate");
  assert.equal(validateDialogueRequest(req({ current_plan: { status: "done?", steps: [] } })), "bad_current_plan");
  assert.equal(validateDialogueRequest(req({ memory_summaries: [{ event_id: "a", summary: "b", kind: "Promise!" }] })), "bad_memory_summary");
});

test("a remember_event needs a checkable basis", () => {
  const base = { kind: "remember_event", event_id: "e1", summary: "答应璃安去矿坑最深处找阿澈（还没做）" };
  assert.equal(validProposal(base), false, "no basis (the Round 14 Chrome sample): dropped");
  assert.equal(validProposal({ ...base, basis: "player_said" }), true);
  assert.equal(validProposal({ ...base, basis: "promise" }), false, "a promise without the action");
  assert.equal(validProposal({ ...base, basis: "promise", promise: { action_id: "MOVE_TO_KNOWN_LOCATION", target_id: "MINE_DEEP" } }), true,
    "well-formed here; whether she can go there is the game's check");
  assert.equal(validProposal({ ...base, basis: "promise", promise: { action_id: "OFFER_EXISTING_ITEM", target_id: "ITEM_X" } }), false);
  assert.equal(validProposal({ ...base, basis: "event" }), false, "an event without its source");
  assert.equal(validProposal({ ...base, basis: "event", source_event_id: "C28:REUNION" }), true);
  assert.equal(validProposal({ ...base, basis: "guess" }), false);
});

test("zh-v4 labels each memory by its basis, shows the plan status and the shareable messages", () => {
  assert.equal(DEFAULT_PROMPT, "zh-v5", "zh-v5 = zh-v4 plus the R17 decision field (same memory labels)");
  const sys = buildMessages(req({
    memory_summaries: [
      { event_id: "a", summary: "铃，你现在就去矿坑最深处，把阿澈带回来。", kind: "player_request" },
      { event_id: "b", summary: "答应了明早一起去钟塔路（还没做）", kind: "promise" },
      { event_id: "c", summary: "答应璃安去矿坑最深处找阿澈（还没做）", kind: "legacy" },
      { event_id: "d", summary: "Talked with NPC_QI.", kind: "npc_contact" },
      { event_id: "e", summary: "答应去图书馆告诉祈", kind: "promise_kept" },
      { event_id: "f", summary: "去图书馆", kind: "promise_failed" },
    ],
    current_plan: { status: "in_progress", steps: [
      { action_id: "MOVE_TO_KNOWN_LOCATION", target_id: "TOWN_LIBRARY", status: "committed" },
      { action_id: "SHARE_CLAIM", target_id: "NPC_QI", claim_id: "CLAIM_CHE_SAID_OLD_TOWER", status: "planned" },
    ] },
  }), "zh-v4")[0].content;
  assert.ok(sys.includes("璃安说过：「铃，你现在就去矿坑最深处，把阿澈带回来。」（这是她的话或请求，不代表你答应了"), "a request is labelled as hers");
  assert.ok(sys.includes("你答应过：答应了明早一起去钟塔路"), "a promise is labelled");
  assert.ok(sys.includes("旧对话记录（未核实"), "an old unchecked memory is labelled");
  assert.ok(sys.includes("已经发生：Talked with NPC_QI."), "an event is labelled as happened");
  assert.ok(sys.includes("你答应过、而且已经做到了：答应去图书馆告诉祈"), "a kept promise is labelled as done");
  assert.ok(sys.includes("你答应过，但没做成：去图书馆"), "a failed promise is labelled as not done");
  assert.ok(sys.includes("去图书馆：已经做完") && sys.includes("告诉祈：阿澈说过要去检查旧钟塔。：还没开始"), "plan steps with status");
  assert.ok(sys.includes("可以告诉祈（NPC_QI）：CLAIM_CHE_SAID_OLD_TOWER"), "the shareable message by id");
  assert.ok(!sys.includes("维护舱"), "no secret");
});

test("mock: 'tell Qi' shares a candidate message, 'ask Qi' only asks; no candidate -> no plan", () => {
  const tell = mockGenerate(req({}, "铃，把阿澈说的话转告给祈吧"));
  const steps = tell.proposals[0].steps.map((s) => s.action_id + ":" + (s.claim_id || s.target_id));
  assert.deepEqual(steps, ["MOVE_TO_KNOWN_LOCATION:TOWN_LIBRARY", "SHARE_CLAIM:CLAIM_CHE_SAID_OLD_TOWER"]);
  const ask = mockGenerate(req({}, "铃，替我问问祈那份记录"));
  assert.deepEqual(ask.proposals[0].steps.map((s) => s.action_id), ["MOVE_TO_KNOWN_LOCATION", "ASK_KNOWN_NPC", "LEAVE_NOTE"]);
  const none = mockGenerate(req({ share_candidates: [] }, "铃，把阿澈说的话转告给祈吧"));
  assert.equal(none.proposals.length, 0, "nothing she may pass on: no plan");
});
