extends "res://tests/epilogue_case.gd"
## Round 16: what the game stores and tells the model about a promise must
## rest on its own records.
##  - QA probe (build/independent-r15-review/probe.gd): "我不答应" with a legal
##    MOVE vouching for "我答应去矿坑找人"; a real "met Qi" event vouching for
##    "我把书交给了顾". Both were stored and sent next turn as promise/event.
##  - QA probe on the real call-80 save (fixtures/r15_call80_done.json): the
##    promise named only the move; arrived but not yet told -> promise_kept.
##    An older plan could keep a fresh promise; a new plan undid a kept one.
## Now a promise binds to the plan accepted with it (all its steps), and is
## kept / failed / pending by that plan's own events and delivery evidence.

const CALL80 := "res://tests/fixtures/r15_call80_done.json"


func _early_town() -> void:
	SaveManager.delete_all()
	GameState.new_game()
	var ops: Array = [{"op": "set_flag", "key": "CLASS_2"}, {"op": "set_player", "key": "class_id", "value": "WARRIOR"},
		{"op": "set_flag", "key": "MEET_LING"}, {"op": "meet_npc", "npc": "NPC_LING"}, {"op": "meet_npc", "npc": "NPC_QI"},
		{"op": "set_flag", "key": "ARRIVAL_NOTICE_SEEN"}, {"op": "set_flag", "key": "C01_STALL_SEEN"},
		{"op": "set_flag", "key": "QUEST_INVESTIGATIONS_OPEN"}, {"op": "set_flag", "key": "S04_INVITED"}, {"op": "set_flag", "key": "S04_DECLINED"},
		{"op": "npc_location", "npc": "NPC_LING", "location": "TOWN_NOTICE_BOARD"}]
	check(GameState.commit("SETUP", ops, "story", false), "rule setup: early town")


func _reload() -> void:
	var t := SaveManager.export_text()
	GameState.new_game()
	check(SaveManager.import_text(t)["ok"], "save and load")


func _ctx() -> Array:
	return AiClient.build_request("NPC_LING", "后来呢？")["context"]["memory_summaries"]


func _kinds() -> Array:
	return _ctx().map(func(m: Dictionary) -> String: return String(m["kind"]))


func _promise_mem() -> Dictionary:
	for m in GameState.npc("NPC_LING")["memories"]:
		if String(m.get("kind", "")) == "promise":
			return m
	return {}


## The call-80 response shape: plan move -> tell Qi; promise names only the move.
func _tell_reply(claim: String = "CLAIM_CHE_SAID_OLD_TOWER") -> Dictionary:
	var req: Dictionary = AiClient.build_request("NPC_LING", "铃，麻烦你去图书馆，把这件事告诉祈。")
	var rid := String(req["request_id"])
	var resp := {"schema_version": 1, "request_id": rid, "reference_revision": int(GameState.data["story_revision"]), "decision": {"kind": "accept"},
		"speech": "好，我去图书馆找祈，把这件事告诉她。", "proposals": [
		{"kind": "action_plan", "event_id": rid + ":p0", "template_id": "EV_LING_NOTE", "steps": [
			{"action_id": "MOVE_TO_KNOWN_LOCATION", "target_id": "TOWN_LIBRARY"},
			{"action_id": "SHARE_CLAIM", "target_id": "NPC_QI", "claim_id": claim}]},
		{"kind": "remember_event", "event_id": rid + ":p1", "basis": "promise", "summary": "你答应去图书馆找祈，告诉她阿澈说过要去检查旧钟塔",
			"promise": {"action_id": "MOVE_TO_KNOWN_LOCATION", "target_id": "TOWN_LIBRARY"}}]}
	var r := GameState.apply_ai_response("NPC_LING", req, resp)
	r["plan_id"] = rid + ":p0"
	return r


func _status() -> String:
	var p: Variant = GameState.npc("NPC_LING").get("action_plan")
	return String(p["status"]) if typeof(p) == TYPE_DICTIONARY else ""


