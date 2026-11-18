extends "res://tests/epilogue_case.gd"
## Round 14: the visible loop against a REAL model, through the local gateway
## (gateway/src/dev_server.mjs with EOR_AI_PROVIDER=nvidia; the key, model and
## prompt version live only in the gateway's environment). Chinese text is
## typed into the game's own text box as key events carrying the characters
## (automated input, NOT a human IME) -> gateway -> NVIDIA -> the reply shown ->
## ProposalValidator -> Ling walks, asks Qi in person, leaves a note -> save,
## reload, each step once. Plus one request that must not become a plan, and
## the offline / timeout path. Runs only with EOR_REAL_MODEL_E2E=1 (each run
## spends real upstream attempts from the gateway's shared budget file).
## Run WITHOUT --fixed-fps: HTTP timeouts are game-time timers and real model
## latency is 30-120 s of wall time. Screenshots go to EOR_SHOT_DIR if set.

const URL_DEAD := "http://127.0.0.1:9"
const URL_HOLD := "http://127.0.0.1:8799"  # accepts, never answers (tools/hold_server.py)
const PAST := ["已经问过", "已经去过", "问过祈了", "已经留了", "已经找过", "她说了", "她告诉我"]

var _url := "http://127.0.0.1:8787"


func _enabled() -> bool:
	if OS.get_environment("EOR_REAL_MODEL_E2E") != "1":
		skip("set EOR_REAL_MODEL_E2E=1 with the nvidia gateway running")
		return false
	if OS.get_environment("EOR_REAL_GATEWAY") != "":
		_url = OS.get_environment("EOR_REAL_GATEWAY")
	return true


func _shot(name: String) -> void:
	var dir := OS.get_environment("EOR_SHOT_DIR")
	if dir == "" or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(dir.path_join(name + ".png"))


func _key(code: Key, unicode: int = 0) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.unicode = unicode
	e.pressed = true
	Input.parse_input_event(e)
	await bot._frames(1)
	var u := InputEventKey.new()
	u.keycode = code
	u.physical_keycode = code
	u.pressed = false
	Input.parse_input_event(u)
	await bot._frames(1)


## Each character as a key event carrying it (no keycode for CJK): automated
## input into the real LineEdit, not an input method.
func _type_cjk(text: String) -> void:
	for i in text.length():
		await _key(KEY_NONE, text.unicode_at(i))


func _box() -> DialogueBox:
	return bot.world.dialogue


func _pick(idx: int) -> void:
	check(await _until(func() -> bool: return _box()._mode == "choice" and _box().awaiting_choice, 900), "a choice is listening")
	await bot._frames(2)
	for i in idx:
		await _key(KEY_DOWN)
	await _key(KEY_ENTER)


func _town(url: String) -> void:
	# A test that aborted leaves its world running; its dialogue box would take
	# the next test's keys (and send a real request). Tear it down first.
	if bot != null and is_instance_valid(bot):
		await _stop()
		await get_tree().process_frame
	SaveManager.delete_all()
	GameState.new_game()
	Settings.values["gateway_url"] = url
	Settings.values["ai_enabled"] = true
	AiClient._token = ""
	var ops: Array = [{"op": "set_flag", "key": "CLASS_2"}, {"op": "set_player", "key": "class_id", "value": "WARRIOR"},
		{"op": "set_flag", "key": "MEET_LING"}, {"op": "meet_npc", "npc": "NPC_LING"}, {"op": "meet_npc", "npc": "NPC_QI"},
		{"op": "set_flag", "key": "ARRIVAL_NOTICE_SEEN"}, {"op": "set_flag", "key": "C01_STALL_SEEN"},
		{"op": "set_flag", "key": "QUEST_INVESTIGATIONS_OPEN"}, {"op": "set_flag", "key": "S04_INVITED"}, {"op": "set_flag", "key": "S04_DECLINED"},
		{"op": "npc_location", "npc": "NPC_LING", "location": "TOWN_NOTICE_BOARD"}]
	check(GameState.commit("SETUP", ops, "story", false), "rule setup: early town, Ling at the notice board")
	GameState.data["player"]["area"] = "town"
	GameState.data["player"]["position"] = []
	GameState.data["player"]["spawn_tag"] = "x:1000"
	bot = PlaythroughBot.new()
	bot.auto_answer = false
	add_child(bot)
	await bot.start_world()
	await bot.wait_idle()


