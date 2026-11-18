extends "res://tests/epilogue_case.gd"
## Shared helpers for the Round 12 skill tests: real key events, the real
## skill-desk menu, and the town training dummy.


func _key(code: Key, hold_frames: int = 1) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = true
	Input.parse_input_event(e)
	await bot._frames(hold_frames)
	var u := InputEventKey.new()
	u.keycode = code
	u.physical_keycode = code
	u.pressed = false
	Input.parse_input_event(u)
	await bot._frames(2)


func _menu() -> GameMenus:
	return bot.world._menu if is_instance_valid(bot.world._menu) else null


func _menu_buttons() -> Array:
	var m := _menu()
	if m == null:
		return []
	return m._box.get_children().filter(func(c: Node) -> bool: return c is Button and not c.is_queued_for_deletion())


func _menu_press(text: String) -> bool:
	for b in _menu_buttons():
		if b.text == text and not b.disabled:
			b.pressed.emit()
			await bot._frames(3)
			return true
	return false


func _learn_all() -> Array:
	var learned: Array = []
	for i in 12:
		var hit := false
		for b in _menu_buttons():
			for sid in SkillRules.data()["skills"].keys():
				if b.text == tr("SKILL_LEARN") % tr(sid) and not b.disabled:
					b.pressed.emit()
					await bot._frames(3)
					learned.append(sid)
					hit = true
					break
			if hit:
				break
		if not hit:
			break
	return learned


func _put(i: int, sid: String) -> bool:
	return await _menu_press(tr("SKILL_SLOT") % [i + 1, "…"]) and await _menu_press(tr("SKILL_SET") % [tr(sid), i + 1])


func _close_menu() -> void:
	if _menu() != null:
		_menu().close()
	await bot._frames(3)


func _dummy() -> Enemy:
	for e in bot.world.area.enemies:
		if is_instance_valid(e) and e.enemy_id == "TRAINING_DUMMY":
			return e
	return null


## Lian stands just west of the dummy, facing it (attacks and skills reach).
func _face_dummy(gap: float = 40.0) -> Enemy:
	var d := _dummy()
	for attempt in 3:  # the dummy can be knocked aside; re-aim from where it is
		await bot.walk_to(d.position.x - gap - 30.0, 6.0)
		var dir := signf(d.position.x - bot.player().position.x)
		bot.player().input_override = {"dir": dir if dir != 0.0 else 1.0}
		await bot._frames(2)
		bot.player().input_override = null
		await bot._frames(10)
		var dx := d.position.x - bot.player().position.x
		if signf(dx) == float(bot.player().facing) and absf(dx) <= gap + 40.0:
			break
	return d


func _p() -> Dictionary:
	return GameState.data["player"]


func _has_rec(rec: String) -> bool:
	return int(_p()["inventory"].get(rec, 0)) > 0


func _load_fixture(path: String) -> void:
	SaveManager.delete_all()
	GameState.new_game()
	Settings.values["gateway_url"] = "http://127.0.0.1:9"
	Settings.values["ai_enabled"] = false
	var f := FileAccess.open(path, FileAccess.READ)
	check(f != null, "fixture " + path)
	check(SaveManager.import_text(f.get_as_text())["ok"], "import " + path)
	bot = PlaythroughBot.new()
	bot.shot_cb = func(n: String) -> void: _seen.append(n)
	add_child(bot)
	await bot.start_world()
	await bot.wait_idle()
