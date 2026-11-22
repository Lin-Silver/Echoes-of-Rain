extends "res://tests/epilogue_case.gd"
## Round 24 (browser play with the real model: Ling could not tell what "that
## place" was one line after naming it): the conversation now open with an NPC
## goes back with each request as context.recent_turns (request DRAFT r5).
## The unit test always runs; the UI loop needs EOR_GATEWAY_E2E=1 and the MOCK
## gateway on 127.0.0.1:8787 (sh tools/run_tests.sh --e2e round24_ai_turns).

const URL := "http://127.0.0.1:8787"


func test_request_carries_the_last_eight_turns_and_nothing_else() -> void:
	GameState.new_game()
	var none: Dictionary = AiClient.build_request("NPC_LING", "hi")
	check(not none["context"].has("recent_turns"), "no conversation yet: the field is left out")
	var turns: Array = []
	for i in 10:
		turns.append({"player": "q%d" % i, "npc": "a%d" % i})
	turns.insert(9, {"player": "  ", "npc": "skipped"})  # an empty side is not a turn
	var r: Dictionary = AiClient.build_request("NPC_LING", "and then?", turns)
	var want: Array = []
	for i in range(3, 10):
		want.append({"player": "q%d" % i, "npc": "a%d" % i})
	eq(r["context"]["recent_turns"], want, "the last eight of the list, oldest first, the empty one dropped")
	var long: Dictionary = AiClient.build_request("NPC_LING", "x", [{"player": "雨".repeat(2000), "npc": "好".repeat(2000)}])
	eq(String(long["context"]["recent_turns"][0]["player"]).length(), AiClient.MAX_TEXT, "Lian's side within the contract")
	eq(String(long["context"]["recent_turns"][0]["npc"]).length(), 800, "the NPC's side within the contract")


## Real model, round 3 of the 2026-11-22 eval: Qi agreed to go and ask Ling;
## the ask failed (Ling had moved on), a later errand replaced the plan, and
## when asked about it Qi said she had never been asked. An errand she agrees
## to is now remembered as a promise bound to its plan, model promise or not.
func _plan_reply(steps: Array, with_promise: bool) -> Dictionary:
	var req: Dictionary = AiClient.build_request("NPC_LING", "帮我问问祈")
	var rid := String(req["request_id"])
	var proposals: Array = [{"kind": "action_plan", "event_id": rid + ":p0", "template_id": "EV_LING_NOTE", "steps": steps}]
	if with_promise:
		proposals.append({"kind": "remember_event", "event_id": rid + ":p1", "basis": "promise", "summary": "x", "promise": steps[0]})
	var resp := {"schema_version": 1, "request_id": rid, "reference_revision": int(GameState.data["story_revision"]),
		"decision": {"kind": "accept"}, "speech": "好。", "proposals": proposals}
	var r := GameState.apply_ai_response("NPC_LING", req, resp)
	r["plan_id"] = rid + ":p0"
	return r


func _promise_mems() -> Array:
	return GameState.npc("NPC_LING")["memories"].filter(func(m: Dictionary) -> bool: return String(m.get("kind", "")) == "promise")