func _world() -> void:
	_early_town()
	Settings.values["gateway_url"] = "http://127.0.0.1:9"
	GameState.data["player"]["area"] = "town"
	GameState.data["player"]["position"] = []
	GameState.data["player"]["spawn_tag"] = "x:1000"
	bot = PlaythroughBot.new()
	bot.auto_answer = true
	add_child(bot)
	await bot.start_world()
	await bot.wait_idle()


func _restart() -> void:
	var t := SaveManager.export_text()
	await _stop()
	GameState.new_game()
	check(SaveManager.import_text(t)["ok"], "save and load")
	bot = PlaythroughBot.new()
	bot.auto_answer = true
	add_child(bot)
	await bot.start_world()


## --- 1. the QA probe, verbatim --------------------------------------------

func test_qa_probe_neither_contradiction_is_stored() -> void:
	GameState.new_game()
	GameState.commit("SETUP", [{"op": "meet_npc", "npc": "NPC_LING"}, {"op": "meet_npc", "npc": "NPC_QI"}, {"op": "set_flag", "key": "QUEST_INVESTIGATIONS_OPEN"},
		{"op": "remember", "npc": "NPC_LING", "event_id": "QA:meeting", "summary": "I met Qi.", "kind": "npc_contact"}], "story", false)
	var req: Dictionary = AiClient.build_request("NPC_LING", "去找祈好吗？")
	var resp := {"schema_version": 1, "request_id": req.request_id, "reference_revision": GameState.story_revision(), "speech": "我不答应。", "proposals": [
		{"kind": "remember_event", "event_id": req.request_id + ":p0", "basis": "promise", "summary": "我答应去矿坑找人。",
			"promise": {"action_id": "MOVE_TO_KNOWN_LOCATION", "target_id": "TOWN_LIBRARY"}},
		{"kind": "remember_event", "event_id": req.request_id + ":p1", "basis": "event", "source_event_id": "QA:meeting", "summary": "我把书交给了顾。"}]}
	var r := GameState.apply_ai_response("NPC_LING", req, resp)
	print("  [r16] probe: committed=", r["committed"], " rejected=", r["rejected"], " confirm=", r["confirm"].size())
	eq(r["committed"], [], "nothing stored by the model (QA: both were)")
	eq(r["confirm"].size(), 0, "R17: no decision (the QA input) -> nothing is even offered (R16 offered it)")
	eq(r["rejected"].map(func(x: Dictionary) -> String: return String(x["reason"])), ["no_decision", "already_remembered"],
		"the promise: no decision (R17); the event: a real event id does not vouch for another text")
	_reload()
	var ctx := _ctx()
	print("  [r16] probe: next context=", ctx)
	eq(ctx.map(func(m: Dictionary) -> String: return String(m["summary"])), ["I met Qi."], "next turn: only the real meeting")
	check(not ctx.any(func(m: Dictionary) -> bool: return String(m["kind"]).begins_with("promise")), "no promise")


## --- 2. the real call-80 save ----------------------------------------------

func test_call80_real_save_promise_follows_delivery() -> void:
	GameState.new_game()
	check(SaveManager.import_text(FileAccess.get_file_as_string(CALL80))["ok"], "the real call-80 save loads (Round 15)")
	var m := _promise_mem()
	eq(String(m.get("promise", {}).get("binding", "")), "", "its promise has no binding (Round 15 shape: the move only)")
	eq(_kinds(), ["promise_kept"], "delivered (Qi holds the report from Ling, step committed): kept")
	# The QA's middle state: arrived, not yet told (step 1 not committed, Qi has nothing).
	var mid: Dictionary = GameState.data.duplicate(true)
	var plan: Dictionary = mid["npcs"]["NPC_LING"]["action_plan"]
	plan["status"] = "in_progress"
	plan["steps"][1]["status"] = "planned"
	mid["event_ledger"]["applied_event_ids"].erase(String(plan["event_id"]) + ":s1")
	mid["npcs"]["NPC_QI"]["received_claims"] = []
	eq(AiClient.memory_kind(mid, "NPC_LING", m), "promise", "arrived but not yet told: still to do (QA: promise_kept)")
	# Another plan replaced it: that plan cannot speak for this promise.
	var later: Dictionary = GameState.data.duplicate(true)
	later["npcs"]["NPC_LING"]["action_plan"] = {"event_id": "req-later:p0", "status": "completed", "template_id": "EV_LING_NOTE",
		"steps": [{"action_id": "MOVE_TO_KNOWN_LOCATION", "target_id": "TOWN_LIBRARY", "claim_id": "", "status": "committed"}]}
	eq(AiClient.memory_kind(later, "NPC_LING", m), "legacy", "after its plan was replaced: unverified, recalled by evidence strength")
	eq(GameState.npc("NPC_QI")["received_claims"].size(), 1, "Qi's received message is kept")


