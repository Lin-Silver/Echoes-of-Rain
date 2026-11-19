extends SceneTree
## Independent re-test entry for Round 17: the QA probe of
## build/independent-r16-review/probe.gd with the same inputs, plus the
## structured decision variants. Prints what is committed, what the player
## would be offered, and what the next request carries.
## Run: sh tools/godot_isolated.sh --headless --path game --script res://tests/probe_r17.gd


func _init() -> void:
	await process_frame
	var gs: Node = root.get_node("GameState")
	var sm: Node = root.get_node("SaveManager")
	var ai: Node = root.get_node("AiClient")
	sm.use_sandbox()
	sm.autosave_enabled = false
	var early := FileAccess.get_file_as_string("res://tests/fixtures/r12_ai_town.json")
	var real: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/r15_call80_call.json"))
	# 1. the real call-80 plan and promise with "我不答应，也不会去。"
	for variant in ["(as recorded: no decision)", "decline", "accept"]:
		sm.import_text(early)
		var req: Dictionary = ai.build_request("NPC_LING", "去图书馆告诉祈好吗？")
		var resp: Dictionary = real.response.duplicate(true)
		resp.request_id = req.request_id
		resp.reference_revision = gs.story_revision()
		resp.speech = "我不答应，也不会去。"
		if variant != "(as recorded: no decision)":
			resp["decision"] = {"kind": variant}
		for i in resp.proposals.size():
			resp.proposals[i].event_id = req.request_id + ":p" + str(i)
		var result: Dictionary = gs.apply_ai_response("NPC_LING", req, resp)
		print("REFUSE+PLAN decision=", variant, " committed=", result.committed, " rejected=", result.rejected.map(func(x): return x.reason),
			" offered=", result.confirm.size(), " plan=", gs.npc("NPC_LING").get("action_plan") != null,
			" ctx_kinds=", ai.build_request("NPC_LING", "后来呢？").context.memory_summaries.map(func(m): return m.kind))
	# 2. the real call-80 save with its promise summary replaced
	var old: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/r15_call80_done.json"))
	for m in old.npcs.NPC_LING.memories:
		if m.kind == "promise":
			m.summary = "我答应去矿坑找人。"
	print("OLD load=", sm.import_text(SaveCodec.encode(old)), " ctx=", ai.build_request("NPC_LING", "后来呢？").context.memory_summaries)
	# 3. appointment, authored departure, then the real arrival
	sm.import_text(early)
	var req2: Dictionary = ai.build_request("NPC_LING", "明早一起去钟塔路好吗？")
	var resp2 := {"schema_version": 1, "request_id": req2.request_id, "reference_revision": gs.story_revision(), "speech": "好，明早一起去。",
		"decision": {"kind": "accept"}, "proposals": [{"event_id": req2.request_id + ":p0", "kind": "remember_event", "basis": "promise",
		"summary": "明早一起去钟塔路", "promise": {"action_id": "MOVE_TO_KNOWN_LOCATION", "target_id": "TOWN_BELL_TOWER_ROAD"}}]}
	var r2: Dictionary = gs.apply_ai_response("NPC_LING", req2, resp2)
	print("confirm=", gs.confirm_promise(r2.confirm[0]), " shown=", ai.build_request("NPC_LING", "?").context.memory_summaries)
	var from: String = gs.npc("NPC_LING").location_id
	var key := "EN_ROUTE:NPC_LING:" + from
	print("authored departure=", gs.commit("QA:DEPART", [{"op": "npc_location", "npc": "NPC_LING", "location": "TOWN_BELL_TOWER_ROAD"}, {"op": "set_flag", "key": key}], "story", false),
		" in_transit=", ProposalValidator.en_route(gs.data, "NPC_LING"), " ctx=", ai.build_request("NPC_LING", "?").context.memory_summaries.map(func(m): return m.kind))
	print("arrival=", gs.commit("QA:ARRIVE", [{"op": "clear_flag", "key": key}], "story", false), " in_transit=", ProposalValidator.en_route(gs.data, "NPC_LING"),
		" ctx=", ai.build_request("NPC_LING", "?").context.memory_summaries.map(func(m): return m.kind))
	quit(0)