func test_an_agreed_errand_outlives_its_plan() -> void:
	SaveManager.delete_all()
	GameState.new_game()
	var ops: Array = [{"op": "set_flag", "key": "CLASS_2"}, {"op": "set_player", "key": "class_id", "value": "WARRIOR"},
		{"op": "set_flag", "key": "MEET_LING"}, {"op": "meet_npc", "npc": "NPC_LING"}, {"op": "meet_npc", "npc": "NPC_QI"},
		{"op": "set_flag", "key": "QUEST_INVESTIGATIONS_OPEN"},
		{"op": "npc_location", "npc": "NPC_LING", "location": "TOWN_NOTICE_BOARD"}]
	check(GameState.commit("SETUP", ops, "story", false), "rule setup: early town")
	var ask := [{"action_id": "MOVE_TO_KNOWN_LOCATION", "target_id": "TOWN_LIBRARY"}, {"action_id": "ASK_KNOWN_NPC", "target_id": "NPC_QI"}]
	var r := _plan_reply(ask, false)
	eq(r["committed"].size(), 1, "the plan and its errand memory are one commit")
	eq(_promise_mems().size(), 1, "no model promise: the game remembers the errand itself")
	var m: Dictionary = _promise_mems()[0]
	eq(m["promise"]["plan_event_id"], r["plan_id"], "bound to that plan")
	eq(AiClient.memory_kind(GameState.data, "NPC_LING", m), "promise", "pending while the plan runs")
	# The ask fails (Qi is not there), then a later errand replaces the plan.
	var fail_ops: Array = []
	for i in 2:
		fail_ops.append({"op": "plan_step", "npc": "NPC_LING", "plan_event_id": r["plan_id"], "index": i,
			"status": "failed" if i == 1 else "committed", "note": "target_not_present"})
	check(GameState.commit(r["plan_id"] + ":fail1", fail_ops, "npc_action"), "the ask failed")
	var later := _plan_reply([{"action_id": "MOVE_TO_KNOWN_LOCATION", "target_id": "TOWN_SQUARE"}], false)
	eq(GameState.npc("NPC_LING")["action_plan"]["event_id"], later["plan_id"], "a later errand replaced the plan")
	var sent: Array = AiClient.build_request("NPC_LING", "你问了没")["context"]["memory_summaries"]
	var failed := sent.filter(func(x: Dictionary) -> bool: return x["kind"] == "promise_failed")
	eq(failed.size(), 1, "the failed errand still reaches the model as failed")
	eq(failed[0]["summary"], AiClient.promise_text(ask), "in the game's own words")
	# A model promise for the plan is not doubled.
	var before := _promise_mems().size()
	GameState.npc("NPC_LING")["action_plan"]["status"] = "completed"
	_plan_reply([{"action_id": "MOVE_TO_KNOWN_LOCATION", "target_id": "TOWN_LIBRARY"}], true)
	eq(_promise_mems().size(), before + 1, "the model's own promise is the only one")


func _key(code: Key, unicode: int = 0) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.unicode = unicode
	e.pressed = true
	Input.parse_input_event(e)
	await get_tree().physics_frame
	var u := e.duplicate()
	u.pressed = false
	u.unicode = 0
	Input.parse_input_event(u)
	await get_tree().physics_frame


func _type(text: String) -> void:
	for i in text.length():
		var c := text.substr(i, 1)
		var lower := c.to_lower()
		var code: Key = KEY_NONE
		if lower >= "a" and lower <= "z":
			code = (KEY_A + (lower.unicode_at(0) - "a".unicode_at(0))) as Key
		elif c == " ":
			code = KEY_SPACE
		await _key(code, c.unicode_at(0))


func _box() -> DialogueBox:
	return bot.world.dialogue


## Types one line into the open text box; returns the reply and the request sent.
func _say(text: String) -> Dictionary:
	check(await _until(func() -> bool: return _box()._mode == "input", 600), "the text box")
	await _type(text)
	await _key(KEY_ENTER)
	# Physics frames (real time in --e2e), as the other UI loops wait.
	for i in 60 * 20:
		if _box()._mode == "line":
			break
		await get_tree().physics_frame
	check(_box()._mode == "line", "a reply")
	var out := {"reply": _box()._text.text, "request": _box().last_ai["request"]}
	_box()._advance.emit()
	await get_tree().physics_frame
	return out


func _open_free_talk() -> void:
	var ling: Npc = bot.world.area.npcs["NPC_LING"]
	check(await bot.walk_to(ling.position.x + 10.0), "beside Ling")
	bot.world.player.input_override = null
	await bot._frames(2)
	await _key(KEY_E)
	check(await _until(func() -> bool: return _box()._mode == "choice" and _box().awaiting_choice, 600), "her talk menu")
	await _key(KEY_DOWN)
	await _key(KEY_ENTER)


## Early town, Ling at the notice board, the mock gateway online.
func _setup_town() -> void:
	SaveManager.delete_all()
	GameState.new_game()
	Settings.values["gateway_url"] = URL
	Settings.values["ai_enabled"] = true
	AiClient._token = ""
	var ops: Array = [{"op": "set_flag", "key": "CLASS_2"}, {"op": "set_player", "key": "class_id", "value": "WARRIOR"},
		{"op": "set_flag", "key": "MEET_LING"}, {"op": "meet_npc", "npc": "NPC_LING"},
		{"op": "set_flag", "key": "ARRIVAL_NOTICE_SEEN"}, {"op": "set_flag", "key": "C01_STALL_SEEN"},
		{"op": "set_flag", "key": "QUEST_INVESTIGATIONS_OPEN"}, {"op": "set_flag", "key": "S04_INVITED"}, {"op": "set_flag", "key": "S04_DECLINED"},
		{"op": "npc_location", "npc": "NPC_LING", "location": "TOWN_NOTICE_BOARD"}]
	check(GameState.commit("SETUP", ops, "story", false), "rule setup: early town")
	GameState.data["player"]["area"] = "town"
	GameState.data["player"]["position"] = []
	GameState.data["player"]["spawn_tag"] = "x:1000"
	bot = PlaythroughBot.new()
	bot.auto_answer = false
	add_child(bot)
	await bot.start_world()
	await bot.wait_idle()
	eq(await AiClient.check_status(), "online", "mock gateway reachable")


