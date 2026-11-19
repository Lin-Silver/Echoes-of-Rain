extends "res://tests/epilogue_case.gd"
## Round 17: a refusal is a refusal; an appointment is kept by a real arrival;
## an old save's kept label and its text rest on the same evidence.
## Entry: GameState.apply_ai_response (the formal commit entry) with the real
## call-80 reply (fixtures/r15_call80_call.json) and the QA probe inputs
## (build/independent-r16-review/probe.gd); movement: a real World walk built
## by the production World._move_ops; then the next request's context.

const CALL80 := "res://tests/fixtures/r15_call80_call.json"
const CALL80_SAVE := "res://tests/fixtures/r15_call80_done.json"


func _early_town() -> void:
	SaveManager.delete_all()
	GameState.new_game()
	var ops: Array = [{"op": "set_flag", "key": "CLASS_2"}, {"op": "set_player", "key": "class_id", "value": "WARRIOR"},
		{"op": "set_flag", "key": "MEET_LING"}, {"op": "meet_npc", "npc": "NPC_LING"}, {"op": "meet_npc", "npc": "NPC_QI"},
		{"op": "set_flag", "key": "ARRIVAL_NOTICE_SEEN"}, {"op": "set_flag", "key": "C01_STALL_SEEN"},
		{"op": "set_flag", "key": "QUEST_INVESTIGATIONS_OPEN"}, {"op": "set_flag", "key": "S04_INVITED"}, {"op": "set_flag", "key": "S04_DECLINED"},
		{"op": "npc_location", "npc": "NPC_LING", "location": "TOWN_NOTICE_BOARD"}]
	check(GameState.commit("SETUP", ops, "story", false), "rule setup: early town")


func _kinds() -> Array:
	return AiClient.build_request("NPC_LING", "后来呢？")["context"]["memory_summaries"].map(func(m: Dictionary) -> String: return String(m["kind"]))


## The real call-80 reply (plan move -> tell Qi + a promise), re-addressed to
## this state, with Ling's line replaced and the given decision (null = as
## recorded: none).
func _call80(speech: String, decision: Variant) -> Dictionary:
	var smp: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CALL80))
	var req: Dictionary = AiClient.build_request("NPC_LING", "去图书馆告诉祈好吗？")
	var resp: Dictionary = (smp["response"] as Dictionary).duplicate(true)
	resp["request_id"] = req["request_id"]
	resp["reference_revision"] = int(GameState.data["story_revision"])
	resp["speech"] = speech
	if decision != null:
		resp["decision"] = {"kind": decision}
	for i in resp["proposals"].size():
		resp["proposals"][i]["event_id"] = "%s:p%d" % [req["request_id"], i]
	return GameState.apply_ai_response("NPC_LING", req, resp)


func _appointment(decision: String) -> Dictionary:
	var req: Dictionary = AiClient.build_request("NPC_LING", "明早一起去钟塔路好吗？")
	var resp := {"schema_version": 1, "request_id": req["request_id"], "reference_revision": int(GameState.data["story_revision"]),
		"decision": {"kind": decision}, "speech": "嗯。", "proposals": [{"event_id": String(req["request_id"]) + ":p0", "kind": "remember_event",
		"basis": "promise", "summary": "明早一起去钟塔路", "promise": {"action_id": "MOVE_TO_KNOWN_LOCATION", "target_id": "TOWN_BELL_TOWER_ROAD"}}]}
	return GameState.apply_ai_response("NPC_LING", req, resp)


## --- 1. refusal ------------------------------------------------------------

func test_refusal_with_the_real_legal_plan_commits_nothing() -> void:
	for d in [null, "decline", "none"]:
		_early_town()
		var r := _call80("我不答应，也不会去。", d)
		print("  [r17] refuse+plan decision=", d, " committed=", r["committed"], " rejected=", r["rejected"].map(func(x: Dictionary) -> String: return String(x["reason"])))
		eq(r["committed"], [], "decision %s: no plan, no promise (QA: both committed)" % str(d))
		eq(r["confirm"].size() + r["counter"].size(), 0, "decision %s: nothing offered" % str(d))
		eq(GameState.npc("NPC_LING").get("action_plan"), null, "decision %s: she does not set out" % str(d))
		eq(_kinds(), [], "decision %s: the next turn carries no promise" % str(d))
		check(r["accepted"] and r["speech"] == "我不答应，也不会去。", "her refusal is still shown")


func test_refusal_with_a_bare_appointment_offers_nothing() -> void:
	_early_town()
	var r := _appointment("decline")
	eq(r["confirm"].size(), 0, "no confirmation after a refusal (R16 offered one)")
	eq(r["committed"], [], "nothing stored")
	eq(r["rejected"][0]["reason"], "declined", "refused as declined")


