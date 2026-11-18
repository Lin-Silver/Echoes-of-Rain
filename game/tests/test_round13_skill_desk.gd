extends "res://tests/epilogue_case.gd"
## Round 13, skill desk empty slot (independent QA build/independent-r12-review/probe.log):
## loadout [M_A01, M_A03], slot 3, then the offered "Put Flame Bolt in slot 3"
## gave [M_A03, M_A01] (key 1 and key 2 silently swapped). Every change here
## goes through the real menu buttons; hotkeys are real key events.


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


func _texts(m: GameMenus) -> Array:
	return _buttons(m).map(func(b: Button) -> String: return b.text)


func _enabled(m: GameMenus, text: String) -> bool:
	for b in _buttons(m):
		if b.text == text:
			return not b.disabled
	return false


func _press(m: GameMenus, text: String) -> bool:
	for b in _buttons(m):
		if b.text == text and not b.disabled:
			b.pressed.emit()
			await get_tree().process_frame
			await get_tree().process_frame
			return true
	return false


func _slot(i: int) -> String:
	return tr("SKILL_SLOT") % [i + 1, "…"]


func _put_label(sid: String, i: int) -> String:
	return tr("SKILL_SET") % [tr(sid), i + 1]


func _lo() -> Array:
	return GameState.data["player"]["loadout"].duplicate()


## The QA input exactly: an equipped skill is not offered for the empty slot,
## and nothing moves.
func test_empty_slot_offers_only_unequipped_skills() -> void:
	await _mage(["M_A01", "M_A03", "M_A05"], ["M_A01", "M_A03"])
	var m := await _open()
	check(await _press(m, _slot(2)), "menu: slot 3")
	var offered := _texts(m)
	check(not offered.has(_put_label("M_A01", 2)), "M_A01 (equipped in slot 1) is not offered for the empty slot: %s" % str(offered))
	check(not offered.has(_put_label("M_A03", 2)), "M_A03 (equipped in slot 2) is not offered either")
	check(offered.has(_put_label("M_A05", 2)), "the unequipped M_A05 is offered")
	eq(_lo(), ["M_A01", "M_A03"], "nothing changed by opening the slot")
	m._set_slot(2, "M_A01")  # even a stray call cannot move another key
	eq(_lo(), ["M_A01", "M_A03"], "a forced equipped pick for the empty slot changes nothing")
	m.close()


## Start of the game: two learned, both equipped -> slot 3 has nothing to take.
func test_start_two_learned_slot_three_closed() -> void:
	await _mage(["M_A01", "M_A03"], ["M_A01", "M_A03"])
	var m := await _open()
	check(not _enabled(m, _slot(2)), "slot 3 is closed: no learned active is left to put there")
	check(_enabled(m, _slot(0)) and _enabled(m, _slot(1)), "slots 1 and 2 still open (swap)")
	check(await _press(m, _slot(0)) and await _press(m, _put_label("M_A03", 0)), "menu: slot 1 -> M_A03")
	eq(_lo(), ["M_A03", "M_A01"], "two filled slots swap")
	m.close()


## After learning a third active: (a) into the empty slot 3; (b) replacing slot 1.
func test_third_skill_into_empty_slot_or_replacing_one() -> void:
	await _mage(["M_A01", "M_A03", "M_A05"], ["M_A01", "M_A03"])
	var m := await _open()
	check(_enabled(m, _slot(2)), "slot 3 opens once an unequipped active exists")
	check(await _press(m, _slot(2)) and await _press(m, _put_label("M_A05", 2)), "menu: slot 3 -> M_A05")
	eq(_lo(), ["M_A01", "M_A03", "M_A05"], "(a) only slot 3 filled")
	m.close()
	await _mage(["M_A01", "M_A03", "M_A05"], ["M_A01", "M_A03"])
	m = await _open()
	check(await _press(m, _slot(0)), "menu: slot 1")
	var offered := _texts(m)
	check(offered.has(_put_label("M_A05", 0)) and offered.has(_put_label("M_A03", 0)) and offered.has(_put_label("M_A01", 0)), "a filled slot offers every learned active: %s" % str(offered))
	check(await _press(m, _put_label("M_A05", 0)), "menu: slot 1 -> M_A05")
	eq(_lo(), ["M_A05", "M_A03"], "(b) slot 1 replaced, slot 2 untouched")
	check(await _press(m, _slot(0)) and await _press(m, _put_label("M_A05", 0)), "menu: slot 1 -> M_A05 again")
	eq(_lo(), ["M_A05", "M_A03"], "the same skill in the same slot: unchanged")
	m.close()


## Saved, reloaded, then keys 1-3 cast exactly the slots shown.
func test_save_reload_and_keys() -> void:
	await _mage(["M_A01", "M_A03", "M_A05"], ["M_A01", "M_A03"])
	var m := await _open()
	check(await _press(m, _slot(2)) and await _press(m, _put_label("M_A05", 2)), "menu: slot 3 -> M_A05")
	m.close()
	var want := ["M_A01", "M_A03", "M_A05"]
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
		await bot._frames(70)
	eq(used, want, "keys 1, 2, 3 cast slots 1, 2, 3")
	await _stop()
