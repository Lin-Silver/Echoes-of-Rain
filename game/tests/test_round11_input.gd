extends "res://tests/epilogue_case.gd"
## Round 11 input regressions with real key events (Input.parse_input_event):
##   R11-04 one Esc in the focused S04 text box returns to the four choices
##   R11-03 doors/pillars/devices win over a companion standing beside Lian
## No direct _free_text.emit / interact() calls stand in for the keys here;
## the bot only advances plain dialogue lines (auto_answer = false).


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
		var code: Key = KEY_NONE
		var lower := c.to_lower()
		if lower >= "a" and lower <= "z":
			code = (KEY_A + (lower.unicode_at(0) - "a".unicode_at(0))) as Key
		elif c == " ":
			code = KEY_SPACE
		await _key(code, c.unicode_at(0))


func _box() -> DialogueBox:
	return bot.world.dialogue


func _wait_mode(mode: String, frames: int = 600) -> bool:
	return await _until(func() -> bool: return _box()._mode == mode and (mode != "choice" or _box().awaiting_choice), frames)


## Picks choice `idx` with the keyboard (focus starts on the first button).
func _pick(idx: int) -> void:
	check(await _wait_mode("choice"), "a choice is listening")
	await bot._frames(2)
	for i in idx:
		await _key(KEY_DOWN)
	await _key(KEY_ENTER)


## --- R11-04 -------------------------------------------------------------------

func _town_s04() -> void:
	SaveManager.delete_all()
	GameState.new_game()
	Settings.values["gateway_url"] = "http://127.0.0.1:9"
	Settings.values["ai_enabled"] = false
	var ops: Array = [{"op": "set_flag", "key": "CLASS_2"}, {"op": "set_player", "key": "class_id", "value": "WARRIOR"},
		{"op": "set_flag", "key": "MEET_LING"}, {"op": "meet_npc", "npc": "NPC_LING"}, {"op": "set_flag", "key": "ARRIVAL_NOTICE_SEEN"},
		{"op": "set_flag", "key": "C01_STALL_SEEN"}, {"op": "set_flag", "key": "QUEST_INVESTIGATIONS_OPEN"},
		{"op": "npc_location", "npc": "NPC_LING", "location": "TOWN_LIBRARY"}, {"op": "set_flag", "key": "PROMISED_LING_HELP"},
		{"op": "set_flag", "key": "S04_INVITED"}]
	check(GameState.commit("SETUP", ops, "story", false), "rule setup: in town, invited to the library")
	GameState.commit("TEST:E_F", [{"op": "add_evidence", "id": "E_F", "source": "test setup"}], "story", false)
	GameState.data["player"]["area"] = "town"
	GameState.data["player"]["position"] = []
	GameState.data["player"]["spawn_tag"] = "x:1700"
	bot = PlaythroughBot.new()
	bot.auto_answer = false
	add_child(bot)
	await bot.start_world()
	await bot.wait_idle()


## Ling at the library -> E -> "stay" -> "in my own words" -> the text box.
func _open_text_box(label: String) -> void:
	await _town_s04()
	var ling: Npc = bot.world.area.npcs["NPC_LING"]
	check(await bot.walk_to(ling.position.x), label + ": beside Ling")
	bot.world.player.input_override = null
	await bot._frames(2)
	await _key(KEY_E)
	await _pick(0)  # stay
	await _pick(4)  # in my own words
	check(await _wait_mode("input"), label + ": the text box is open")
	await bot._frames(60)  # focus settled, past every acceptance guard
	check(_box()._input.has_focus(), label + ": the box has keyboard focus")


func _no_answer_yet(label: String) -> void:
	for k in ["S04_RESPONSE_A", "S04_RESPONSE_B", "S04_RESPONSE_C", "S04_RESPONSE_D", "LING_LIBRARY_NIGHT", "S04_OWN_WORDS"]:
		check(not GameState.has_flag(k), label + ": nothing committed (" + k + ")")


func test_r11_04_one_escape_on_empty_box_returns_to_the_choices() -> void:
	await _open_text_box("empty")
	var t0 := int(GameState.npc("NPC_LING")["trust_hidden"])
	await _key(KEY_ESCAPE)
	await bot._frames(2)
	eq(_box()._mode, "choice", "one Esc: back to the choices")
	check(not _box().awaiting_text, "no longer waiting for text")
	eq(_box()._choices.get_child_count(), 4, "the four fixed answers")
	check(not get_tree().paused, "the pause menu did not open")
	check(get_viewport().gui_get_focus_owner() is Button, "keyboard focus is on a choice")
	_no_answer_yet("empty")
	eq(int(GameState.npc("NPC_LING")["trust_hidden"]), t0, "no trust change")
	await _pick(1)  # stay with her
	check(await _until(func() -> bool: return GameState.has_flag("LING_LIBRARY_NIGHT"), 1200), "the night happens")
	check(GameState.has_flag("S04_RESPONSE_B") and not GameState.has_flag("S04_OWN_WORDS"), "the chosen answer, not 'own words'")
	eq(int(GameState.npc("NPC_LING")["trust_hidden"]), t0 + 3, "the authored +3 once")
	await _stop()