func test_ling_remembers_what_she_just_said_through_the_ui() -> void:
	if OS.get_environment("EOR_GATEWAY_E2E") != "1":
		skip("set EOR_GATEWAY_E2E=1 with the mock gateway running")
		return
	await _setup_town()
	await _open_free_talk()
	var first := await _say("where is a che")
	check(not first["request"]["context"].has("recent_turns"), "the first line of a conversation has no turns")
	var second := await _say("what you just said again")
	eq(second["request"]["context"]["recent_turns"], [{"player": "where is a che", "npc": first["reply"]}],
		"the second request carries the first exchange as the game showed it")
	check(second["reply"].contains(first["reply"]), "and the mock answers from it: %s" % second["reply"])
	# Leaving ends the conversation: a new one starts without turns.
	check(await _until(func() -> bool: return _box()._mode == "input", 600), "the text box again")
	await _key(KEY_ESCAPE)
	check(await _until(func() -> bool: return not _box().active, 600), "the talk is over")
	await _open_free_talk()
	var fresh := await _say("hello")
	check(not fresh["request"]["context"].has("recent_turns"), "a new conversation starts empty")
	check(await _until(func() -> bool: return _box()._mode == "input", 600), "the text box")
	await _key(KEY_ESCAPE)
	await _until(func() -> bool: return not _box().active, 600)
	await _stop()


## Types one line and collects every line shown until the text box is back.
func _say_all(text: String) -> Array:
	check(await _until(func() -> bool: return _box()._mode == "input", 600), "the text box")
	await _type(text)
	await _key(KEY_ENTER)
	var lines: Array = []
	for i in 60 * 20:
		await get_tree().physics_frame
		if _box()._mode == "line":
			if lines.is_empty() or lines[-1] != _box()._text.text:
				lines.append(_box()._text.text)
			_box()._advance.emit()
		elif _box()._mode == "input" and not lines.is_empty():
			break
	return lines


## Real model, round 3 of the 2026-11-22 eval: Qi said yes to a second errand
## while her first was still under way; the game dropped it without a word.
func test_a_second_errand_while_one_runs_is_said_not_taken_on() -> void:
	if OS.get_environment("EOR_GATEWAY_E2E") != "1":
		skip("set EOR_GATEWAY_E2E=1 with the mock gateway running")
		return
	await _setup_town()
	await _open_free_talk()
	var name := tr(WorldRegistry.npc("NPC_LING")["name_key"])
	var first := await _say_all("ask qi for me")
	check(first.size() >= 2 and first[-1].begins_with(tr("AI_DECISION_ACCEPT").split("%")[0]), "the first errand is taken on: %s" % [first])
	var plan: Dictionary = GameState.npc("NPC_LING")["action_plan"]
	var x0: float = bot.world.area.npcs["NPC_LING"].position.x
	for i in 60 * 3:  # 3 s of a real-time talk: she would be on her way by now
		await get_tree().physics_frame
	eq(String(GameState.npc("NPC_LING")["action_plan"]["status"]), "planned", "she does not set off while Lian is still talking with her")
	check(absf(bot.world.area.npcs["NPC_LING"].position.x - x0) < 4.0, "and stays where she is")
	var second := await _say_all("ask qi for me")
	eq(second[-1], tr("AI_DECISION_BUSY") % name, "the second yes is said not taken on")
	eq(GameState.npc("NPC_LING")["action_plan"]["event_id"], plan["event_id"], "the first errand is untouched")
	await _key(KEY_ESCAPE)
	await _until(func() -> bool: return not _box().active, 600)
	check(await _until(func() -> bool: return String(GameState.npc("NPC_LING")["action_plan"]["status"]) != "planned", 600),
		"the talk over, she sets off")
	await _stop()
