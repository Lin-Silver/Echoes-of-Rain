extends "res://tests/epilogue_case.gd"
## Round 15: waiting for a slow model. Against the local MOCK gateway answering
## every dialogue EOR_MOCK_DELAY_MS late (gateway/src/dev_server.mjs; a test
## aid, not a model). Esc stops the wait; the fixed story goes on; the late
## reply changes nothing - not the scene, the save, the ledger or the next
## conversation. Runs only with EOR_DELAY_GATEWAY=<url> (6 s delay expected).
## Run WITHOUT --fixed-fps: HTTP timers and the delay are real time.

var _url := ""


func _enabled() -> bool:
	_url = OS.get_environment("EOR_DELAY_GATEWAY")
	if _url == "":
		skip("set EOR_DELAY_GATEWAY to a mock gateway started with EOR_MOCK_DELAY_MS=6000")
		return false
	return true


func _key(code: Key, unicode: int = 0) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.unicode = unicode
	e.pressed = true
	Input.parse_input_event(e)
	await bot._frames(1)
	var u := e.duplicate()
	u.pressed = false
	u.unicode = 0
	Input.parse_input_event(u)
	await bot._frames(1)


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


## Raw key and frame waits: the bot's dialogue autopilot (inside bot._frames)
## advances any line on the frame it appears, so lines are watched without it.
func _raw_key(code: Key) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = true
	Input.parse_input_event(e)
	await get_tree().physics_frame
	var u := e.duplicate()
	u.pressed = false
	Input.parse_input_event(u)
	await get_tree().physics_frame


func _raw_until(cond: Callable, max_frames: int) -> bool:
	for i in max_frames:
		if cond.call():
			return true
		await get_tree().physics_frame
	return cond.call()


func _box() -> DialogueBox:
	return bot.world.dialogue


func _town() -> void:
	SaveManager.delete_all()
	GameState.new_game()
	Settings.values["gateway_url"] = _url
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
	eq(await AiClient.check_status(), "online", "the delayed mock gateway is up")


## E on Ling, free talk, type, Enter; returns once the box is waiting.
func _ask_ling(text: String) -> void:
	var ling: Npc = bot.world.area.npcs["NPC_LING"]
	if not _box().active:
		check(await bot.walk_to(ling.position.x + 10.0), "beside Ling")
		bot.world.player.input_override = null
		await bot._frames(2)
		await _key(KEY_E)
		check(await _until(func() -> bool: return _box()._mode == "choice" and _box().awaiting_choice, 900), "her talk menu")
		await bot._frames(2)
		await _key(KEY_DOWN)
		await _key(KEY_ENTER)  # free talk
	check(await _until(func() -> bool: return _box()._mode == "input", 600), "the text box")
	await bot._frames(10)
	await _type(text)
	await _key(KEY_ENTER)
	check(await _until(func() -> bool: return _box()._mode == "waiting", 120), "waiting for the reply")
	eq(_box()._tag.text, tr("DIALOGUE_WAIT_CANCEL_HINT"), "the box says Esc stops waiting")


func _wall(ms: int) -> void:
	var end := Time.get_ticks_msec() + ms
	while Time.get_ticks_msec() < end:
		await get_tree().process_frame


## What a model reply could change: Ling's plan, trust, AI memories, the
## processed request ids, AI events in the ledger. (Story events of the
## scene the player walks into are not the reply's and are left out.)
func _ling_state() -> Dictionary:
	var n: Dictionary = GameState.npc("NPC_LING")
	var ai_mems: Array = n["memories"].filter(func(m: Dictionary) -> bool: return String(m["event_id"]).begins_with("req-"))
	var ai_events: Array = GameState.data["event_ledger"]["applied_event_ids"].filter(func(e: String) -> bool: return e.begins_with("req-"))
	return {"plan": n.get("action_plan"), "trust": n["trust_hidden"], "ai_mems": ai_mems,
		"processed": GameState.data["event_ledger"]["processed_request_ids"].duplicate(), "ai_events": ai_events}


func test_cancel_then_story_goes_on_and_the_late_reply_changes_nothing() -> void:
	if not _enabled():
		return
	await _town()
	var before := _ling_state()
	await _ask_ling("Could you check the library record with Qi")
	var t0 := Time.get_ticks_msec()
	await _wall(1000)
	await _raw_key(KEY_ESCAPE)
	check(await _raw_until(func() -> bool: return _box()._mode == "line" and _box()._text.text == tr("DIALOGUE_WAIT_CANCELLED"), 120), "Esc: told the wait is over")
	check(not get_tree().paused, "Esc stopped the wait, it did not open the pause menu")
	bot.auto_answer = true
	check(await _until(func() -> bool: return not _box().active, 600), "the talk ends")
	eq(_ling_state(), before, "nothing changed by cancelling")
	check(await bot.use_id("to_archive"), "the fixed path: the archive door")
	check(await bot.wait_area("archive"), "in the archive")
	check(SaveManager.save_game("manual"), "saved in the archive")
	var saved := {"ledger": GameState.data["event_ledger"].duplicate(true), "npcs": GameState.data["npcs"].duplicate(true)}
	var slot := FileAccess.get_file_as_string(SaveManager.main_path)
	await _wall(maxi(0, 6000 + 2500 - (Time.get_ticks_msec() - t0)))  # the late reply has come back by now
	print("  [wait] late reply window over after ", Time.get_ticks_msec() - t0, " ms")
	eq(_ling_state(), before, "the late reply changed nothing (no plan, trust, memory, processed id)")
	eq(String(GameState.data["player"]["area"]), "archive", "the scene is untouched")
	eq({"ledger": GameState.data["event_ledger"], "npcs": GameState.data["npcs"]}, saved, "ledger and NPCs are as they were saved")
	eq(FileAccess.get_file_as_string(SaveManager.main_path), slot, "the save slot was not rewritten")
	await _stop()


func test_a_late_reply_is_not_taken_for_the_next_one() -> void:
	if not _enabled():
		return
	await _town()
	await _ask_ling("Could you check the library record with Qi")  # reply 1: a library plan
	await _wall(1000)
	await _raw_key(KEY_ESCAPE)
	check(await _raw_until(func() -> bool: return _box()._mode == "line" and _box()._text.text == tr("DIALOGUE_WAIT_CANCELLED"), 120), "cancelled")
	_box()._advance.emit()
	check(await _until(func() -> bool: return not _box().active, 600), "out of the talk")
	await _ask_ling("I will help you look for him")  # reply 2: support (trust + her words)
	var t2 := Time.get_ticks_msec()
	check(await _raw_until(func() -> bool: return _box()._mode == "line", 60 * 30), "a reply is shown")
	var shown := _box()._text.text
	print("  [wait] shown after ", Time.get_ticks_msec() - t2, " ms: ", shown)
	check(Time.get_ticks_msec() - t2 >= 5000, "it is reply 2 (it took the full delay), not the earlier late one")
	eq(GameState.npc("NPC_LING").get("action_plan"), null, "reply 1's library plan was never applied")
	var mems: Array = GameState.npc("NPC_LING")["memories"]
	eq(mems.size(), 1, "reply 2's memory only")
	eq(mems[0]["kind"], "player_request", "her words, as her request")
	eq(mems[0]["summary"], "I will help you look for him", "Lian's own words")
	bot.auto_answer = true
	await _stop()