func test_r11_04_escape_discards_typed_text() -> void:
	await _open_text_box("typed")
	await _type("I will stay")
	eq(_box()._input.text, "I will stay", "the keys reached the box")
	await _key(KEY_ESCAPE)
	await bot._frames(2)
	eq(_box()._mode, "choice", "one Esc with text: back to the choices")
	_no_answer_yet("typed")
	await _pick(3)  # distant
	check(await _until(func() -> bool: return GameState.has_flag("S04_RESPONSE_D"), 1200), "the chosen answer")
	check(not GameState.has_flag("S04_RESPONSE_B"), "the discarded text was not matched")
	for m in GameState.npc("NPC_LING")["memories"]:
		check(not String(m["summary"]).contains("I will stay"), "typed text never becomes Ling's memory")
	await _stop()


func test_r11_04_enter_match_confirmed() -> void:
	await _open_text_box("confirm")
	await _type("Yes I am afraid too")
	await _key(KEY_ENTER)
	await _pick(0)  # yes, that is what I meant
	check(await _until(func() -> bool: return GameState.has_flag("LING_LIBRARY_NIGHT"), 1200), "the night happens")
	check(GameState.has_flag("S04_RESPONSE_A") and GameState.has_flag("S04_OWN_WORDS"), "local match A, confirmed")
	await _stop()


func test_r11_04_enter_match_rejected_then_choice() -> void:
	await _open_text_box("reject")
	await _type("I will stay with you")
	await _key(KEY_ENTER)
	await _pick(1)  # no
	await _pick(2)  # practical
	check(await _until(func() -> bool: return GameState.has_flag("S04_RESPONSE_C"), 1200), "the player's own choice")
	check(not GameState.has_flag("S04_OWN_WORDS") and not GameState.has_flag("S04_RESPONSE_B"), "the rejected match is not used")
	await _stop()


func test_r11_04_enter_no_match_and_empty_enter() -> void:
	await _open_text_box("nomatch")
	await _type("purple elephants")
	await _key(KEY_ENTER)
	await _pick(0)  # honest
	check(await _until(func() -> bool: return GameState.has_flag("S04_RESPONSE_A"), 1200), "no match -> the four choices")
	check(not GameState.has_flag("S04_OWN_WORDS"), "not recorded as own words")
	await _stop()
	await _open_text_box("empty-enter")
	await _key(KEY_ENTER)
	await _pick(1)
	check(await _until(func() -> bool: return GameState.has_flag("S04_RESPONSE_B"), 1200), "empty Enter -> the four choices")
	await _stop()


## --- R11-03 -------------------------------------------------------------------

## After C31 (companion joined), in town; real route state is not needed for
## the interaction rule, so the companion state is rule setup (labelled).
func _with_companion(x: float) -> void:
	await _resolved("STABILIZE", "TOWN_GATE", 55, ["PENDANT_8", "CHE_ARRIVED_TOWN", "EV_CHE_REUNION", "CHE_TAKES_WATCH",
		"LING_RECORDS_HANDED", "C30_DONE", "PROMISE_9", "PROMISE_PATH_P", "COMPANION_JOINED", "FREE_EXPLORE_10"])
	await _go("town", "x:%d" % int(x))
	bot.auto_answer = false
	bot.world.player.input_override = null
	check(bot.world.area.npcs.has("NPC_LING"), "the companion is here")


func _first_line_after_e() -> String:
	_box().current_line = ""
	await _key(KEY_E)
	var first := ""
	for i in 120:
		await get_tree().physics_frame
		if _box().current_line != "":
			first = _box().current_line
			break
		if _box()._mode == "choice":
			first = "<choice>"
			break
	return first


func _place(px: float, lx: float) -> void:
	var p: Player = bot.world.player
	p.position = Vector2(px, bot.world.area.ground_y_at(px))
	p.facing = -1
	var l: Npc = bot.world.area.npcs["NPC_LING"]
	l._target_x = NAN
	l.position = Vector2(lx, bot.world.area.ground_y_at(lx))
	await get_tree().physics_frame
	await get_tree().physics_frame
	p.refresh_interactions()


func _close_dialogue() -> void:
	# R20: her companion talk ends in a choice (free talk / leave): take
	# "leave" there; anything else (travel) still gets 99 = "stay".
	var box: DialogueBox = bot.world.dialogue
	for i in 600:
		if not box.active:
			break
		if box._mode == "choice" and box.awaiting_choice:
			var labels: Array = box._choices.get_children().map(func(b: Button) -> String: return b.text)
			var leave := labels.find(tr("DIALOGUE_LEAVE"))
			box._choice_made.emit(leave if leave >= 0 else 99)
		elif box._mode == "line":
			box._advance.emit()
		await get_tree().physics_frame
	bot.auto_answer = true
	bot.choices = [99]  # travel: "stay"
	await bot.wait_idle()
	bot.auto_answer = false


