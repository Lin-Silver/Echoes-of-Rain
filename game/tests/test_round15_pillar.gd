extends "res://tests/epilogue_case.gd"
## Round 15: a usable travel pillar takes the first E even when Ling stands
## beside it (as an ordinary NPC in the solo path, or as the companion). The
## R14 Edge record: Lian at x=192.4, the target on the press frame was Ling,
## the press went to her. Control: x=220.4 (Chrome), where the pillar won.
## A pillar that cannot take Lian anywhere (sealed, or nowhere registered)
## stays an ordinary target: the nearest wins. Walking away from the pillar,
## Ling can still be talked to. Real key events; the HUD prompt is checked on
## the same frame as the target. Rule setup (labelled): post-Boss town.

const PILLAR_TILE := 6


func _setup(unlocked: bool, others: bool) -> void:
	SaveManager.delete_all()
	GameState.new_game()
	Settings.values["gateway_url"] = "http://127.0.0.1:9"
	Settings.values["ai_enabled"] = false
	var ops: Array = [{"op": "set_flag", "key": "CLASS_2"}, {"op": "set_player", "key": "class_id", "value": "WARRIOR"},
		{"op": "set_flag", "key": "MEET_LING"}, {"op": "meet_npc", "npc": "NPC_LING"}, {"op": "set_flag", "key": "ARRIVAL_NOTICE_SEEN"},
		{"op": "set_flag", "key": "C01_STALL_SEEN"}, {"op": "set_flag", "key": "QUEST_INVESTIGATIONS_OPEN"},
		{"op": "set_flag", "key": "S04_INVITED"}, {"op": "set_flag", "key": "S04_DECLINED"},
		{"op": "npc_location", "npc": "NPC_LING", "location": "TOWN_GATE"}]
	if unlocked:
		ops.append({"op": "boss_victory"})
	check(GameState.commit("SETUP", ops, "story", false), "rule setup: town, Ling at the town gate")
	GameState.commit("T:FT_TOWN_GATE", [{"op": "activate_node", "id": "FT_TOWN_GATE", "kind": "travel"}], "story", false)
	if others:
		GameState.commit("T:FT_FOREST_ENTRANCE", [{"op": "activate_node", "id": "FT_FOREST_ENTRANCE", "kind": "travel"}], "story", false)
	GameState.data["player"]["area"] = "town"
	GameState.data["player"]["position"] = []
	GameState.data["player"]["spawn_tag"] = "x:400"
	bot = PlaythroughBot.new()
	bot.auto_answer = false
	add_child(bot)
	await bot.start_world()
	await bot.wait_idle()


## Same rule as World.travel_usable, computed here from the state so this
## test also runs (and fails) against the code before the fix.
func _usable() -> bool:
	if not bool(GameState.data["world"]["fast_travel_unlocked"]):
		return false
	return GameState.data["world"]["activated_fast_travel"].any(func(id: String) -> bool: return id != "FT_TOWN_GATE")


func _pillar() -> Interactable:
	return bot.world.area.interactables["travel_node"]


func _ling() -> Npc:
	return bot.world.area.npcs["NPC_LING"]


func _key(code: Key) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = true
	Input.parse_input_event(e)
	await bot._frames(1)
	var u := e.duplicate()
	u.pressed = false
	Input.parse_input_event(u)
	await bot._frames(1)


## Stands Lian at x (walking there with real movement), returns the target
## and the HUD prompt read on the same frame.
func _stand(x: float) -> Dictionary:
	check(await bot.walk_to(x, 2.0), "Lian stands at x=%.1f" % x)
	bot.world.player.input_override = null
	await bot._frames(3)
	var t: Node = bot.world.player.interact_target
	return {"target": t, "hud": bot.world.hud._prompt.text, "want_hud": (t as Interactable).prompt_text() if t is Interactable else ""}