## E on Ling, free talk, type, Enter; waits (wall time) for the reply line.
## Returns {shown, tag, ms}.
func _say_to_ling(text: String, label: String) -> Dictionary:
	var ling: Npc = bot.world.area.npcs["NPC_LING"]
	check(await bot.walk_to(ling.position.x + 10.0), "beside Ling")
	check(bot.world.player.interact_target == ling.interactable, "Ling is the target")
	bot.world.player.input_override = null
	await bot._frames(2)
	await _key(KEY_E)
	await _pick(1)  # free talk
	check(await _until(func() -> bool: return _box()._mode == "input", 600), "the text box")
	await bot._frames(20)
	await _type_cjk(text)
	eq(_box()._input.text, text, "typed into the box")
	await _shot(label + "-typed")
	_box().current_line = ""
	var t0 := Time.get_ticks_msec()
	await _key(KEY_ENTER)
	var out := {"shown": "", "tag": "", "ms": 0}
	var deadline := t0 + 240000
	while Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
		if not _box().active:
			break
		if _box()._mode == "line" and _box()._text.text != "" and _box()._text.text != text:
			out = {"shown": _box()._text.text, "tag": _box()._tag.text, "ms": Time.get_ticks_msec() - t0}
			await _shot(label + "-reply")  # the frame the reply line is on screen
			break
	await bot._frames(10)
	for i in 40:  # read the reply, then one Esc leaves the free talk
		if not _box().active:
			break
		if _box()._mode == "input":
			await _key(KEY_ESCAPE)
		else:
			_box()._advance.emit()
		await bot._frames(10)
	check(await _until(func() -> bool: return not _box().active, 600), "the talk is over")
	return out


func _log(tag: String, d: Dictionary) -> void:
	print("  [real] ", tag, " ", JSON.stringify(d))


func _status() -> String:
	var p: Variant = GameState.npc("NPC_LING").get("action_plan")
	return String(p["status"]) if typeof(p) == TYPE_DICTIONARY else ""


func _restart_from(text: String) -> void:
	await _stop()
	GameState.new_game()
	Settings.values["gateway_url"] = _url
	Settings.values["ai_enabled"] = true
	check(SaveManager.import_text(text)["ok"], "load the save")
	bot = PlaythroughBot.new()
	bot.auto_answer = false
	add_child(bot)
	await bot.start_world()