func test_explicit_accept_runs_the_plan_and_binds_the_promise() -> void:
	_early_town()
	var r := _call80("好，我去图书馆告诉祈。", "accept")
	eq(r["committed"].size(), 2, "plan and promise")
	eq(_kinds(), ["promise"], "to do")
	_early_town()
	r = _appointment("accept")
	eq(r["confirm"].size(), 1, "an accepted appointment is offered to the player")


func test_counter_suggestion_waits_for_the_player() -> void:
	_early_town()
	var req: Dictionary = AiClient.build_request("NPC_LING", "去森林找他吧。")
	var rid := String(req["request_id"])
	var resp := {"schema_version": 1, "request_id": rid, "reference_revision": int(GameState.data["story_revision"]),
		"decision": {"kind": "counter"}, "speech": "我去不了那么远。不过我可以去图书馆问问祈。", "proposals": [
		{"kind": "action_plan", "event_id": rid + ":p0", "template_id": "EV_LING_NOTE", "steps": [
			{"action_id": "MOVE_TO_KNOWN_LOCATION", "target_id": "TOWN_LIBRARY"}, {"action_id": "ASK_KNOWN_NPC", "target_id": "NPC_QI"}]},
		{"kind": "remember_event", "event_id": rid + ":p1", "basis": "promise", "summary": "去图书馆问祈",
			"promise": {"action_id": "MOVE_TO_KNOWN_LOCATION", "target_id": "TOWN_LIBRARY"}}]}
	var r := GameState.apply_ai_response("NPC_LING", req, resp)
	eq(r["committed"], [], "nothing runs before the player chooses")
	eq(r["counter"].size(), 2, "the other suggestion (plan + its promise) is held")
	eq(GameState.npc("NPC_LING").get("action_plan"), null, "she has not set out")
	var held: Array = r["counter"]
	var t := SaveManager.export_text()
	check(GameState.accept_counter(held), "the player chose it")
	eq(String(GameState.npc("NPC_LING")["action_plan"]["event_id"]), rid + ":p0", "now her plan is the suggestion")
	eq(_kinds(), ["promise"], "and the promise is the suggestion's, to do")
	check(not GameState.accept_counter(held), "choosing twice changes nothing")
	# The player said no instead: nothing ever ran.
	GameState.new_game()
	check(SaveManager.import_text(t)["ok"], "the state before the choice")
	eq(GameState.npc("NPC_LING").get("action_plan"), null, "declined by the player: no plan")
	eq(_kinds(), [], "and no promise")


## --- 2. an appointment is kept by a real arrival -----------------------------

func test_appointment_is_kept_only_on_real_arrival() -> void:
	_early_town()
	Settings.values["gateway_url"] = "http://127.0.0.1:9"
	GameState.data["player"]["area"] = "town"
	GameState.data["player"]["position"] = []
	GameState.data["player"]["spawn_tag"] = "x:1000"
	var r := _appointment("accept")
	check(GameState.confirm_promise(r["confirm"][0]), "the player confirmed: go to the bell tower road")
	bot = PlaythroughBot.new()
	bot.auto_answer = true
	add_child(bot)
	await bot.start_world()
	await bot.wait_idle()
	var ling: Npc = bot.world.area.npcs["NPC_LING"]
	# Authored walk, composed by the production World._move_ops (destination
	# written at departure, EN_ROUTE until the body arrives).
	check(GameState.commit("T:WALK:0", bot.world._move_ops("NPC_LING", "TOWN_BELL_TOWER_ROAD"), "story"), "she sets out (story walk)")
	check(ProposalValidator.en_route(GameState.data, "NPC_LING"), "en route")
	eq(_kinds(), ["promise"], "on the way: still to do (QA: kept)")
	check(await _until(func() -> bool: return ling.is_walking(), 300), "her body walks")
	await bot._frames(40)
	var mid := SaveManager.export_text()
	await _stop()
	GameState.new_game()
	check(SaveManager.import_text(mid)["ok"], "save and load mid-walk")
	eq(_kinds(), ["promise"], "after reload mid-walk: still to do")
	bot = PlaythroughBot.new()
	bot.auto_answer = true
	add_child(bot)
	await bot.start_world()
	var lb: Npc = bot.world.area.npcs.get("NPC_LING")
	print("  [r17] after reload: body=", lb != null, " x=", lb.position.x if lb else -1, " walking=", lb.is_walking() if lb else false,
		" target_x=", bot.world.area.location_x("NPC_LING", "TOWN_BELL_TOWER_ROAD"), " flags=", GameState.data["world"]["flags"].keys().filter(func(k: String) -> bool: return k.begins_with("EN_ROUTE")))
	var ok := await _until(func() -> bool: return not ProposalValidator.en_route(GameState.data, "NPC_LING"), 60 * 180)
	print("  [r17] then: x=", lb.position.x if lb else -1, " walking=", lb.is_walking() if lb else false)
	check(ok, "she arrives (the walk restarted from her origin after the reload)")
	eq(_kinds(), ["promise_kept"], "kept by her arrival")
	var m: Dictionary = GameState.npc("NPC_LING")["memories"].filter(func(x: Dictionary) -> bool: return x["kind"] == "promise")[0]
	var by := String(m["promise"]["kept_by"])
	check(by.begins_with("ARRIVE:"), "the evidence is the arrival commit (%s)" % by)
	GameState.commit("T:SAME", [{"op": "npc_location", "npc": "NPC_LING", "location": "TOWN_BELL_TOWER_ROAD"}], "story", false)
	eq(String(m["promise"]["kept_by"]), by, "a rewrite of the same place is not a new arrival")
	var t := SaveManager.export_text()
	await _stop()
	GameState.new_game()
	check(SaveManager.import_text(t)["ok"], "reload")
	eq(_kinds(), ["promise_kept"], "after reload: kept, once")
	eq(GameState.npc("NPC_LING")["memories"].filter(func(x: Dictionary) -> bool: return x["kind"] == "promise").size(), 1, "one appointment")


