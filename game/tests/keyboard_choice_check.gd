extends Node
## Keyboard-only check of two consecutive dialogue choices (found while testing
## C27 by keyboard: the second choice had no focused button). Run at REAL
## speed by tools/check_keyboard_choices.py; Enter key events only.
func _key(down: bool) -> void:
	var ev := InputEventKey.new()
	ev.keycode = KEY_ENTER
	ev.physical_keycode = KEY_ENTER
	ev.pressed = down
	Input.parse_input_event(ev)

func _ready() -> void:
	SaveManager.use_sandbox()
	Settings.use_sandbox()
	await get_tree().process_frame
	GameState.new_game()
	GameState.commit("S", [{"op": "set_flag", "key": "CLASS_2"}, {"op": "set_player", "key": "class_id", "value": "MAGE"}, {"op": "boss_victory"}, {"op": "set_flag", "key": "TOWER_MAINTENANCE_LOG"}, {"op": "set_flag", "key": "C27_SEEN"}], "story", false)
	for e in ["E_F", "E_S"]:
		GameState.commit("T" + e, [{"op": "add_evidence", "id": e, "source": "t"}], "story", false)
	GameState.data["player"]["area"] = "tower_core"
	GameState.data["player"]["spawn_tag"] = "from_bay"
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	get_tree().root.add_child(world)
	for i in 10: await get_tree().process_frame
	world._h_core_console({})
	for step in 14:
		for i in 20: await get_tree().process_frame
		_key(true)
		await get_tree().process_frame
		_key(false)
		if world.current_plan() != "":
			break
	print("KEYBOARD CHOICES RESULT plan=", world.current_plan())
	SaveManager.delete_all()
	TestSandbox.cleanup()
	Audio.stop_all()  # stopped playbacks are freed on later frames, before the quit
	for i in 10:
		await get_tree().process_frame
	get_tree().quit()
