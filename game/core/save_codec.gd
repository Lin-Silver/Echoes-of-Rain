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
			"explored": {},
			"tracked_quest": "",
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
## Never throws: every consumed field is type-checked before use, so a bad
## file yields a clear error in debug AND release builds.
static func decode(text: String) -> Dictionary:
	var json := JSON.new()
	if json.parse(text) != OK or typeof(json.data) != TYPE_DICTIONARY:
		return _fail("not_json")
	var state: Dictionary = normalize(json.data)
	var version_v: Variant = state.get("save_version", -1)
	if typeof(version_v) != TYPE_INT:
		return _fail("bad_save_version")
	var version: int = version_v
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
		if typeof(meta) != TYPE_DICTIONARY or typeof(meta.get("content_hash")) != TYPE_STRING or String(meta["content_hash"]) == "":
			return _fail("missing_hash")
		if content_hash(state) != meta["content_hash"]:
			return _fail("hash_mismatch")
	var shape := _check_sections(state)
	if shape != "":
		return _fail(shape)
	fill_defaults(state)
	var err := validate_structure(state)
	if err != "":
		return _fail(err)
	_rename_legacy_ids(state)
	return {"ok": true, "state": state, "error": "", "migrated_from": migrated_from}


## Top-level containers must have the right type before defaults are merged.
static func _check_sections(s: Dictionary) -> String:
	for key in ["player", "world", "npcs", "event_ledger"]:
		if typeof(s.get(key)) != TYPE_DICTIONARY:
			return "bad_" + key
	if s.has("metadata") and typeof(s["metadata"]) != TYPE_DICTIONARY:
		return "bad_metadata"
	for npc_id in NPC_IDS:
		if typeof(s["npcs"].get(npc_id)) != TYPE_DICTIONARY:
			return "missing_npc_" + npc_id
	return ""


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


## Renames ids from older builds. Runs only AFTER validate_structure, so every
## inventory here is already a {String: non-negative int} dictionary; a bad
## container or count is rejected by validation, never coerced.
static func _rename_legacy_ids(state: Dictionary) -> void:
	for npc_id in NPC_IDS:
		# 0.1.0 builds before the mine stored ore as ITEM_ORE_COMMON.
		var inv: Dictionary = state["npcs"][npc_id]["inventory"]
		if inv.has("ITEM_ORE_COMMON"):
			inv["MAT_ORE_COMMON"] = int(inv.get("MAT_ORE_COMMON", 0)) + int(inv["ITEM_ORE_COMMON"])
			inv.erase("ITEM_ORE_COMMON")


## Migration from the pre-release v0 layout (flat flags, no ledger split).
## The container is shape-checked first; nothing is coerced silently.
static func migrate(old: Dictionary) -> Dictionary:
	if old.get("save_version") != 0:
		return {"ok": false, "error": "unsupported_save_version"}
	var err := _check_v0(old)
	if err != "":
		return {"ok": false, "error": err}
	var s := fresh_state()
	s["story_revision"] = int(old.get("revision", 0))
	s["player"]["class_id"] = String(old.get("class", "UNCHOSEN"))
	for f in old.get("flags", []):
		s["world"]["flags"][String(f)] = true
	for eid in old.get("evidence", []):
		if EVIDENCE.has(eid) and not s["world"]["evidence_ids"].has(eid):
			s["world"]["evidence_ids"].append(eid)
			s["world"]["evidence"][eid] = {"status": "verified", "source": "migrated_v0", "revision": 0}
	s["event_ledger"]["applied_event_ids"] = old.get("events", []).duplicate()
	var trust: Dictionary = old.get("trust", {})
	for npc_id in trust.keys():
		if s["npcs"].has(npc_id):
			s["npcs"][npc_id]["trust_hidden"] = clampi(int(trust[npc_id]), 0, 100)
	return {"ok": true, "state": s}


