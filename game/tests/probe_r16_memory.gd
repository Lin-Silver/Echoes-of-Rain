extends SceneTree
## Independent re-test entry for Round 16 (the QA probe of
## build/independent-r15-review/probe.gd, same inputs, current API). Prints
## what the game commits and what the next request would carry.
## Run: sh tools/godot_isolated.sh --headless --path game --script res://tests/probe_r16_memory.gd


func _init() -> void:
	await process_frame
	var gs: Node = root.get_node("GameState")
	var sm: Node = root.get_node("SaveManager")
	var ai: Node = root.get_node("AiClient")
	sm.use_sandbox()
	sm.autosave_enabled = false
	gs.new_game()
	gs.commit("SETUP", [{"op": "meet_npc", "npc": "NPC_LING"}, {"op": "meet_npc", "npc": "NPC_QI"}, {"op": "set_flag", "key": "QUEST_INVESTIGATIONS_OPEN"},
		{"op": "remember", "npc": "NPC_LING", "event_id": "QA:meeting", "summary": "I met Qi.", "kind": "npc_contact"}], "story", false)
	var req: Dictionary = ai.build_request("NPC_LING", "去找祈好吗？")
	var resp := {"schema_version": 1, "request_id": req.request_id, "reference_revision": gs.story_revision(), "speech": "我不答应。", "proposals": [
		{"kind": "remember_event", "event_id": req.request_id + ":p0", "basis": "promise", "summary": "我答应去矿坑找人。", "promise": {"action_id": "MOVE_TO_KNOWN_LOCATION", "target_id": "TOWN_LIBRARY"}},
		{"kind": "remember_event", "event_id": req.request_id + ":p1", "basis": "event", "source_event_id": "QA:meeting", "summary": "我把书交给了顾。"}]}
	var result: Dictionary = gs.apply_ai_response("NPC_LING", req, resp)
	print("accepted=", result.accepted, " committed=", result.committed, " rejected=", result.rejected, " offered_to_player=", result.confirm.size())
	var txt: String = sm.export_text()
	gs.new_game()
	print("reload=", sm.import_text(txt))
	print("next context=", ai.build_request("NPC_LING", "后来呢？").context.memory_summaries)
	# A fresh promise bound to its own plan vs an older completed plan / a replacement.
	var st: Dictionary = gs.data
	var m := {"kind": "promise", "event_id": "new:p1", "source": "new", "promise": {"binding": "plan", "plan_event_id": "new:p0",
		"steps": [{"action_id": "ASK_KNOWN_NPC", "target_id": "NPC_QI", "claim_id": ""}]}}
	st["npcs"]["NPC_LING"]["action_plan"] = {"event_id": "older:p0", "steps": [{"action_id": "ASK_KNOWN_NPC", "target_id": "NPC_QI", "claim_id": "", "status": "committed"}]}
	st["event_ledger"]["applied_event_ids"].append("older:p0:s0")
	var with_older: String = ai.memory_kind(st, "NPC_LING", m)
	st["npcs"]["NPC_LING"]["action_plan"] = {"event_id": "other:p0", "steps": []}
	print("fresh promise with older plan=", with_older, " after replacing plan=", ai.memory_kind(st, "NPC_LING", m))
	# The real call-80 save in the QA's middle state: arrived, not yet told.
	gs.new_game()
	sm.import_text(FileAccess.get_file_as_string("res://tests/fixtures/r15_call80_done.json"))
	var real: Dictionary = gs.data.duplicate(true)
	var ling: Dictionary = real.npcs.NPC_LING
	var pr: Dictionary = ling.memories.filter(func(x: Dictionary) -> bool: return x.kind == "promise")[0]
	print("call80 as saved (delivered)=", ai.memory_kind(real, "NPC_LING", pr))
	var plan: Dictionary = ling.action_plan
	plan.status = "in_progress"
	plan.steps[1].status = "planned"
	real.event_ledger.applied_event_ids.erase(String(plan.event_id) + ":s1")
	real.npcs.NPC_QI.received_claims = []
	print("call80 simulated after arrival, before delivery=", ai.memory_kind(real, "NPC_LING", pr), " deliver_step=", plan.steps[1].status)
	quit(0)
