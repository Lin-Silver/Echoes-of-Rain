class_name SaveCodec
extends RefCounted
## Versioned save serialization, integrity hash, structural validation and
## migration. Matches contracts/local_save.schema.json (save_version 1).

const SAVE_VERSION := 1
const GAME_VERSION := "0.1.0-dev"
const NPC_IDS := ["NPC_LING", "NPC_QI", "NPC_YAN", "NPC_LI", "NPC_GU", "NPC_CHE"]


static func fresh_state() -> Dictionary:
	var npcs := {}
	for npc_id in NPC_IDS:
		var def := WorldRegistry.npc(npc_id)
		npcs[npc_id] = {
			"trust_hidden": int(def["initial_trust"]),
			"memory_event_ids": [],
			"memories": [],
			"known_claims": def["knows"].duplicate(),
			"received_claims": [],
			"location_id": String(def["home"]),
			"inventory": def["inventory"].duplicate(),
			"action_plan": null,
			"met": false,
			"ai_trust_window": {"beat": 0, "gained": 0, "lost": 0},
		}
	return {
		"save_version": SAVE_VERSION,
		"game_version": GAME_VERSION,
		"story_revision": 0,
		"player": {
			"class_id": "UNCHOSEN",
			"location_id": "TOWN_GATE",
			"area": "town",
			"position": [96, 416],
			"currency": 0,
			"inventory": {},
			"items": [],
			"equipment": {},
			"learned_skills": [],
			"loadout": [],
		},
		"world": {
			"evidence_ids": [],
			"evidence": {},
			"boss_defeated": false,
			"fast_travel_unlocked": false,
			"activated_fast_travel": [],
			"activated_respawn": [],
			"flags": {},
			"milestones": [],
			"notes": [],
			"journal_hints": [],
			"story_beat": 0,
			"last_respawn": "",
			"kills": {},
			"dropped_currency": null,
		},
		"npcs": npcs,
		"event_ledger": {
			"processed_request_ids": [],
			"applied_event_ids": [],
			"event_log": [],
		},
		"metadata": {
			"created_at": Time.get_datetime_string_from_system(true),
			"saved_at": "",
			"play_time_sec": 0,
			"content_hash": "",
		},
	}


## Serializes with an integrity hash over the canonical payload.
static func encode(state: Dictionary) -> String:
	var copy: Dictionary = normalize(state.duplicate(true))
	copy["metadata"]["saved_at"] = Time.get_datetime_string_from_system(true)
	copy["metadata"]["content_hash"] = ""
	copy["metadata"]["content_hash"] = content_hash(copy)
	return JSON.stringify(copy, "\t", true)


static func content_hash(state: Dictionary) -> String:
	var copy: Dictionary = state.duplicate(true)
	copy["metadata"]["content_hash"] = ""
	return JSON.stringify(copy, "", true).sha256_text()