static func _check_v0(o: Dictionary) -> String:
	if o.has("revision") and (typeof(o["revision"]) != TYPE_INT or o["revision"] < 0):
		return "bad_v0_revision"
	if o.has("class") and not CLASSES.has(o["class"]):
		return "bad_v0_class"
	for key in ["flags", "evidence", "events"]:
		if o.has(key) and not _is_str_array(o[key]):
			return "bad_v0_" + key
	if o.has("trust"):
		if typeof(o["trust"]) != TYPE_DICTIONARY:
			return "bad_v0_trust"
		for k in o["trust"].keys():
			if typeof(k) != TYPE_STRING or not (typeof(o["trust"][k]) in [TYPE_INT, TYPE_FLOAT]):
				return "bad_v0_trust"
	return ""


const CLASSES := ["UNCHOSEN", "WARRIOR", "MAGE"]
const EVIDENCE := ["E_F", "E_M", "E_S", "E_T"]
const PLAN_STATES := ["planned", "in_progress", "completed", "failed"]
const STEP_STATES := ["planned", "in_progress", "committed", "failed", "cancelled"]
const CLAIM_TYPES := ["fact", "reported_claim", "inference", "false_belief"]


## Validates every field the running game consumes. A valid hash does not
## make a save runnable, so this runs for every decoded save.
static func validate_structure(s: Dictionary) -> String:
	for key in ["save_version", "game_version", "story_revision", "player", "world", "npcs", "event_ledger"]:
		if not s.has(key):
			return "missing_" + key
	if typeof(s["game_version"]) != TYPE_STRING:
		return "bad_game_version"
	if not _is_nonneg_int(s["story_revision"]):
		return "bad_story_revision"
	var e := _check_player(s["player"])
	if e != "":
		return e
	e = _check_world(s["world"])
	if e != "":
		return e
	for npc_id in NPC_IDS:
		e = _check_npc(npc_id, s["npcs"][npc_id])
		if e != "":
			return e
	var l: Dictionary = s["event_ledger"]
	if not _is_str_array(l.get("applied_event_ids")) or not _is_str_array(l.get("processed_request_ids")):
		return "bad_ledger"
	if typeof(l.get("event_log")) != TYPE_ARRAY:
		return "bad_ledger"
	for entry in l["event_log"]:
		if typeof(entry) != TYPE_DICTIONARY or typeof(entry.get("event_id")) != TYPE_STRING:
			return "bad_event_log"
	return ""


static func _check_player(p: Dictionary) -> String:
	if not CLASSES.has(p.get("class_id")):
		return "bad_player_class"
	var area_v: Variant = p.get("area")
	if typeof(area_v) != TYPE_STRING or not WorldRegistry.data()["areas"].has(area_v) or not WorldRegistry.area_implemented(area_v):
		return "bad_player_area"
	if typeof(p.get("location_id")) != TYPE_STRING or not WorldRegistry.data()["locations"].has(p["location_id"]):
		return "bad_player_location"
	var pos: Variant = p.get("position")
	if typeof(pos) != TYPE_ARRAY or not (pos.size() == 0 or pos.size() == 2):
		return "bad_player_position"
	for v in pos:
		if not (typeof(v) in [TYPE_INT, TYPE_FLOAT]) or not is_finite(float(v)) or float(v) < -1000.0 or float(v) > 100000.0:
			return "bad_player_position"
	if p.has("spawn_tag") and typeof(p["spawn_tag"]) != TYPE_STRING:
		return "bad_player_spawn"
	if not _is_nonneg_int(p.get("currency")):
		return "bad_player_currency"
	if not _is_count_dict(p.get("inventory")):
		return "bad_player_inventory"
	var items: Variant = p.get("items")
	if typeof(items) != TYPE_ARRAY:
		return "bad_player_items"
	var uids := {}
	var idata := ItemRules.data()
	for it in items:
		if typeof(it) != TYPE_DICTIONARY or typeof(it.get("uid")) != TYPE_STRING or String(it["uid"]) == "" or uids.has(it["uid"]):
			return "bad_item"
		uids[it["uid"]] = it
		if not idata["bases"].has(it.get("base")) or not idata["qualities"].has(it.get("quality")):
			return "bad_item"
		if not _is_nonneg_int(it.get("level")) or int(it["level"]) > int(idata["upgrade"]["max_level"]):
			return "bad_item"
		if typeof(it.get("affixes")) != TYPE_ARRAY or it["affixes"].size() > 4:
			return "bad_item"
		for a in it["affixes"]:
			if typeof(a) != TYPE_DICTIONARY or not idata["affix_ranges"].has(a.get("stat")) or not _is_nonneg_int(a.get("value")):
				return "bad_item"
	var eq: Variant = p.get("equipment")
	if typeof(eq) != TYPE_DICTIONARY:
		return "bad_equipment"
	for slot in eq.keys():
		if not idata["slots"].has(slot) or not uids.has(eq[slot]) or not ItemRules.slot_accepts(slot, uids[eq[slot]]["base"]):
			return "bad_equipment"
	var learned: Variant = p.get("learned_skills")
	if not _is_str_array(learned):
		return "bad_learned_skills"
	for sid in learned:
		var sk := SkillRules.skill(sid)
		if sk.is_empty() or sk["class"] != p["class_id"]:
			return "bad_learned_skills"
	var lo: Variant = p.get("loadout")
	if not _is_str_array(lo) or lo.size() > 3:
		return "bad_loadout"
	for sid in lo:
		if not learned.has(sid) or SkillRules.skill(sid).get("slot", "") != "active":
			return "bad_loadout"
	return ""


