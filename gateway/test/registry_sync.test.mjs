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