func test_appointment_text_claims_only_the_place() -> void:
	_early_town()
	var r := _appointment("accept")
	var text := AiClient.promise_text(r["confirm"][0]["promise"]["steps"])
	eq(text, AiClient.promise_text([{"action_id": "MOVE_TO_KNOWN_LOCATION", "target_id": "TOWN_BELL_TOWER_ROAD"}]), "only the place she can be checked to reach")
	check(not text.contains("明早") and not text.to_lower().contains("tomorrow") and not text.to_lower().contains("together"), "no time or company it cannot verify")
	GameState.confirm_promise(r["confirm"][0])
	var sent: Array = AiClient.build_request("NPC_LING", "我们约好了什么？")["context"]["memory_summaries"]
	eq(sent[0]["summary"], text, "the next turn states exactly the confirmed scope")


## --- 3. old save: the label and the text rest on the same evidence -----------

func test_old_save_contradictory_summary_never_gets_a_trusted_label() -> void:
	var old: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CALL80_SAVE))
	for m in old["npcs"]["NPC_LING"]["memories"]:
		if m["kind"] == "promise":
			m["summary"] = "我答应去矿坑找人。"  # the QA's derived old save
	GameState.new_game()
	check(SaveManager.import_text(SaveCodec.encode(old))["ok"], "the derived old save loads")
	var sent: Array = AiClient.build_request("NPC_LING", "后来呢？")["context"]["memory_summaries"]
	print("  [r17] old save context=", sent)
	eq(sent[0]["kind"], "promise_kept", "kept: the plan of its own request delivered")
	check(not String(sent[0]["summary"]).contains("矿坑"), "the mine text is not sent with that label (QA: it was)")
	eq(sent[0]["summary"], AiClient.promise_text(GameState.npc("NPC_LING")["action_plan"]["steps"]), "the text is rebuilt from the same plan")
	eq(String(GameState.npc("NPC_LING")["memories"].filter(func(x: Dictionary) -> bool: return x["kind"] == "promise")[0]["summary"]), "我答应去矿坑找人。",
		"the save itself is not rewritten")
	# Its plan replaced: no evidence -> unverified, with its old text labelled so.
	GameState.data["npcs"]["NPC_LING"]["action_plan"] = {"event_id": "req-other:p0", "status": "planned", "template_id": "EV_LING_NOTE",
		"steps": [{"action_id": "MOVE_TO_KNOWN_LOCATION", "target_id": "TOWN_LIBRARY", "claim_id": "", "status": "planned"}]}
	sent = AiClient.build_request("NPC_LING", "后来呢？")["context"]["memory_summaries"]
	eq(sent[0]["kind"], "legacy", "plan replaced: unverified")
	# The untouched real save still recalls the delivery correctly.
	GameState.new_game()
	check(SaveManager.import_text(FileAccess.get_file_as_string(CALL80_SAVE))["ok"], "the real call-80 save")
	sent = AiClient.build_request("NPC_LING", "后来呢？")["context"]["memory_summaries"]
	eq(sent[0]["kind"], "promise_kept", "real save: kept")
	check(String(sent[0]["summary"]).contains(tr(WorldRegistry.claim("CLAIM_CHE_SAID_OLD_TOWER")["summary_key"])), "and it says what she told Qi")