func test_real_model_request_to_ling_walk_ask_note_save() -> void:
	if not _enabled():
		return
	await _town(_url)
	eq(await AiClient.check_status(), "online", "gateway reachable")
	eq(AiClient.provider, "nvidia", "the gateway runs the real provider")
	_log("status", {"provider": AiClient.provider, "timeout_sec": AiClient.timeout_sec})
	var ling: Npc = bot.world.area.npcs["NPC_LING"]
	var start_x := ling.position.x
	var rev0 := int(GameState.data["story_revision"])
	var r := await _say_to_ling("铃，麻烦你去图书馆找祈问问钟塔的旧记录，问完给我留张字条好吗？", "native-real")
	_log("reply", r)
	check(r["shown"] != "" and not String(r["shown"]).contains(tr("AI_UNAVAILABLE")), "a model reply is shown")
	check(String(r["tag"]) != tr("AI_TAG_MOCK"), "not labelled mock")
	for p in PAST:
		check(not String(r["shown"]).contains(p), "the reply does not claim it already happened (%s)" % p)
	var plan: Variant = GameState.npc("NPC_LING").get("action_plan")
	_log("plan", plan if typeof(plan) == TYPE_DICTIONARY else {"plan": null})
	_log("revision", {"before": rev0, "after": GameState.data["story_revision"]})
	check(typeof(plan) == TYPE_DICTIONARY, "the Validator accepted a plan from this reply")
	if typeof(plan) != TYPE_DICTIONARY:
		await _stop()
		return
	var actions: Array = []
	for st in plan["steps"]:
		actions.append(String(st["action_id"]) + ":" + String(st["target_id"]))
	_log("actions", {"template": plan["template_id"], "steps": actions})
	check(actions.size() >= 2 and String(actions[0]).begins_with("MOVE_TO_KNOWN_LOCATION:TOWN_LIBRARY"), "she goes to the library first")
	check(actions.any(func(a: String) -> bool: return a.begins_with("ASK_KNOWN_NPC:NPC_QI")), "she asks Qi")
	var plan_id := String(plan["event_id"])
	var ask_idx := -1
	for i in actions.size():
		if String(actions[i]).begins_with("ASK_KNOWN_NPC"):
			ask_idx = i
			break
	eq(GameState.npc("NPC_QI")["memory_event_ids"].has("%s:s%d:b" % [plan_id, ask_idx]), false, "Qi has not been asked yet when the reply is shown")
	check(await _until(func() -> bool: return ling.is_walking(), 300), "Ling walks")
	await bot._frames(120)
	await _shot("native-real-walking")
	check(ling.position.x > start_x + 60.0, "she has really moved (%.0f -> %.0f)" % [start_x, ling.position.x])
	var qi: Npc = bot.world.area.npcs["NPC_QI"]
	var ask_at := {}
	var on_commit := func(eid: String) -> void:
		if eid == "%s:s%d" % [plan_id, ask_idx]:
			ask_at["ling_x"] = ling.position.x
			ask_at["qi_x"] = qi.position.x
			ask_at["walking"] = ling.is_walking() or qi.is_walking()
	GameState.state_changed.connect(on_commit)
	check(await _until(func() -> bool: return _status() == "completed", 60 * 60), "the whole plan completed")
	GameState.state_changed.disconnect(on_commit)
	_log("ask_at", ask_at)
	eq(_loc("NPC_LING"), "TOWN_LIBRARY", "Ling is at the library")
	check(ask_at.has("ling_x") and not ask_at["walking"] and absf(ask_at["ling_x"] - ask_at["qi_x"]) <= NpcDirector.CONTACT_PX,
		"she asked Qi face to face: %s" % str(ask_at))
	var has_note := actions.any(func(a: String) -> bool: return a.begins_with("LEAVE_NOTE"))
	check(has_note, "the plan leaves a note")
	if has_note:
		eq(GameState.data["world"]["notes"].size(), 1, "one note")
		var note_name := "Note_" + String(GameState.data["world"]["notes"][0]["id"]).replace(":", "_")
		check(await _until(func() -> bool: return bot.world.area.has_node(note_name), 120), "the note is in the world")
		var note: Interactable = bot.world.area.get_node(note_name)
		check(await bot.walk_to(note.global_position.x), "Lian walks to the note")
		bot.world.player.input_override = null
		await bot._frames(2)
		check(bot.world.player.interact_target == note, "the note is the target")
		_box().current_line = ""
		var e := InputEventKey.new()
		e.keycode = KEY_E
		e.physical_keycode = KEY_E
		e.pressed = true
		Input.parse_input_event(e)
		var read := false
		for i in 120:
			await get_tree().physics_frame
			if _box().active and _box()._text.text.contains(tr(WorldRegistry.npc("NPC_LING")["name_key"])):
				read = true
				break
		var u := e.duplicate()
		u.pressed = false
		Input.parse_input_event(u)
		check(read, "reading Ling's note")
		_log("note_text", {"text": _box()._text.text})
		await _shot("native-real-note")
		bot.auto_answer = true
		await bot.wait_idle()
	for i in plan["steps"].size():
		eq(_ledger("%s:s%d" % [plan_id, i]), 1, "step %d committed once" % i)
	check(SaveManager.save_game("loop"), "saved")
	var done := SaveManager.export_text()
	await _restart_from(done)
	await bot._frames(120)
	eq(_loc("NPC_LING"), "TOWN_LIBRARY", "after reload: still at the library")
	eq(_status(), "completed", "after reload: the plan is finished")
	eq(GameState.data["world"]["notes"].size(), 1 if has_note else 0, "after reload: the note count is unchanged")
	for i in plan["steps"].size():
		eq(_ledger("%s:s%d" % [plan_id, i]), 1, "after reload: step %d still once" % i)
	await _stop()


