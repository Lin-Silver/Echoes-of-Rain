extends "res://tests/epilogue_case.gd"
## Round 16 through the real game UI against the local MOCK gateway (a
## deterministic stand-in, not a model; its reply shapes copy the real
## samples): text typed into the game's box -> gateway -> Validator -> state
## -> save/load -> the NEXT request's context, read from the request the game
## really sent. Refusal (with the QA's contradictory promise), ask, tell (the
## call-80 shape: the promise names only the move), the follow-up after the
## delivery, and an appointment the player confirms.
## Runs only with EOR_GATEWAY_E2E=1 and the mock gateway on 127.0.0.1:8787.

const URL := "http://127.0.0.1:8787"


func _enabled() -> bool:
	if OS.get_environment("EOR_GATEWAY_E2E") != "1":
		skip("set EOR_GATEWAY_E2E=1 with the mock gateway running")
		return false
	return true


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


func _raw_until(cond: Callable, max_frames: int) -> bool:
	for i in max_frames:
		if cond.call():
			return true
		await get_tree().physics_frame
	return cond.call()


func _town() -> void:
	SaveManager.delete_all()
	GameState.new_game()
	Settings.values["gateway_url"] = URL
	Settings.values["ai_enabled"] = true
	AiClient._token = ""
	var ops: Array = [{"op": "set_flag", "key": "CLASS_2"}, {"op": "set_player", "key": "class_id", "value": "WARRIOR"},
		{"op": "set_flag", "key": "MEET_LING"}, {"op": "meet_npc", "npc": "NPC_LING"}, {"op": "meet_npc", "npc": "NPC_QI"},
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


## E on Ling, free talk, type, Enter; read the reply; answer any confirmation
## with `confirm` (0 = don't record, 1 = keep); leave. Returns the exchange.
func _talk(text: String, confirm: int = 0) -> Dictionary:
	var ling: Npc = bot.world.area.npcs["NPC_LING"]
	check(await bot.walk_to(ling.position.x + 10.0), "beside Ling")
	bot.world.player.input_override = null
	await bot._frames(2)
	await _key(KEY_E)
	check(await _raw_until(func() -> bool: return _box()._mode == "choice" and _box().awaiting_choice, 600), "her talk menu")
	await _key(KEY_DOWN)
	await _key(KEY_ENTER)  # free talk
	check(await _raw_until(func() -> bool: return _box()._mode == "input", 600), "the text box")
	await _type(text)
	await _key(KEY_ENTER)
	var out := {"reply": "", "confirm_text": ""}
	check(await _raw_until(func() -> bool: return _box()._mode == "line", 60 * 20), "a reply line")
	out["reply"] = _box()._text.text
	_box()._advance.emit()
	await get_tree().physics_frame
	for i in 600:
		await get_tree().physics_frame
		if not _box().active:
			break
		if _box()._mode == "choice" and _box().awaiting_choice:
			out["confirm_text"] = _box()._text.text
			for k in confirm:
				await _key(KEY_DOWN)
			await _key(KEY_ENTER)
			confirm = 0
		elif _box()._mode == "input":
			await _key(KEY_ESCAPE)
		elif _box()._mode == "line":
			_box()._advance.emit()
	check(await _raw_until(func() -> bool: return not _box().active, 600), "the talk is over")
	out["last"] = _box().last_ai.duplicate(true)
	return out


func _kinds_sent(ex: Dictionary) -> Array:
	return ex["last"]["request"]["context"]["memory_summaries"].map(func(m: Dictionary) -> String: return String(m["kind"]))


func _status() -> String:
	var p: Variant = GameState.npc("NPC_LING").get("action_plan")
	return String(p["status"]) if typeof(p) == TYPE_DICTIONARY else ""


func _restart() -> void:
	var t := SaveManager.export_text()
	await _stop()
	GameState.new_game()
	Settings.values["gateway_url"] = URL
	Settings.values["ai_enabled"] = true
	check(SaveManager.import_text(t)["ok"], "save and load")
	bot = PlaythroughBot.new()
	bot.auto_answer = false
	add_child(bot)
	await bot.start_world()
	await bot._frames(30)


func test_ui_refusal_ask_tell_followup_appointment() -> void:
	if not _enabled():
		return
	await _town()
	# 1. Refusal; the proposal still claims a promise (no plan): only offered.
	var ex := await _talk("go into the mine and bring him back")
	print("  [ui16] refusal reply=", ex["reply"], " | offered=", ex["confirm_text"])
	eq(ex["confirm_text"], "", "R17: a refusal offers nothing (R16 offered the contradictory promise)")
	var kinds: Array = GameState.npc("NPC_LING")["memories"].map(func(m: Dictionary) -> String: return String(m["kind"]))
	eq(kinds, ["player_request"], "declined (default): only Lian's words are stored")
	# 2. Ask: a meeting, no delivery.
	ex = await _talk("ask qi about the record")
	check(await _until(func() -> bool: return _status() == "completed", 60 * 60), "she asked Qi")
	eq(GameState.npc("NPC_QI")["received_claims"].size(), 0, "asking delivered nothing")
	# 3. Tell (the call-80 shape). Watch her arrival from before the talk.
	var at := {}
	var on_commit := func(eid: String) -> void:
		var pl: Variant = GameState.npc("NPC_LING").get("action_plan")
		if typeof(pl) == TYPE_DICTIONARY and eid == String(pl["event_id"]) + ":s0" and pl["steps"].size() == 2:
			for m in GameState.npc("NPC_LING")["memories"]:
				if m["kind"] == "promise" and String(m["promise"].get("plan_event_id", "")) == String(pl["event_id"]):
					at["kind"] = AiClient.memory_kind(GameState.data, "NPC_LING", m)
	GameState.state_changed.connect(on_commit)
	ex = await _talk("tell qi what he said")
	# R24: the earlier ask errand is remembered too; this is the tell plan's promise.
	var tell_id := String(GameState.npc("NPC_LING")["action_plan"]["event_id"])
	var pr: Dictionary = GameState.npc("NPC_LING")["memories"].filter(func(m: Dictionary) -> bool:
		return m["kind"] == "promise" and String(m["promise"].get("plan_event_id", "")) == tell_id)[0]
	eq(pr["promise"]["steps"].size(), 2, "the promise covers the whole plan (move AND tell)")
	check(await _until(func() -> bool: return _status() == "completed", 60 * 60), "she told Qi")
	GameState.state_changed.disconnect(on_commit)
	eq(at.get("kind"), "promise", "arrived, not yet told: to do")
	eq(GameState.npc("NPC_QI")["received_claims"].size(), 1, "Qi got it once")
	# 4. Follow-up: the request the game really sends carries the kept promise.
	ex = await _talk("did you do it")
	print("  [ui16] follow-up context kinds=", _kinds_sent(ex))
	check(_kinds_sent(ex).has("promise_kept"), "the follow-up request says the promise was kept")
	check(not _kinds_sent(ex).has("legacy"), "her real meeting with Qi is not marked unverified")
	await _restart()
	ex = await _talk("did you do it")
	check(_kinds_sent(ex).has("promise_kept"), "after reload, still kept in the request")
	eq(GameState.npc("NPC_QI")["received_claims"].size(), 1, "and Qi still has it once")
	# 5. Appointment: the player confirms the game's own words.
	ex = await _talk("tomorrow morning the bell tower road together", 1)
	print("  [ui16] appointment offered=", ex["confirm_text"])
	check(ex["confirm_text"].contains(AiClient.promise_text([{"action_id": "MOVE_TO_KNOWN_LOCATION", "target_id": "TOWN_BELL_TOWER_ROAD"}])), "the offer shows exactly what would be stored")
	var ap: Array = GameState.npc("NPC_LING")["memories"].filter(func(m: Dictionary) -> bool: return m["kind"] == "promise" and m["promise"]["binding"] == "confirmed")
	eq(ap.size(), 1, "kept once the player confirmed")
	await _restart()
	ex = await _talk("hello")
	var sent: Array = ex["last"]["request"]["context"]["memory_summaries"]
	check(sent.any(func(m: Dictionary) -> bool: return m["kind"] == "promise" and m["summary"] == AiClient.promise_text(ap[0]["promise"]["steps"])),
		"next turn after reload: the appointment, in the game's words, still to do")
	check(not sent.any(func(m: Dictionary) -> bool: return String(m["summary"]).contains("矿坑")), "the refused mine request never appears as a promise")
	await _stop()