## Returns { ok: bool, state: Dictionary, error: String, migrated_from: int }.
static func decode(text: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return _fail("not_json")
	var state: Dictionary = normalize(parsed)
	var version := int(state.get("save_version", -1))
	var migrated_from := -1
	if version < SAVE_VERSION:
		var m := migrate(state)
		if not m["ok"]:
			return _fail(m["error"])
		state = m["state"]
		migrated_from = version
	elif version > SAVE_VERSION:
		return _fail("save_from_newer_version")
	else:
		var meta: Variant = state.get("metadata")
		if typeof(meta) != TYPE_DICTIONARY or String(meta.get("content_hash", "")) == "":
			return _fail("missing_hash")
		if content_hash(state) != meta["content_hash"]:
			return _fail("hash_mismatch")
	var err := validate_structure(state)
	if err != "":
		return _fail(err)
	fill_defaults(state)
	return {"ok": true, "state": state, "error": "", "migrated_from": migrated_from}


## Same save_version, newer build: add any keys introduced since the save was
## written (never overwrites existing values). Runs after integrity checks.
static func fill_defaults(state: Dictionary) -> void:
	var fresh := fresh_state()
	for section in ["player", "world", "event_ledger", "metadata"]:
		if not state.has(section):
			state[section] = fresh[section]
			continue
		for k in fresh[section].keys():
			if not state[section].has(k):
				state[section][k] = fresh[section][k]
	for npc_id in fresh["npcs"].keys():
		for k in fresh["npcs"][npc_id].keys():
			if not state["npcs"][npc_id].has(k):
				state["npcs"][npc_id][k] = fresh["npcs"][npc_id][k]
		# 0.1.0 builds before the mine stored ore as ITEM_ORE_COMMON.
		var inv: Dictionary = state["npcs"][npc_id].get("inventory", {})
		if inv.has("ITEM_ORE_COMMON"):
			inv["MAT_ORE_COMMON"] = int(inv.get("MAT_ORE_COMMON", 0)) + int(inv["ITEM_ORE_COMMON"])
			inv.erase("ITEM_ORE_COMMON")


## Migration from the pre-release v0 layout (flat flags, no ledger split).
static func migrate(old: Dictionary) -> Dictionary:
	var version := int(old.get("save_version", -1))
	if version != 0:
		return {"ok": false, "error": "unsupported_save_version"}
	var s := fresh_state()
	s["story_revision"] = int(old.get("revision", 0))
	s["player"]["class_id"] = String(old.get("class", "UNCHOSEN"))
	for f in old.get("flags", []):
		s["world"]["flags"][String(f)] = true
	for eid in old.get("evidence", []):
		if ["E_F", "E_M", "E_S", "E_T"].has(eid):
			s["world"]["evidence_ids"].append(eid)
			s["world"]["evidence"][eid] = {"status": "verified", "source": "migrated_v0", "revision": 0}
	s["event_ledger"]["applied_event_ids"] = old.get("events", []).duplicate()
	var trust: Dictionary = old.get("trust", {})
	for npc_id in trust.keys():
		if s["npcs"].has(npc_id):
			s["npcs"][npc_id]["trust_hidden"] = clampi(int(trust[npc_id]), 0, 100)
	return {"ok": true, "state": s}


static func validate_structure(s: Dictionary) -> String:
	for key in ["save_version", "game_version", "story_revision", "player", "world", "npcs", "event_ledger"]:
		if not s.has(key):
			return "missing_" + key
	if typeof(s["story_revision"]) != TYPE_INT or s["story_revision"] < 0:
		return "bad_story_revision"
	var p: Variant = s["player"]
	if typeof(p) != TYPE_DICTIONARY or not ["UNCHOSEN", "WARRIOR", "MAGE"].has(p.get("class_id")):
		return "bad_player"
	var w: Variant = s["world"]
	if typeof(w) != TYPE_DICTIONARY:
		return "bad_world"
	for eid in w.get("evidence_ids", []):
		if not ["E_F", "E_M", "E_S", "E_T"].has(eid):
			return "bad_evidence"
	if typeof(w.get("boss_defeated")) != TYPE_BOOL or typeof(w.get("fast_travel_unlocked")) != TYPE_BOOL:
		return "bad_world_flags"
	if w["fast_travel_unlocked"] and not w["boss_defeated"]:
		return "fast_travel_without_boss"
	for npc_id in NPC_IDS:
		var n: Variant = s["npcs"].get(npc_id)
		if typeof(n) != TYPE_DICTIONARY:
			return "missing_npc_" + npc_id
		var t: Variant = n.get("trust_hidden")
		if typeof(t) != TYPE_INT or t < 0 or t > 100:
			return "bad_trust_" + npc_id
	var l: Variant = s["event_ledger"]
	if typeof(l) != TYPE_DICTIONARY or typeof(l.get("applied_event_ids")) != TYPE_ARRAY or typeof(l.get("processed_request_ids")) != TYPE_ARRAY:
		return "bad_ledger"
	return ""


## JSON parsing yields floats for all numbers; turn whole floats back into
## ints recursively so hashes and type checks are stable across round trips.
static func normalize(v: Variant) -> Variant:
	match typeof(v):
		TYPE_FLOAT:
			if is_finite(v) and v == floorf(v) and absf(v) < 9.0e15:
				return int(v)
			return v
		TYPE_DICTIONARY:
			var d: Dictionary = v
			for k in d.keys():
				d[k] = normalize(d[k])
			return d
		TYPE_ARRAY:
			var a: Array = v
			for i in a.size():
				a[i] = normalize(a[i])
			return a
	return v


static func _fail(err: String) -> Dictionary:
	return {"ok": false, "state": {}, "error": err, "migrated_from": -1}