## A request Ling cannot carry out (the mine is not one of her places): the
## reply may decline, and no plan may reach the game.
func test_real_model_impossible_request_changes_nothing() -> void:
	if not _enabled():
		return
	await _town(_url)
	eq(await AiClient.check_status(), "online", "gateway reachable")
	var before := GameState.npc("NPC_LING").duplicate(true)
	var r := await _say_to_ling("铃，你现在就去矿坑最深处，把阿澈带回来。", "native-refuse")
	_log("reply", r)
	check(r["shown"] != "", "a reply is shown")
	eq(GameState.npc("NPC_LING").get("action_plan"), null, "no plan reached the game")
	eq(_loc("NPC_LING"), "TOWN_NOTICE_BOARD", "she stays")
	eq(GameState.npc("NPC_LING")["trust_hidden"], before["trust_hidden"], "no trust change")
	_log("memories", {"before": before["memory_event_ids"], "after": GameState.npc("NPC_LING")["memory_event_ids"]})
	await _stop()


## Network loss (gateway unreachable) and a timeout (a server that accepts and
## never answers): the player is told within the short status/session limit,
## nothing changes, the main path continues. No upstream attempt is spent here.
func test_real_model_offline_and_timeout_block_nothing() -> void:
	if not _enabled():
		return
	await _town(_url)
	eq(await AiClient.check_status(), "online", "the real gateway was online first")
	Settings.values["gateway_url"] = URL_DEAD  # the network goes away
	var before := GameState.npc("NPC_LING").duplicate(true)
	var r := await _say_to_ling("铃，你能去图书馆问问祈吗？", "native-offline")
	_log("offline", r)
	check(String(r["shown"]).contains(tr("AI_UNAVAILABLE")) or String(r["shown"]).contains(tr("AI_DISABLED")), "the player is told the AI is unavailable")
	eq(GameState.npc("NPC_LING").get("action_plan"), null, "no plan")
	eq(GameState.npc("NPC_LING")["trust_hidden"], before["trust_hidden"], "no trust change")
	check(int(r["ms"]) <= int(AiClient.TIMEOUT_SEC * 1000) + 5000, "told within the short status/session limit, not the model wait (%d ms)" % int(r["ms"]))
	Settings.values["gateway_url"] = URL_HOLD  # a server that accepts and never answers
	var t := await _say_to_ling("铃，你能去图书馆问问祈吗？", "native-timeout")
	_log("timeout", t)
	check(String(t["shown"]).contains(tr("AI_UNAVAILABLE")) or String(t["shown"]).contains(tr("AI_DISABLED")), "after the timeout the player is told")
	check(int(t["ms"]) <= int(AiClient.TIMEOUT_SEC * 1000) + 5000, "the timeout is the short one (%d ms)" % int(t["ms"]))
	eq(GameState.npc("NPC_LING").get("action_plan"), null, "no plan after the timeout")
	eq(_loc("NPC_LING"), "TOWN_NOTICE_BOARD", "she stays")
	bot.auto_answer = true
	check(await bot.use_id("to_archive"), "the archive is still open to Lian")
	check(await bot.wait_area("archive"), "mainline continues")
	await _stop()
