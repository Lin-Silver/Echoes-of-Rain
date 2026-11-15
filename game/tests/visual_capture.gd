extends Node
## Windowed (non-headless) visual smoke run. Drives the real title screen and
## world with scripted input and saves screenshots for inspection.
##   godot --path game res://tests/visual_capture.tscn -- --out=<dir>
## Never writes the player's save slot.

var out_dir := ""


func _ready() -> void:
	SaveManager.use_sandbox()  # never touch the player's slot or settings
	Settings.use_sandbox()
	SaveManager.autosave_enabled = false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(out_dir)
	get_tree().create_timer(90.0).timeout.connect(func() -> void: get_tree().quit(2))
	await _run()
	get_tree().quit(0)


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(out_dir.path_join(name + ".png"))
	print("SHOT ", name, " ", img.get_size())


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _run() -> void:
	Settings.values["locale"] = "en"
	Loc.apply_locale("en")
	Settings.values["gateway_url"] = "http://127.0.0.1:8787"
	var menu: Node = load("res://scenes/main/boot.tscn").instantiate()
	get_tree().root.add_child.call_deferred(menu)
	await _wait(0.8)
	await _shot("01_title_en")
	menu.queue_free()

	GameState.new_game()
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	get_tree().root.add_child(world)
	await _wait(1.5)
	await _shot("02_town_start")
	var player: Player = world.player
	# Walk right into the market stall trigger (C01).
	player.input_override = {"dir": 1.0}
	await _wait(1.6)
	player.input_override = {"dir": 0.0}
	await _wait(1.2)
	await _shot("03_c01_dialogue_en")
	var box: DialogueBox = world.dialogue
	# Finish C01 lines, switch to Chinese mid-scene for the choice menu.
	for i in 3:
		box._advance.emit()
		await _wait(0.3)
	Loc.apply_locale("zh_CN")
	Settings.values["locale"] = "zh_CN"
	await _wait(0.5)
	await _shot("04_c01_choice_zh")
	box._choice_made.emit(1)
	await _wait(0.6)
	while box.active:
		box._advance.emit()
		await _wait(0.2)
	# Jump onto the square planks and run toward Ling.
	player.position = Vector2(40 * 32, 440)
	player.input_override = {"dir": 1.0, "jump": true, "jump_held": true}
	await _wait(0.35)
	await _shot("05_jump_zh")
	player.input_override = {"dir": 0.0}
	player.position = Vector2(26 * 32, 440)
	await _wait(0.8)
	await _shot("06_near_ling_prompt")
	world._meet_ling()
	await _wait(1.0)
	while box.active and box._mode == "line":
		box._advance.emit()
		await _wait(0.25)
	await _shot("07_c02_choice_zh")
	box._choice_made.emit(0)
	while box.active:
		await _wait(0.2)
		box._advance.emit()
	await _wait(3.0)
	await _shot("08_ling_walks_to_library")
	world.hud.toggle_journal()
	await _wait(0.3)
	await _shot("09_journal_zh")
	world.hud.toggle_journal()
	Loc.apply_locale("en")
	world._set_paused(true)
	await _wait(0.3)
	await _shot("10_pause_en")
	world._set_paused(false)
	# C04 class choice (sword, confirm), tutorial, then strike the dummy.
	player.position = Vector2(43 * 32, 440)
	await _wait(0.4)
	world._choose_class()
	await _wait(0.8)
	var picks := [0, 0]
	while box.active or world._busy:
		await _wait(0.15)
		if box._mode == "line":
			box._advance.emit()
		elif box._mode == "choice":
			if box.get_child_count() > 0 and picks.size() == 1:
				await _shot("11_c04_confirm_en")
			box._choice_made.emit(picks.pop_front() if not picks.is_empty() else 0)
	await _wait(0.5)
	player.position = Vector2(59 * 32 - 20, 440)
	player.facing = 1
	await _wait(0.4)
	for i in 3:
		player.combat.input_override = {"attack": true}
		await _wait(0.3)
	await _wait(0.05)
	await _shot("12_warrior_combo_dummy")