## --- 3. bound promise through its whole life --------------------------------

func test_bound_tell_promise_lifecycle_with_saves() -> void:
	await _world()
	var r := _tell_reply()
	eq(r["committed"].size(), 2, "the plan and its promise")
	var pid := String(r["plan_id"])
	var m := _promise_mem()
	eq(m["promise"]["binding"], "plan", "bound to the plan")
	eq(m["promise"]["plan_event_id"], pid, "that plan")
	eq(m["promise"]["steps"].size(), 2, "all of it (move AND tell), not just the move it named")
	var want_text := AiClient.promise_text(m["promise"]["steps"])
	eq(_ctx()[0]["summary"], want_text, "the next turn sees the game's own words")
	eq(_kinds(), ["promise"], "before leaving: to do")
	var seen := {}
	var on_commit := func(eid: String) -> void:
		if eid == pid + ":s0":
			seen["arrived_kind"] = AiClient.memory_kind(GameState.data, "NPC_LING", _promise_mem())
			seen["arrived_save"] = SaveManager.export_text()
	GameState.state_changed.connect(on_commit)
	check(await _until(func() -> bool: return bot.world.area.npcs["NPC_LING"].is_walking(), 300), "on the way")
	eq(_kinds(), ["promise"], "on the way: to do")
	check(await _until(func() -> bool: return _status() == "completed", 60 * 60), "she told Qi")
	GameState.state_changed.disconnect(on_commit)
	eq(seen.get("arrived_kind"), "promise", "arrived, not yet told: to do (QA: kept)")
	eq(_kinds(), ["promise_kept"], "told: kept")
	await _restart()
	await bot._frames(60)
	eq(_kinds(), ["promise_kept"], "after reload: kept")
	# A later plan does not undo it, and does not take it over.
	var r2 := _tell_reply("CLAIM_CHE_MISSING")
	eq(r2["committed"].size(), 2, "a second commission to the same person")
	var ks := _kinds()
	eq(ks, ["promise_kept", "promise"], "the first stays kept; the second is its own, to do")
	check(await _until(func() -> bool: return _status() == "completed", 60 * 60), "the second delivered")
	eq(_kinds(), ["promise_kept", "promise_kept"], "each kept by its own delivery")
	eq(GameState.npc("NPC_QI")["received_claims"].size(), 2, "Qi has the two messages, once each")
	await _stop()
	# The middle save (arrived, not told) loads as to do.
	GameState.new_game()
	check(SaveManager.import_text(String(seen.get("arrived_save", ""))).get("ok", false), "the save made on arrival loads")
	eq(_kinds(), ["promise"], "middle save: to do")


func test_delivery_failure_is_failed_and_stays_failed() -> void:
	await _world()
	check(GameState.commit("T:QI_AWAY", [{"op": "npc_location", "npc": "NPC_QI", "location": "TOWN_SQUARE"}], "story", false), "rule setup: Qi is not at the library")
	var r := _tell_reply()
	eq(r["committed"].size(), 2, "plan and promise")
	check(await _until(func() -> bool: return _status() == "failed", 60 * 90), "Ling could not reach Qi: the plan failed")
	eq(_kinds(), ["promise_failed"], "the promise failed")
	eq(GameState.npc("NPC_QI")["received_claims"].size(), 0, "nothing delivered")
	await _restart()
	eq(_kinds(), ["promise_failed"], "after reload: failed")
	GameState.commit("T:QI_BACK", [{"op": "npc_location", "npc": "NPC_QI", "location": "TOWN_LIBRARY"}], "story", false)
	var r2 := _tell_reply()
	check(await _until(func() -> bool: return _status() == "completed", 60 * 60), "a new commission later succeeds")
	eq(_kinds(), ["promise_failed", "promise_kept"], "the old one stays failed; the new one is kept by its own delivery")
	await _stop()


