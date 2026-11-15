extends Node
## Windowed capture of the Old Mine loop (Warrior, Yan's tools, lift route).
## English in town, zh_CN in the mine. Saves are deleted at the end.
##   godot --path game res://tests/visual_mine.tscn -- --out=<dir>

var out_dir := ""
var bot: PlaythroughBot


func _ready() -> void:
	SaveManager.use_sandbox()  # never touch the player's slot or settings
	Settings.use_sandbox()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(out_dir)
	get_tree().create_timer(500.0).timeout.connect(func() -> void: get_tree().quit(2))
	await get_tree().process_frame
	await _run()
	SaveManager.delete_all()
	get_tree().quit(0)


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out_dir.path_join(name + ".png"))
	print("SHOT ", name)


## Interacts and photographs the first dialogue line that appears.
func _use_and_shot(id: String, name: String, climb: bool = false) -> void:
	var it: Interactable = bot.world.area.interactables[id]
	await bot.walk_to(it.global_position.x, 8.0)
	if climb:
		await bot.jump_up()
	for i in 30:
		if bot.player().interact_target == it:
			break
		await get_tree().physics_frame
	it.interact(bot.player())
	for i in 40:
		await get_tree().physics_frame
	var box: DialogueBox = bot.world.dialogue
	if box._typing_tween:
		box._typing_tween.kill()
	box._text.visible_ratio = 1.0
	await _shot(name)
	await bot.wait_idle()


func _locale(l: String) -> void:
	Loc.apply_locale(l)
	Settings.values["locale"] = l
	if bot != null and is_instance_valid(bot.world):
		bot.world.hud.refresh()


func _run() -> void:
	SaveManager.delete_all()
	Settings.values["gateway_url"] = "http://127.0.0.1:9"
	_locale("en")
	GameState.new_game()
	bot = PlaythroughBot.new()
	add_child(bot)
	await bot.start_world()
	await bot.walk_to(bot.tile_x(15))
	await bot.wait_idle()
	await bot.use_id("notice_board")
	await bot.use_npc("NPC_LING", [0])
	await bot._frames(720)
	await bot.use_id("library_door")
	await bot.use_id("supply_crate", [0, 0])
	await bot.walk_to(bot.tile_x(69))
	await bot.use_id("smithy_door")
	await bot._frames(5)
	await _shot("01_smith_insufficient_en")
	bot.world._menu._upgrade(GameState.data["player"]["items"][0])
	await bot._frames(3)
	await _shot("02_smith_refused_en")
	bot.world._menu.close()
	await bot.use_id("to_mine")
	await bot.wait_area("mine")
	_locale("zh_CN")
	await bot._frames(30)
	await _shot("03_mine_camp_zh")
	await bot.use_id("ore_1")
	await _use_and_shot("lift_control_top", "04_lift_stuck_needs_parts_zh")
	await bot.use_id("machine_gear")
	await bot.use_id("ore_2")
	await bot.walk_to(bot.tile_x(33.5), 6.0)
	await bot._frames(40)
	await _shot("05_on_stuck_lift_fuse_zh")
	await bot.use_id("fuse_plate")
	await bot.walk_to(bot.tile_x(31.5), 4.0)
	await bot.jump_up()
	await bot.jump_up()
	await bot.jump_up(-1.0, 40)
	await bot.use_id("lift_control_top", [0])
	await bot._frames(120)
	await _shot("06_lift_repaired_zh")
	await bot.ride_lift()
	await _use_and_shot("che_note", "07_m02_che_note_zh", true)
	await bot.use_id("guard_console")
	await _use_and_shot("prism_view", "08_m03_refused_before_steps_zh")
	await _use_and_shot("old_params", "09_m03_old_params_zh")
	await _use_and_shot("inspection_switch", "10_m03_disconnect_zh")
	var prism: Interactable = bot.world.area.interactables["prism_view"]
	await bot.walk_to(prism.global_position.x, 8.0)
	prism.interact(bot.player())
	var box: DialogueBox = bot.world.dialogue
	for i in 600:
		await get_tree().physics_frame
		if box.active and box._text.text == tr("M03-01"):
			box._typing_tween.kill()
			box._text.visible_ratio = 1.0
			await _shot("11_m03_reverse_flow_zh")
			break
		if box.active and box._mode == "line" and i % 4 == 0:
			box._advance.emit()
	await bot.wait_idle()
	bot.world.hud.toggle_journal()
	await bot._frames(5)
	await _shot("12_journal_E_M_verified_zh")
	bot.world.hud.toggle_journal()
	_locale("en")
	bot.world.hud.toggle_journal()
	await bot._frames(5)
	await _shot("13_journal_E_M_verified_en")
	bot.world.hud.toggle_journal()
