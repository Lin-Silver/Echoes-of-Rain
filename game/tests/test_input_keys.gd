extends TestCase
## Real key events through Input.parse_input_event -> InputMap -> Player,
## i.e. the same path as a physical keyboard (not input_override).

func _key(code: Key, pressed: bool) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = code
	ev.keycode = code
	ev.pressed = pressed
	Input.parse_input_event(ev)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func test_keyboard_drives_the_real_world() -> void:
	SaveManager.delete_all()
	GameState.new_game()
	GameState.commit("SETUP", [{"op": "set_player", "key": "class_id", "value": "WARRIOR"},
		{"op": "learn_skill", "skill": "W_A01"}, {"op": "init_loadout", "actives": ["W_A01"]},
		{"op": "set_flag", "key": "ARRIVAL_NOTICE_SEEN"}, {"op": "set_flag", "key": "C01_STALL_SEEN"}], "story", false)
	GameState.data["player"]["position"] = [27 * 32 + 16, 447]
	await get_tree().process_frame
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	get_tree().root.add_child(world)
	await _frames(5)
	var p: Player = world.player
	var x0 := p.position.x
	_key(KEY_D, true)
	await _frames(30)
	_key(KEY_D, false)
	check(p.position.x > x0 + 60.0, "D moves right (%.0f -> %.0f)" % [x0, p.position.x])
	_key(KEY_A, true)
	await _frames(10)
	_key(KEY_A, false)
	eq(p.facing, -1, "A turns left")
	await _frames(20)
	var y0 := p.position.y
	_key(KEY_SPACE, true)
	var min_y := y0
	for i in 20:
		await _frames(1)
		min_y = minf(min_y, p.position.y)
	_key(KEY_SPACE, false)
	check(min_y < y0 - 60.0, "Space jumps")
	await _frames(40)
	_key(KEY_SHIFT, true)
	await _frames(4)  # parsed events are flushed on the next frame
	_key(KEY_SHIFT, false)
	check(p.invulnerable, "Shift dodges with i-frames")
	await _frames(40)
	_key(KEY_1, true)
	await _frames(2)
	_key(KEY_1, false)
	check(float(p.combat.cooldowns.get("W_A01", 0.0)) > 0.0, "1 triggers the slot-1 skill")
	_key(KEY_J, true)  # pressed while the dash skill is still playing
	await _frames(4)
	_key(KEY_J, false)
	await _frames(12)
	check(p.combat._phase != "" or p.combat._combo_index >= 0, "J during a skill is queued and then attacks")
	await _frames(30)
	_key(KEY_L, true)
	await _frames(2)
	_key(KEY_L, false)
	check(world.hud.journal_open(), "L opens the journal")
	_key(KEY_L, true)
	await _frames(2)
	_key(KEY_L, false)
	_key(KEY_TAB, true)
	await _frames(3)
	_key(KEY_TAB, false)
	check(is_instance_valid(world._menu), "Tab opens inventory")
	_key(KEY_ESCAPE, true)
	await _frames(3)
	_key(KEY_ESCAPE, false)
	await _frames(3)
	check(not is_instance_valid(world._menu), "Esc closes the menu")
	# E on the notice board (standing on it) opens the dialogue.
	p.position = Vector2(27 * 32 + 16, 447)
	await _frames(10)
	_key(KEY_E, true)
	await _frames(2)
	_key(KEY_E, false)
	await _frames(5)
	check(world.dialogue.active, "E interacts (notice board line)")
	var t_end := Time.get_ticks_msec() + 250  # past the 180 ms (wall-clock) anti-skip window
	while Time.get_ticks_msec() < t_end:
		await _frames(1)
	_key(KEY_ENTER, true)
	await _frames(2)
	_key(KEY_ENTER, false)
	await _frames(3)
	_key(KEY_ENTER, true)
	await _frames(2)
	_key(KEY_ENTER, false)
	await _frames(5)
	check(not world.dialogue.active, "Enter advances/closes dialogue")
	world.queue_free()
	await get_tree().process_frame
	SaveManager.delete_all()