static func _check_world(w: Dictionary) -> String:
	if not _is_str_array(w.get("evidence_ids")):
		return "bad_evidence"
	for eid in w["evidence_ids"]:
		if not EVIDENCE.has(eid):
			return "bad_evidence"
	if typeof(w.get("evidence")) != TYPE_DICTIONARY:
		return "bad_evidence"
	for k in w["evidence"].keys():
		if not EVIDENCE.has(k) or typeof(w["evidence"][k]) != TYPE_DICTIONARY:
			return "bad_evidence"
	if typeof(w.get("boss_defeated")) != TYPE_BOOL or typeof(w.get("fast_travel_unlocked")) != TYPE_BOOL:
		return "bad_world_flags"
	if w["fast_travel_unlocked"] and not w["boss_defeated"]:
		return "fast_travel_without_boss"
	for key in ["activated_fast_travel", "activated_respawn", "milestones", "journal_hints"]:
		if not _is_str_array(w.get(key)):
			return "bad_" + key
	if typeof(w.get("flags")) != TYPE_DICTIONARY:
		return "bad_flags"
	for k in w["flags"].keys():
		if typeof(k) != TYPE_STRING or typeof(w["flags"][k]) != TYPE_BOOL:
			return "bad_flags"
	if typeof(w.get("notes")) != TYPE_ARRAY:
		return "bad_notes"
	for n in w["notes"]:
		if typeof(n) != TYPE_DICTIONARY or typeof(n.get("id")) != TYPE_STRING or typeof(n.get("npc")) != TYPE_STRING or typeof(n.get("location")) != TYPE_STRING:
			return "bad_notes"
	if not _is_nonneg_int(w.get("story_beat")):
		return "bad_story_beat"
	var lr: Variant = w.get("last_respawn")
	if typeof(lr) != TYPE_STRING or (lr != "" and not WorldRegistry.data().get("checkpoints", {}).has(lr)):
		return "bad_last_respawn"
	var dc: Variant = w.get("dropped_currency")
	if dc != null:
		if typeof(dc) != TYPE_DICTIONARY or typeof(dc.get("area")) != TYPE_STRING or not _is_nonneg_int(dc.get("amount")):
			return "bad_dropped_currency"
		if not (typeof(dc.get("x")) in [TYPE_INT, TYPE_FLOAT]) or not (typeof(dc.get("y")) in [TYPE_INT, TYPE_FLOAT]):
			return "bad_dropped_currency"
	if not _is_count_dict(w.get("kills")):
		return "bad_kills"
	# R25: the quest the guide follows ("" = the main quest); any id is safe,
	# an unknown or finished one simply falls back to the main quest.
	var tq: Variant = w.get("tracked_quest", "")
	if typeof(tq) != TYPE_STRING or String(tq).length() > 64:
		return "bad_tracked_quest"
	# Seen map chunks per area (MapScreen): {area_id: [non-negative int, ...]}.
	var ex: Variant = w.get("explored")
	if typeof(ex) != TYPE_DICTIONARY:
		return "bad_explored"
	for k in ex.keys():
		if typeof(k) != TYPE_STRING or not WorldRegistry.data().get("areas", {}).has(k) or typeof(ex[k]) != TYPE_ARRAY or ex[k].size() > 4096:
			return "bad_explored"
		for i in ex[k]:
			if not _is_nonneg_int(i):
				return "bad_explored"
	return ""


