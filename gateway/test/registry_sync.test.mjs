// The prompt's server-side copies of registry facts must equal the game's registry.
import { test } from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { NPC_LOCATIONS, TEMPLATE_ACTIONS } from "../src/knowledge.js";

const reg = JSON.parse(readFileSync(new URL("../../game/data/world/registry.json", import.meta.url), "utf8"));

test("NPC locations match the registry", () => {
  for (const [id, npc] of Object.entries(reg.npcs)) assert.deepEqual(NPC_LOCATIONS[id], npc.allowed_locations, id);
});

test("template actions match the registry", () => {
  for (const [id, t] of Object.entries(reg.templates)) assert.deepEqual(TEMPLATE_ACTIONS[id], t.actions, id);
});

test("every event an NPC can know has prompt text in both languages", async () => {
  const { EVENT_TEXT } = await import("../src/knowledge.js");
  const { EVENT_TEXT_EN } = await import("../src/prompts_en.js");
  const ek = reg.event_knowledge;
  const ids = new Set([...ek.public, ...Object.keys(ek.witnesses), ...Object.values(ek.public_after).flat(),
    ...ek.heard_ending, ...Object.values(ek.by_memory).flat()]);
  for (const t of Object.values(ek.told)) for (const v of Object.values(t)) v.forEach((x) => ids.add(x));
  ids.delete("CLASS_2"); // a mechanics flag (class chosen), never described to the model
  for (const id of ids) {
    assert.ok(EVENT_TEXT[id], `zh text for ${id}`);
    assert.ok(EVENT_TEXT_EN[id], `en text for ${id}`);
  }
});