## One E press; what opened: "travel", "ling" or "".
func _press_e() -> String:
	var box: DialogueBox = bot.world.dialogue
	box.current_line = ""
	await _key(KEY_E)
	for i in 60:
		await get_tree().physics_frame
		if box._mode == "choice":
			break
	var got := ""
	if box._mode == "choice":
		got = "travel" if box.current_line == "TRAVEL-X-ASK" else "ling"
	# Close whatever opened without choosing anything that changes the game.
	for i in 30:
		if not box.active:
			break
		if box._mode == "choice":
			box._choices.get_child(box._choices.get_child_count() - 1).emit_signal("pressed")  # last = stay / leave
		elif box._mode == "line":
			box._advance.emit()
		await bot._frames(4)
	await bot._frames(10)
	return got


func _place_ling(x: float) -> void:
	var l := _ling()
	l.position = Vector2(x, bot.world.area.ground_y_at(x))
	bot.world.player.refresh_interactions()


func test_usable_pillar_wins_over_ordinary_ling_at_both_recorded_positions() -> void:
	await _setup(true, true)
	var px := _pillar().global_position.x
	print("  [pillar] pillar x=", px, " ling x=", _ling().position.x)
	check(_usable(), "the gate pillar is usable (travel open, the forest node registered)")
	_place_ling(px - 14.0)  # Ling right beside the pillar, nearer to x=192.4 than the pillar
	for x in [192.4, 220.4]:
		var s := await _stand(x)
		print("  [pillar] x=", x, " target=", s["target"].get_parent().name if s["target"] else "none", "/", s["target"].name if s["target"] else "")
		check(s["target"] == _pillar(), "x=%.1f: the pillar is the target" % x)
		eq(s["hud"], s["want_hud"], "x=%.1f: the HUD prompt is the target's, on the same frame" % x)
		eq(await _press_e(), "travel", "x=%.1f: the first E opens the travel menu" % x)
	await _stop()


func test_both_approach_directions_and_walking_away_to_talk() -> void:
	await _setup(true, true)
	var px := _pillar().global_position.x
	_place_ling(px + 16.0)
	# From the right (coming from town) and from the left (the gate side).
	check(await bot.walk_to(px + 160.0, 4.0), "east of the pillar")
	var s := await _stand(px + 10.0)
	check(s["target"] == _pillar(), "approached from the east: the pillar")
	eq(await _press_e(), "travel", "from the east: the first E opens travel")
	check(await bot.walk_to(px - 120.0, 4.0), "west of the pillar")
	s = await _stand(px - 8.0)
	check(s["target"] == _pillar(), "approached from the west: the pillar")
	eq(await _press_e(), "travel", "from the west: the first E opens travel")
	# Out of the pillar's reach but beside Ling: she is the target and talks.
	_place_ling(px + 120.0)
	s = await _stand(px + 110.0)
	check(s["target"] == _ling().interactable, "away from the pillar, Ling is the target")
	eq(s["hud"], s["want_hud"], "the HUD names Ling on the same frame")
	eq(await _press_e(), "ling", "E talks to Ling there")
	await _stop()


func test_companion_ling_still_yields_to_the_pillar() -> void:
	await _setup(true, true)
	var px := _pillar().global_position.x
	var l := _ling()
	l.interactable.target_priority = Interactable.PRIORITY_COMPANION  # as World._become_companion sets it
	_place_ling(px - 10.0)
	var s := await _stand(px + 6.0)
	check(s["target"] == _pillar(), "companion beside the pillar: the pillar")
	eq(await _press_e(), "travel", "the first E opens travel")
	await _stop()


func test_unusable_pillar_stays_an_ordinary_target() -> void:
	# Sealed (before the Boss): the nearest wins, as before.
	await _setup(false, true)
	var px := _pillar().global_position.x
	check(not _usable(), "sealed: not usable")
	_place_ling(px - 14.0)
	var s := await _stand(px - 12.0)
	check(s["target"] == _ling().interactable, "sealed pillar, Ling nearer: Ling")
	s = await _stand(px + 4.0)
	check(s["target"] == _pillar(), "sealed pillar nearer: the pillar (it still registers the node)")
	await _stop()
	# Travel open but nowhere else registered: ordinary as well.
	await _setup(true, false)
	px = _pillar().global_position.x
	check(not _usable(), "no other registered node: not usable")
	_place_ling(px - 14.0)
	s = await _stand(px - 12.0)
	check(s["target"] == _ling().interactable, "nowhere to go, Ling nearer: Ling")
	await _stop()