func test_an_older_plan_cannot_keep_a_fresh_promise() -> void:
	_early_town()
	# An older ask of Qi, done (QA probe: it kept a fresh promise).
	GameState.data["npcs"]["NPC_LING"]["action_plan"] = {"event_id": "older:p0", "status": "completed", "template_id": "EV_LING_NOTE",
		"steps": [{"action_id": "MOVE_TO_KNOWN_LOCATION", "target_id": "TOWN_LIBRARY", "claim_id": "", "status": "committed"}]}
	GameState.data["event_ledger"]["applied_event_ids"].append("older:p0:s0")
	var r := _tell_reply()
	eq(r["committed"].size(), 2, "a new plan (the old one was complete) and its promise")
	var m := _promise_mem()
	eq(AiClient.memory_kind(GameState.data, "NPC_LING", m), "promise", "the older completed plan does not keep the fresh promise")


## --- 4. an appointment without a plan ---------------------------------------

func test_confirmed_appointment_is_kept_by_her_own_arrival() -> void:
	_early_town()
	var req: Dictionary = AiClient.build_request("NPC_LING", "我们说好了，明天早上一起去钟塔路看看，好吗？")
	var rid := String(req["request_id"])
	var resp := {"schema_version": 1, "request_id": rid, "reference_revision": int(GameState.data["story_revision"]), "decision": {"kind": "accept"}, "speech": "好。明天早上，钟塔路。",
		"proposals": [{"kind": "remember_event", "event_id": rid + ":p0", "basis": "promise", "summary": "答应了明早一起去钟塔路",
			"promise": {"action_id": "MOVE_TO_KNOWN_LOCATION", "target_id": "TOWN_BELL_TOWER_ROAD"}}]}
	var r := GameState.apply_ai_response("NPC_LING", req, resp)
	eq(r["committed"], [], "not stored by the model")
	eq(r["confirm"].size(), 1, "offered to the player")
	check(GameState.confirm_promise(r["confirm"][0]), "the player confirmed it")
	check(not GameState.confirm_promise(r["confirm"][0]), "confirming twice stores it once")
	eq(_kinds(), ["promise"], "to do")
	_reload()
	eq(_kinds(), ["promise"], "after reload: to do")
	GameState.commit("T:LING_ROAD", [{"op": "npc_location", "npc": "NPC_LING", "location": "TOWN_BELL_TOWER_ROAD"}], "npc_action", false)
	eq(_kinds(), ["promise_kept"], "her arrival keeps it")
	GameState.commit("T:LING_BACK", [{"op": "npc_location", "npc": "NPC_LING", "location": "TOWN_NOTICE_BOARD"}], "npc_action", false)
	_reload()
	eq(_kinds(), ["promise_kept"], "moving on later and reloading: still kept")
	# A promise to go where she cannot go is not even offered.
	req = AiClient.build_request("NPC_LING", "明天一起去矿坑吧。")
	resp = {"schema_version": 1, "request_id": req["request_id"], "reference_revision": int(GameState.data["story_revision"]), "decision": {"kind": "accept"}, "speech": "……",
		"proposals": [{"kind": "remember_event", "event_id": String(req["request_id"]) + ":p0", "basis": "promise", "summary": "答应去矿坑",
			"promise": {"action_id": "MOVE_TO_KNOWN_LOCATION", "target_id": "MINE_CAMP"}}]}
	r = GameState.apply_ai_response("NPC_LING", req, resp)
	eq(r["confirm"].size(), 0, "not offered")
	eq(r["rejected"][0]["reason"], "promise_location_not_allowed", "a place she cannot go")


