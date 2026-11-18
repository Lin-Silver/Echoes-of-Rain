extends "res://tests/epilogue_case.gd"
## Round 12, skill desk (independent QA build/independent-r11-review/probe.log):
## Mage [M_A01, M_A03, M_A05], re-picking M_A01 for slot 1 left [M_A01, M_A05].
## Every change here goes through the real menu buttons (GameMenus), and the
## hotkeys are real key events in the real World.


func _mage(learned: Array, loadout: Array) -> void:
	SaveManager.delete_all()
	GameState.new_game()
	var ops: Array = [{"op": "set_player", "key": "class_id", "value": "MAGE"}, {"op": "set_flag", "key": "CLASS_2"}]
	for s in learned:
		ops.append({"op": "learn_skill", "skill": s})
	ops.append({"op": "set_loadout", "actives": loadout, "location": "TOWN_LIBRARY"})
	check(GameState.commit("SETUP", ops, "story", false), "rule setup: learned %s, loadout %s" % [str(learned), str(loadout)])


func _open() -> GameMenus:
	var m := GameMenus.new()
	add_child(m)
	m.open("skills", "TOWN_LIBRARY")
	await get_tree().process_frame
	await get_tree().process_frame
	return m


func _buttons(m: GameMenus) -> Array:
	return m._box.get_children().filter(func(c: Node) -> bool: return c is Button and not c.is_queued_for_deletion())


func _press(m: GameMenus, text: String) -> bool:
	for b in _buttons(m):
		if b.text == text:
			if b.disabled:
				return false
			b.pressed.emit()
			await get_tree().process_frame
			await get_tree().process_frame
			return true
	return false


func _slot_button(i: int) -> String:
	return tr("SKILL_SLOT") % [i + 1, "…"]


func _set_button(sid: String, i: int) -> String:
	return tr("SKILL_SET") % [tr(sid), i + 1]


## Slot i, then "put sid in slot i", both as menu buttons.
func _put(m: GameMenus, i: int, sid: String) -> bool:
	return await _press(m, _slot_button(i)) and await _press(m, _set_button(sid, i))


func _lo() -> Array:
	return GameState.data["player"]["loadout"].duplicate()


func test_reselecting_the_same_skill_keeps_the_loadout() -> void:
	await _mage(["M_A01", "M_A03", "M_A05"], ["M_A01", "M_A03", "M_A05"])
	var m := await _open()
	check(await _put(m, 0, "M_A01"), "menu: slot 1 -> M_A01")
	eq(_lo(), ["M_A01", "M_A03", "M_A05"], "same skill in the same slot: unchanged (QA case)")
	check(await _put(m, 2, "M_A05"), "menu: slot 3 -> M_A05")
	eq(_lo(), ["M_A01", "M_A03", "M_A05"], "unchanged again")
	m.close()


func test_moving_an_equipped_skill_swaps() -> void:
	await _mage(["M_A01", "M_A03", "M_A05"], ["M_A01", "M_A03", "M_A05"])
	var m := await _open()
	check(await _put(m, 0, "M_A05"), "menu: slot 1 -> M_A05 (equipped in slot 3)")
	eq(_lo(), ["M_A05", "M_A03", "M_A01"], "swapped with slot 3")
	check(await _put(m, 1, "M_A01"), "menu: slot 2 -> M_A01 (in slot 3)")
	eq(_lo(), ["M_A05", "M_A01", "M_A03"], "swapped with slot 2")
	m.close()


func test_a_new_skill_replaces_only_the_chosen_slot() -> void:
	await _mage(["M_A01", "M_A03", "M_A05", "M_A02"], ["M_A01", "M_A03", "M_A05"])
	var m := await _open()
	check(await _put(m, 1, "M_A02"), "menu: slot 2 -> M_A02 (not equipped)")
	eq(_lo(), ["M_A01", "M_A02", "M_A05"], "only slot 2 changed; M_A03 is unequipped")
	m.close()


## Start of the game: two actives in two slots, slot 3 empty.
func test_partial_loadout() -> void:
	await _mage(["M_A01", "M_A03", "M_A05"], ["M_A01", "M_A03"])
	var m := await _open()
	var texts: Array = _buttons(m).map(func(b: Button) -> String: return b.text)
	check(texts.has(_slot_button(2)), "slot 3 can be filled")
	check(await _put(m, 2, "M_A05"), "menu: slot 3 -> M_A05")
	eq(_lo(), ["M_A01", "M_A03", "M_A05"], "filled the empty slot")
	m.close()
	await _mage(["M_A01", "M_A03"], ["M_A01"])
	m = await _open()
	var disabled := false
	for b in _buttons(m):
		if b.text == _slot_button(2):
			disabled = b.disabled
	check(disabled, "with one equipped, slot 3 waits for slot 2 (no gaps)")
	check(await _put(m, 1, "M_A03"), "menu: slot 2 -> M_A03")
	eq(_lo(), ["M_A01", "M_A03"], "slot 2 filled")
	check(await _put(m, 0, "M_A03"), "menu: slot 1 -> M_A03 (in slot 2)")
	eq(_lo(), ["M_A03", "M_A01"], "swapped")
	m.close()


## Saved, reloaded, and the three keys cast the skills in the shown order.
func test_save_reload_and_hotkeys_follow_the_slots() -> void:
	await _mage(["M_A01", "M_A03", "M_A05"], ["M_A01", "M_A03", "M_A05"])
	var m := await _open()
	check(await _put(m, 0, "M_A05"), "menu: slot 1 -> M_A05")
	m.close()
	var want := ["M_A05", "M_A03", "M_A01"]
	eq(_lo(), want, "swapped")
	GameState.data["player"]["area"] = "town"
	GameState.data["player"]["position"] = []
	GameState.data["player"]["spawn_tag"] = "x:1300"
	var save := SaveManager.export_text()
	GameState.new_game()
	check(SaveManager.import_text(save)["ok"], "reload")
	eq(_lo(), want, "the order survives save and load")
	bot = PlaythroughBot.new()
	add_child(bot)
	await bot.start_world()
	await bot.wait_idle()
	var used: Array = []
	bot.world.player.combat.skill_used.connect(func(id: String) -> void: used.append(id))
	for code in [KEY_1, KEY_2, KEY_3]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = true
		Input.parse_input_event(e)
		await bot._frames(2)
		var u := e.duplicate()
		u.pressed = false
		Input.parse_input_event(u)
		await bot._frames(70)  # past the cast and any charge window
	eq(used, want, "keys 1, 2, 3 cast slot 1, 2, 3")
	await _stop()
