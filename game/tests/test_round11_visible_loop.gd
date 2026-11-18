extends "res://tests/epilogue_case.gd"
## Visible closed loop over real HTTP against the local MOCK gateway
## (gateway/src/dev_server.mjs, provider "mock" - deterministic, not a model):
## typed free text (real keys) -> gateway -> ProposalValidator -> a bounded
## multi-step plan -> Ling's body really walks ~900 px -> she asks Qi in person
## -> tells her (reported claim) -> leaves a note Lian can read -> save, reload.
## A save in the middle of her walk restarts the step from where she set out.
## Rule setup: an early town state (labelled commit). Runs only with
## EOR_GATEWAY_E2E=1; otherwise SKIP. A real model is NOT tested here.

const URL_OK := "http://127.0.0.1:8787"
const URL_DEAD := "http://127.0.0.1:9"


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
	await bot._frames(1)
	var u := InputEventKey.new()
	u.keycode = code
	u.physical_keycode = code
	u.pressed = false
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


func _box() -> DialogueBox:
	return bot.world.dialogue


func _pick(idx: int) -> void:
	check(await _until(func() -> bool: return _box()._mode == "choice" and _box().awaiting_choice, 900), "a choice is listening")
	await bot._frames(2)
	for i in idx:
		await _key(KEY_DOWN)
	await _key(KEY_ENTER)


func _town(url: String) -> void:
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


## Talk to Ling with E, choose free talk, type, Enter; returns the shown speech.
func _say_to_ling(text: String) -> String:
	var ling: Npc = bot.world.area.npcs["NPC_LING"]
	check(await bot.walk_to(ling.position.x + 10.0), "beside Ling")
	check(bot.world.player.interact_target == ling.interactable, "Ling is the target")
	bot.world.player.input_override = null
	await bot._frames(2)
	await _key(KEY_E)
	await _pick(1)  # free talk
	check(await _until(func() -> bool: return _box()._mode == "input", 600), "the text box")
	await bot._frames(20)
	await _type(text)
	eq(_box()._input.text, text, "typed into the box")
	var lines: Array = []
	_box().current_line = ""
	await _key(KEY_ENTER)
	# The reply line (tagged), then the box again; one Esc leaves the talk.
	var got := ""
	for i in 1200:
		await get_tree().physics_frame
		if not _box().active:
			break
		if _box()._mode == "line" and _box()._text.text != "" and got == "":
			got = _box()._text.text + " [" + _box()._tag.text + "]"
			_box()._advance.emit()
		elif _box()._mode == "input" and got != "":
			break
		elif _box()._mode == "line" and got != "":
			_box()._advance.emit()
	await bot._frames(10)
	if _box().active and _box()._mode == "input":
		await _key(KEY_ESCAPE)  # one Esc leaves the free talk
	check(await _until(func() -> bool: return not _box().active, 600), "the talk is over")
	check(not get_tree().paused, "Esc did not open the pause menu")
	return got


func _log(tag: String, d: Dictionary) -> void:
	print("  [loop] ", tag, " ", JSON.stringify(d))


func _snap() -> Dictionary:
	var out := {"t": bot.frames, "plan": GameState.npc("NPC_LING").get("action_plan")}
	for id in ["NPC_LING", "NPC_QI"]:
		var b: Npc = bot.world.area.npcs.get(id)
		out[id] = {"loc": GameState.npc(id)["location_id"], "x": snappedf(b.position.x, 0.01) if b != null else null,
			"walking": b.is_walking() if b != null else null}
	return out


func _status() -> String:
	var p: Variant = GameState.npc("NPC_LING").get("action_plan")
	return String(p["status"]) if typeof(p) == TYPE_DICTIONARY else ""