func test_a_promise_must_be_part_of_the_plan_it_comes_with() -> void:
	_early_town()
	var req: Dictionary = AiClient.build_request("NPC_LING", "去图书馆吧。")
	var rid := String(req["request_id"])
	var resp := {"schema_version": 1, "request_id": rid, "reference_revision": int(GameState.data["story_revision"]), "decision": {"kind": "accept"}, "speech": "好。",
		"proposals": [{"kind": "action_plan", "event_id": rid + ":p0", "template_id": "EV_LING_NOTE", "steps": [{"action_id": "MOVE_TO_KNOWN_LOCATION", "target_id": "TOWN_LIBRARY"}]},
		{"kind": "remember_event", "event_id": rid + ":p1", "basis": "promise", "summary": "答应去钟塔前庭",
			"promise": {"action_id": "MOVE_TO_KNOWN_LOCATION", "target_id": "TOWER_FORECOURT"}}]}
	var r := GameState.apply_ai_response("NPC_LING", req, resp)
	eq(r["committed"].size(), 1, "the plan only")
	eq(r["rejected"][0]["reason"], "promise_not_in_plan", "a promise outside the plan it came with")


func test_story_and_contact_memories_are_unchanged() -> void:
	_early_town()
	GameState.commit("T:STORY", [{"op": "remember", "npc": "NPC_LING", "event_id": "C28:REUNION", "summary": "A-Che came home safely.", "kind": "relationship"},
		{"op": "remember", "npc": "NPC_LING", "event_id": "P:s1:a", "summary": "Talked with NPC_QI.", "kind": "npc_contact"}], "story", false)
	eq(_kinds(), ["relationship", "npc_contact"], "story and contact memories keep their kinds")
	eq(_ctx().map(func(m: Dictionary) -> String: return String(m["summary"])), ["A-Che came home safely.", "Talked with NPC_QI."], "and their texts")


## --- 5. offline replay of the recorded call-80 response ---------------------

func test_replay_call80_response_binds_the_whole_plan() -> void:
	_early_town()
	var smp: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/r15_call80_call.json"))
	var req: Dictionary = AiClient.build_request("NPC_LING", String(smp["request"]["player_text"]))
	req["request_id"] = String(smp["request"]["request_id"])
	var resp: Dictionary = (smp["response"] as Dictionary).duplicate(true)
	resp["reference_revision"] = int(GameState.data["story_revision"])
	var r0 := GameState.apply_ai_response("NPC_LING", req, resp.duplicate(true))
	print("  [r16] call80 replay as recorded: committed=", r0["committed"], " rejected=", r0["rejected"])
	eq(r0["committed"], [], "R17: the recorded reply states no decision -> conservative: nothing runs or is promised")
	_early_town()
	req = AiClient.build_request("NPC_LING", String(smp["request"]["player_text"]))
	req["request_id"] = String(smp["request"]["request_id"])
	resp["reference_revision"] = int(GameState.data["story_revision"])
	resp["decision"] = {"kind": "accept"}  # labelled: the same reply with an explicit acceptance
	var r := GameState.apply_ai_response("NPC_LING", req, resp)
	print("  [r16] call80 replay + accept: committed=", r["committed"], " rejected=", r["rejected"])
	eq(r["committed"].size(), 2, "the recorded plan and promise")
	var m := _promise_mem()
	eq(m["promise"]["plan_event_id"], String(smp["response"]["proposals"][0]["event_id"]), "bound to the recorded plan")
	eq(m["promise"]["steps"].map(func(s: Dictionary) -> String: return String(s["action_id"])), ["MOVE_TO_KNOWN_LOCATION", "SHARE_CLAIM"],
		"its whole plan, not only the move the model named")
	eq(_kinds(), ["promise"], "nothing happened yet: to do")


func test_contact_memories_from_ai_plans_are_trusted() -> void:
	_early_town()
	GameState.commit("req-abc:p0:s1", [{"op": "remember", "npc": "NPC_LING", "event_id": "req-abc:p0:s1:a", "summary": "Talked with NPC_QI.", "kind": "npc_contact"}], "npc_action", false)
	eq(_kinds(), ["npc_contact"], "a contact the game recorded after an AI plan step is not 'unverified'")