## The QA's measured positions (Chrome and Edge), first press.
func test_r11_03_pillar_wins_at_the_qa_positions() -> void:
	await _with_companion(600.0)
	var pillar: Interactable = bot.world.area.interactables["travel_node"]
	for pos in [[223.94, 235.83, "chrome"], [227.44, 227.67, "edge"]]:
		await _place(pos[0], pos[1])
		eq(bot.world.player.interact_target, pillar, String(pos[2]) + ": the pillar is the target")
		eq(bot.world.hud._prompt.text, pillar.prompt_text(), String(pos[2]) + ": the HUD names the pillar")
		eq(await _first_line_after_e(), "TRAVEL-X-ASK", String(pos[2]) + ": first E opens travel, not Ling")
		await _close_dialogue()
	check(not GameState.has_flag("END_HEARD_NPC_LING"), "Ling's reaction was not played by the pillar")
	await _stop()


## Walking there with the real A key; Ling follows on her own; first E.
func test_r11_03_natural_approach_first_press() -> void:
	await _with_companion(700.0)
	var e := InputEventKey.new()
	e.keycode = KEY_A
	e.physical_keycode = KEY_A
	e.pressed = true
	Input.parse_input_event(e)
	check(await _until(func() -> bool: return bot.world.player.position.x <= 226.0, 1200), "walked to the pillar")
	var u := e.duplicate()
	u.pressed = false
	Input.parse_input_event(u)
	await bot._frames(30)
	var ling: Npc = bot.world.area.npcs["NPC_LING"]
	print("  [r11-03] player x=%.2f ling x=%.2f" % [bot.world.player.position.x, ling.position.x])
	eq(await _first_line_after_e(), "TRAVEL-X-ASK", "first E opens travel")
	await _close_dialogue()
	await _stop()


## Other devices with her beside Lian: the library door and the skill desk.
func test_r11_03_doors_and_devices_win() -> void:
	await _with_companion(1300.0)
	var door: Interactable = bot.world.area.interactables["library_door"]
	await _place(door.global_position.x + 6.0, door.global_position.x + 1.0)
	eq(bot.world.player.interact_target, door, "the library door, though Ling is nearer")
	var desk: Interactable = bot.world.area.interactables["skill_desk"]
	await _place(desk.global_position.x + 6.0, desk.global_position.x + 1.0)
	eq(bot.world.player.interact_target, desk, "the skill desk, though Ling is nearer")
	eq(bot.world.hud._prompt.text, desk.prompt_text(), "the HUD names the desk")
	await _stop()


## Away from devices, E talks to her (the clear way to talk to Ling).
func test_r11_03_talking_to_her_alone_still_works() -> void:
	await _with_companion(1150.0)
	await _place(1150.0, 1170.0)
	var ling: Npc = bot.world.area.npcs["NPC_LING"]
	eq(bot.world.player.interact_target, ling.interactable, "Ling is the target with nothing else in reach")
	eq(bot.world.hud._prompt.text, ling.interactable.prompt_text(), "the HUD names Ling")
	var first := await _first_line_after_e()
	check(first.begins_with("E-X-REPORT") or first.begins_with("E0") or first == "C31-X-COMPANION-TALK", "E talks to her: " + first)
	await _close_dialogue()
	await _stop()


## Walking with real keys and stopping wherever: she settles up to ~140 px
## from Lian (her follow band); one E still talks to her (no devices near).
func test_r11_03_companion_reachable_after_natural_walks() -> void:
	await _with_companion(1350.0)
	for leg in [[KEY_A, 1120.0], [KEY_D, 1300.0], [KEY_A, 1180.0]]:
		var e := InputEventKey.new()
		e.keycode = leg[0]
		e.physical_keycode = leg[0]
		e.pressed = true
		Input.parse_input_event(e)
		var goal: float = leg[1]
		var left: bool = leg[0] == KEY_A
		check(await _until(func() -> bool: return bot.world.player.position.x <= goal if left else bot.world.player.position.x >= goal, 900), "walked")
		var u := e.duplicate()
		u.pressed = false
		Input.parse_input_event(u)
		await bot._frames(60)
		var ling: Npc = bot.world.area.npcs["NPC_LING"]
		var dx := absf(ling.position.x - bot.world.player.position.x)
		print("  [r11-03 talk] player x=%.1f ling x=%.1f dx=%.1f" % [bot.world.player.position.x, ling.position.x, dx])
		eq(bot.world.player.interact_target, ling.interactable, "Ling is the target (dx %.0f)" % dx)
		var first := await _first_line_after_e()
		check(first.begins_with("E-X-REPORT") or first.begins_with("E0") or first == "C31-X-COMPANION-TALK", "one E talks to her: " + first)
		await _close_dialogue()
	await _stop()