func test_visible_free_text_to_npc_action_and_save() -> void:
	if not _enabled():
		return
	await _town(URL_OK)
	eq(await AiClient.check_status(), "online", "mock gateway reachable")
	eq(AiClient.provider, "mock", "labelled mock (not a model)")
	var ling: Npc = bot.world.area.npcs["NPC_LING"]
	var start_x := ling.position.x
	var speech := await _say_to_ling("Could you check the library record with Qi")
	_log("speech", {"shown": speech})
	check(speech.contains(tr("AI_TAG_MOCK")), "the reply is labelled mock")
	var plan: Dictionary = GameState.npc("NPC_LING")["action_plan"]
	_log("plan", plan)
	eq(String(plan["template_id"]), "EV_LING_NOTE", "a validated plan from the allowed template")
	var actions: Array = []
	for st in plan["steps"]:
		actions.append(String(st["action_id"]))
	check(actions.size() >= 3 and actions[0] == "MOVE_TO_KNOWN_LOCATION" and actions.has("ASK_KNOWN_NPC") and actions.has("LEAVE_NOTE"),
		"move, ask, (share,) note: %s" % str(actions))
	var plan_id := String(plan["event_id"])
	# She sets out: real walking, visible.
	check(await _until(func() -> bool: return ling.is_walking(), 300), "Ling walks")
	await bot._frames(120)
	_log("walking", _snap())
	check(ling.position.x > start_x + 60.0, "she has really moved (%.0f -> %.0f)" % [start_x, ling.position.x])
	eq(_loc("NPC_LING"), "TOWN_NOTICE_BOARD", "recorded at her origin until she arrives")
	# Save in the middle of the walk, then load it: the step restarts from the origin.
	var mid := SaveManager.export_text()
	await _stop()
	GameState.new_game()
	Settings.values["gateway_url"] = URL_OK
	Settings.values["ai_enabled"] = true
	check(SaveManager.import_text(mid)["ok"], "load the mid-walk save")
	bot = PlaythroughBot.new()
	bot.auto_answer = false
	add_child(bot)
	await bot.start_world()
	ling = bot.world.area.npcs["NPC_LING"]
	await bot._frames(10)
	_log("reloaded", _snap())
	check(ling.is_walking() and ling._target_location == "TOWN_LIBRARY" and absf(ling.position.x - start_x) < 30.0,
		"after loading she sets out again from the notice board (x=%.1f, origin %.1f)" % [ling.position.x, start_x])
	# Arrival, the ask in person, the report, the note.
	var qi: Npc = bot.world.area.npcs["NPC_QI"]
	var ask_at := {}
	var on_commit := func(eid: String) -> void:
		if eid == plan_id + ":s1":
			ask_at["ling_x"] = ling.position.x
			ask_at["qi_x"] = qi.position.x
			ask_at["walking"] = ling.is_walking() or qi.is_walking()
	GameState.state_changed.connect(on_commit)
	check(await _until(func() -> bool: return _status() == "completed", 60 * 40), "the whole plan completed")
	GameState.state_changed.disconnect(on_commit)
	_log("completed", _snap())
	_log("ask_at", ask_at)
	eq(_loc("NPC_LING"), "TOWN_LIBRARY", "Ling is at the library")
	check(absf(ling.position.x - bot.world.area.location_x("NPC_LING", "TOWN_LIBRARY")) <= 2.0, "her body stands there")
	check(ask_at.has("ling_x") and not ask_at["walking"] and absf(ask_at["ling_x"] - ask_at["qi_x"]) <= NpcDirector.CONTACT_PX,
		"she asked Qi face to face: %s" % str(ask_at))
	check(GameState.npc("NPC_QI")["memory_event_ids"].has(plan_id + ":s1:b"), "Qi remembers Ling came to talk")
	if actions.has("SHARE_CLAIM"):
		var rc: Array = GameState.npc("NPC_QI")["received_claims"]
		check(rc.size() == 1 and rc[0]["claim_type"] == "reported_claim" and rc[0]["sender"] == "NPC_LING", "Qi got Ling's report, not a fact")
	eq(GameState.data["world"]["notes"].size(), 1, "one note")
	var note_name := "Note_" + String(GameState.data["world"]["notes"][0]["id"]).replace(":", "_")
	check(await _until(func() -> bool: return bot.world.area.has_node(note_name), 120), "the note is in the world")
	var note: Interactable = bot.world.area.get_node(note_name)
	check(await bot.walk_to(note.global_position.x), "Lian walks to the note")
	bot.world.player.input_override = null
	await bot._frames(2)
	var target_is_note: bool = bot.world.player.interact_target == note
	check(target_is_note, "the note is the target")
	_box().current_line = ""
	var e := InputEventKey.new()
	e.keycode = KEY_E
	e.physical_keycode = KEY_E
	e.pressed = true
	Input.parse_input_event(e)
	var read := false
	for i in 120:  # no autopilot here: the note stays on screen while checked
		await get_tree().physics_frame
		if _box().active and _box()._text.text.contains(tr(WorldRegistry.npc("NPC_LING")["name_key"])):
			read = true
			break
	var u := e.duplicate()
	u.pressed = false
	Input.parse_input_event(u)
	check(read, "reading Ling's note")
	_log("note_text", {"text": _box()._text.text})
	bot.auto_answer = true
	await bot.wait_idle()
	for i in plan["steps"].size():
		eq(_ledger("%s:s%d" % [plan_id, i]), 1, "step %d committed once" % i)
	# Save and reload: the outcome stays, nothing runs again.
	check(SaveManager.save_game("loop"), "saved")
	var done := SaveManager.export_text()
	await _stop()
	GameState.new_game()
	Settings.values["gateway_url"] = URL_OK
	Settings.values["ai_enabled"] = true
	check(SaveManager.import_text(done)["ok"], "reload")
	bot = PlaythroughBot.new()
	add_child(bot)
	await bot.start_world()
	await bot._frames(120)
	eq(_loc("NPC_LING"), "TOWN_LIBRARY", "still at the library")
	check(bot.world.area.has_node(note_name), "the note is still there")
	eq(_status(), "completed", "the plan is finished")
	for i in plan["steps"].size():
		eq(_ledger("%s:s%d" % [plan_id, i]), 1, "after reload: step %d still once" % i)
	Settings.values["gateway_url"] = URL_DEAD
	await _stop()


## Offline: the same words change nothing, Ling answers with a fixed line,
## and the mainline is not held up (the investigation exits still work).
func test_visible_loop_offline_is_explained_and_blocks_nothing() -> void:
	if not _enabled():
		return
	await _town(URL_DEAD)
	var before := GameState.npc("NPC_LING").duplicate(true)
	var speech := await _say_to_ling("Could you check the library record with Qi")
	_log("offline", {"shown": speech})
	check(speech.contains(tr("AI_UNAVAILABLE")) or speech.contains(tr("AI_DISABLED")), "the player is told the AI is unavailable")
	check(GameState.npc("NPC_LING").get("action_plan") == null, "no plan")
	eq(GameState.npc("NPC_LING")["trust_hidden"], before["trust_hidden"], "no trust change")
	eq(_loc("NPC_LING"), "TOWN_NOTICE_BOARD", "she stays")
	bot.auto_answer = true
	check(await bot.use_id("to_archive"), "the archive is still open to Lian")
	check(await bot.wait_area("archive"), "mainline continues")
	await _stop()