static func _check_npc(npc_id: String, n: Dictionary) -> String:
	var t: Variant = n.get("trust_hidden")
	if typeof(t) != TYPE_INT or t < 0 or t > 100:
		return "bad_trust_" + npc_id
	var bad := "bad_npc_" + npc_id
	if typeof(n.get("met")) != TYPE_BOOL or not _is_str_array(n.get("memory_event_ids")) or not _is_count_dict(n.get("inventory")):
		return bad
	if typeof(n.get("location_id")) != TYPE_STRING or not WorldRegistry.data()["locations"].has(n["location_id"]):
		return bad
	if typeof(n.get("memories")) != TYPE_ARRAY:
		return bad
	for m in n["memories"]:
		if typeof(m) != TYPE_DICTIONARY or typeof(m.get("event_id")) != TYPE_STRING or typeof(m.get("summary")) != TYPE_STRING:
			return bad
	if not _is_str_array(n.get("known_claims")):
		return bad
	for c in n["known_claims"]:
		if WorldRegistry.claim(c).is_empty():
			return bad
	if typeof(n.get("received_claims")) != TYPE_ARRAY:
		return bad
	for rc in n["received_claims"]:
		if typeof(rc) != TYPE_DICTIONARY or typeof(rc.get("claim")) != TYPE_STRING or WorldRegistry.claim(rc["claim"]).is_empty():
			return bad
		if not CLAIM_TYPES.has(rc.get("claim_type")) or typeof(rc.get("sender")) != TYPE_STRING:
			return bad
	var w: Variant = n.get("ai_trust_window")
	if typeof(w) != TYPE_DICTIONARY or not _is_nonneg_int(w.get("beat")) or not _is_nonneg_int(w.get("gained")) or not _is_nonneg_int(w.get("lost")):
		return bad
	var plan: Variant = n.get("action_plan")
	if plan != null:
		if typeof(plan) != TYPE_DICTIONARY or typeof(plan.get("event_id")) != TYPE_STRING or not PLAN_STATES.has(plan.get("status")):
			return bad
		if typeof(plan.get("steps")) != TYPE_ARRAY or plan["steps"].is_empty() or plan["steps"].size() > 4:
			return bad
		for st in plan["steps"]:
			if typeof(st) != TYPE_DICTIONARY or not WorldRegistry.data()["action_ids"].has(st.get("action_id")):
				return bad
			if typeof(st.get("target_id")) != TYPE_STRING or not STEP_STATES.has(st.get("status")):
				return bad
	return ""


static func _is_nonneg_int(v: Variant) -> bool:
	return typeof(v) == TYPE_INT and v >= 0


static func _is_str_array(v: Variant) -> bool:
	if typeof(v) != TYPE_ARRAY:
		return false
	for x in v:
		if typeof(x) != TYPE_STRING:
			return false
	return true


static func _is_count_dict(v: Variant) -> bool:
	if typeof(v) != TYPE_DICTIONARY:
		return false
	for k in v.keys():
		if typeof(k) != TYPE_STRING or not _is_nonneg_int(v[k]):
			return false
	return true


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
