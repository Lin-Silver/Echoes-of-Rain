class_name StateOps
extends RefCounted
## Pure, deterministic state mutations. Each op is a Dictionary with "op".
## apply() returns "" on success or an error string (state may be partially
## modified, so callers must apply ops to a copy and discard it on error).

const NPC_UNAVAILABLE_UNTIL := {"NPC_CHE": "RESCUE_5"}


static func apply(state: Dictionary, op: Dictionary) -> String:
	match String(op.get("op", "")):
		"set_flag":
			state["world"]["flags"][String(op["key"])] = true
		"clear_flag":
			state["world"]["flags"].erase(String(op["key"]))
		"milestone":
			var id := String(op["id"])
			if not state["world"]["milestones"].has(id):
				state["world"]["milestones"].append(id)
			state["world"]["flags"][id] = true
		"add_evidence":
			var eid := String(op["id"])
			if not ["E_F", "E_M", "E_S", "E_T"].has(eid):
				return "unknown_evidence"
			if not state["world"]["evidence_ids"].has(eid):
				state["world"]["evidence_ids"].append(eid)
			state["world"]["evidence"][eid] = {"status": "verified", "source": String(op.get("source", "")), "revision": state["story_revision"] + 1}
			state["world"]["flags"][eid + "_VERIFIED"] = true
		"set_player":
			var key := String(op["key"])
			if key == "class_id":
				if not ["WARRIOR", "MAGE"].has(op["value"]):
					return "bad_class"
				if state["player"]["class_id"] != "UNCHOSEN":
					return "class_locked"
			state["player"][key] = op["value"]
		"trust":
			var npc_state: Dictionary = state["npcs"].get(String(op["npc"]), {})
			if npc_state.is_empty():
				return "unknown_npc"
			var delta := int(op["delta"])
			npc_state["trust_hidden"] = clampi(int(npc_state["trust_hidden"]) + delta, 0, 100)
			if op.get("ai", false):
				var beat := int(state["world"]["story_beat"])
				var w: Dictionary = npc_state["ai_trust_window"]
				if int(w["beat"]) != beat:
					w["beat"] = beat
					w["gained"] = 0
					w["lost"] = 0
				if delta > 0:
					w["gained"] = int(w["gained"]) + delta
				else:
					w["lost"] = int(w["lost"]) - delta
		"remember":
			var npc_state: Dictionary = state["npcs"].get(String(op["npc"]), {})
			if npc_state.is_empty():
				return "unknown_npc"
			var mem_id := String(op["event_id"])
			if npc_state["memory_event_ids"].has(mem_id):
				return "duplicate_memory"
			npc_state["memory_event_ids"].append(mem_id)
			var mem := {
				"event_id": mem_id,
				"summary": String(op.get("summary", "")).left(360),
				"kind": String(op.get("kind", "event")),
				"revision": state["story_revision"] + 1,
			}
			# Provenance of model memories (R15): the request or event it rests
			# on, and for a promise the checked action.
			if op.has("source"):
				mem["source"] = String(op["source"])
			if typeof(op.get("promise")) == TYPE_DICTIONARY:
				mem["promise"] = (op["promise"] as Dictionary).duplicate()
			npc_state["memories"].append(mem)
			var cap := WorldRegistry.limit("max_memories_per_npc")
			while npc_state["memories"].size() > cap:
				# Only the summary list is trimmed; memory_event_ids stays complete.
				npc_state["memories"].pop_front()
		"learn_claim":
			var npc_state: Dictionary = state["npcs"].get(String(op["npc"]), {})
			if npc_state.is_empty():
				return "unknown_npc"
			var claim_id := String(op["claim"])
			if WorldRegistry.claim(claim_id).is_empty():
				return "unknown_claim"
			var claim_type := String(op.get("claim_type", "reported_claim"))
			if not ["fact", "reported_claim", "inference", "false_belief"].has(claim_type):
				return "bad_claim_type"
			if claim_type == "fact":
				if not npc_state["known_claims"].has(claim_id):
					npc_state["known_claims"].append(claim_id)
			else:
				for rc in npc_state["received_claims"]:
					if rc["claim"] == claim_id and rc["sender"] == op.get("sender", ""):
						return ""
				npc_state["received_claims"].append({
					"claim": claim_id, "claim_type": claim_type,
					"origin": String(op.get("origin", "")), "sender": String(op.get("sender", "")),
					"evidence_id": String(op.get("evidence_id", "")), "disclosure_scope": String(op.get("scope", "private")),
					"revision": state["story_revision"] + 1,
				})
		"npc_location":
			var npc_state: Dictionary = state["npcs"].get(String(op["npc"]), {})
			if npc_state.is_empty():
				return "unknown_npc"
			if WorldRegistry.location(String(op["location"])).is_empty():
				return "unknown_location"
			npc_state["location_id"] = String(op["location"])
			# R16: an appointment the player confirmed ("go to X") is kept by her
			# own arrival there, recorded once, never undone by later moves.
			for m in npc_state["memories"]:
				var pr: Variant = m.get("promise")
				if String(m.get("kind", "")) == "promise" and typeof(pr) == TYPE_DICTIONARY and String(pr.get("binding", "")) == "confirmed" \
						and String(pr.get("kept_by", "")) == "" and not pr.get("steps", []).is_empty() \
						and String(pr["steps"][0]["action_id"]) == "MOVE_TO_KNOWN_LOCATION" and String(pr["steps"][0]["target_id"]) == String(op["location"]):
					pr["kept_by"] = "revision:%d" % (int(state["story_revision"]) + 1)
		"set_plan":
			var npc_state: Dictionary = state["npcs"].get(String(op["npc"]), {})
			if npc_state.is_empty():
				return "unknown_npc"
			npc_state["action_plan"] = op["plan"]
		"plan_step":
			var npc_state: Dictionary = state["npcs"].get(String(op["npc"]), {})
			var plan: Variant = npc_state.get("action_plan")
			if typeof(plan) != TYPE_DICTIONARY or plan["event_id"] != op["plan_event_id"]:
				return "plan_mismatch"
			var idx := int(op["index"])
			if idx < 0 or idx >= plan["steps"].size():
				return "bad_step"
			plan["steps"][idx]["status"] = String(op["status"])
			if op.has("note"):
				plan["steps"][idx]["note"] = String(op["note"])
			plan["status"] = _plan_status(plan)
		"give_item":
			var npc_state: Dictionary = state["npcs"].get(String(op["npc"]), {})
			var item := String(op["item"])
			var have := int(npc_state.get("inventory", {}).get(item, 0))
			if have <= 0:
				return "item_not_in_inventory"
			npc_state["inventory"][item] = have - 1
			var inv: Dictionary = state["player"]["inventory"]
			inv[item] = int(inv.get(item, 0)) + 1
		"leave_note":
			state["world"]["notes"].append({
				"id": String(op["id"]), "npc": String(op["npc"]),
				"location": String(op["location"]), "read": false,
			})
		"journal_hint":
			if not state["world"]["journal_hints"].has(String(op["id"])):
				state["world"]["journal_hints"].append(String(op["id"]))
		"currency":
			var c := int(state["player"]["currency"]) + int(op["amount"])
			if c < 0:
				return "insufficient_currency"
			state["player"]["currency"] = c
		"material":
			var inv: Dictionary = state["player"]["inventory"]
			var n := int(inv.get(String(op["id"]), 0)) + int(op["amount"])
			if n < 0:
				return "insufficient_material"
			inv[String(op["id"])] = n
		"grant_item":
			var item: Dictionary = op["item"]
			for it in state["player"]["items"]:
				if it["uid"] == item["uid"]:
					return "duplicate_item"
			if not ItemRules.data()["bases"].has(item.get("base", "")):
				return "unknown_item_base"
			state["player"]["items"].append(item.duplicate(true))
		"grant_generated":
			# Deterministic: the same seed always yields the same item/uid.
			var gen := ItemRules.generate(String(op["base"]), String(op["quality"]), String(op["seed"]))
			var err := apply(state, {"op": "grant_item", "item": gen})
			if err != "":
				return err
			if String(op.get("equip", "")) != "":
				return apply(state, {"op": "equip", "slot": String(op["equip"]), "uid": gen["uid"]})
		"init_loadout":
			if not state["player"]["loadout"].is_empty():
				return "loadout_already_set"
			for id in op["actives"]:
				if not state["player"]["learned_skills"].has(id):
					return "not_learned"
			state["player"]["loadout"] = op["actives"].duplicate()
		"count_kill":
			var kills: Dictionary = state["world"]["kills"]
			kills[String(op["key"])] = int(kills.get(String(op["key"]), 0)) + 1
		"replace_item":
			var item: Dictionary = op["item"]
			var idx := -1
			for i in state["player"]["items"].size():
				if state["player"]["items"][i]["uid"] == item["uid"]:
					idx = i
			if idx < 0:
				return "unknown_item"
			state["player"]["items"][idx] = item.duplicate(true)
		"equip":
			var slot := String(op["slot"])
			if not ItemRules.data()["slots"].has(slot):
				return "bad_slot"
			var uid := String(op["uid"])
			if uid == "":
				state["player"]["equipment"].erase(slot)
				return ""
			var found: Variant = null
			for it in state["player"]["items"]:
				if it["uid"] == uid:
					found = it
			if found == null:
				return "unknown_item"
			var base: Dictionary = ItemRules.data()["bases"][found["base"]]
			if not ItemRules.slot_accepts(slot, found["base"]):
				return "wrong_slot"
			if base["class"] != "" and base["class"] != state["player"]["class_id"]:
				return "wrong_class"
			for s in state["player"]["equipment"].keys():
				if state["player"]["equipment"][s] == uid and s != slot:
					state["player"]["equipment"].erase(s)
			state["player"]["equipment"][slot] = uid
		"learn_skill":
			var sid := String(op["skill"])
			var sk := SkillRules.skill(sid)
			if sk.is_empty() or sk["class"] != state["player"]["class_id"]:
				return "cannot_learn"
			if not state["player"]["learned_skills"].has(sid):
				state["player"]["learned_skills"].append(sid)
		"set_loadout":
			var err := SkillRules.check_loadout(state["player"], op["actives"], String(op["location"]))
			if err != "":
				return err
			state["player"]["loadout"] = op["actives"].duplicate()
		"activate_node":
			var key := "activated_fast_travel" if op.get("kind", "") == "travel" else "activated_respawn"
			if not state["world"][key].has(String(op["id"])):
				state["world"][key].append(String(op["id"]))
			if op.get("kind", "") != "travel":
				state["world"]["last_respawn"] = String(op["id"])
		"drop_currency":
			var amount := int(op["amount"])
			if amount < 0 or amount > int(state["player"]["currency"]):
				return "bad_drop"
			state["player"]["currency"] = int(state["player"]["currency"]) - amount
			# Only the most recent drop can be recovered (earlier one is lost).
			state["world"]["dropped_currency"] = {"area": String(op["area"]), "x": int(op["x"]), "y": int(op["y"]), "amount": amount}
		"recover_currency":
			var d: Variant = state["world"].get("dropped_currency")
			if typeof(d) != TYPE_DICTIONARY:
				return "nothing_dropped"
			state["player"]["currency"] = int(state["player"]["currency"]) + int(d["amount"])
			state["world"]["dropped_currency"] = null
		"boss_victory":
			# Decision 29: BOSS_DEFEATED and FAST_TRAVEL_UNLOCKED land in ONE commit.
			state["world"]["boss_defeated"] = true
			state["world"]["fast_travel_unlocked"] = true
			state["world"]["flags"]["BOSS_DEFEATED"] = true
			state["world"]["flags"]["FAST_TRAVEL_UNLOCKED"] = true
		"meet_npc":
			var npc_state: Dictionary = state["npcs"].get(String(op["npc"]), {})
			if npc_state.is_empty():
				return "unknown_npc"
			npc_state["met"] = true
		_:
			return "unknown_op"
	return ""


static func _plan_status(plan: Dictionary) -> String:
	var all_done := true
	for s in plan["steps"]:
		if s["status"] == "failed" or s["status"] == "cancelled":
			return "failed"
		if s["status"] != "committed":
			all_done = false
	return "completed" if all_done else "in_progress"


static func npc_available(state: Dictionary, npc_id: String) -> bool:
	if NPC_UNAVAILABLE_UNTIL.has(npc_id):
		return bool(state["world"]["flags"].get(NPC_UNAVAILABLE_UNTIL[npc_id], false))
	return true


static func relationship_band(npc_state: Dictionary) -> String:
	if not npc_state.get("met", false):
		return "unknown"
	var t := int(npc_state["trust_hidden"])
	if t < 20:
		return "distant"
	if t < 50:
		return "neutral"
	if t < 75:
		return "close"
	return "trusted"
