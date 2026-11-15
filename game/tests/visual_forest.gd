extends Node
## Windowed capture of the C05 -> forest -> E_F -> town loop (Mage, zh_CN
## for the forest half to show Chinese rendering). Never touches the real
## save slot: saves are deleted at the end.
##   godot --path game res://tests/visual_forest.tscn -- --out=<dir>

var out_dir := ""
var bot: PlaythroughBot


func _ready() -> void:
	SaveManager.use_sandbox()  # never touch the player's slot or settings
	Settings.use_sandbox()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(out_dir)
	get_tree().create_timer(400.0).timeout.connect(func() -> void: get_tree().quit(2))
	await get_tree().process_frame
	await _run()
	SaveManager.delete_all()
	get_tree().quit(0)


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out_dir.path_join(name + ".png"))
	print("SHOT ", name)


## Shoots while a dialogue is showing the given line id.
func _shot_on_line(line_id: String, name: String) -> void:
	for i in 2000:
		await get_tree().physics_frame
		var box: DialogueBox = bot.world.dialogue
		if box.active and box._text.text == tr(line_id):
			box._typing_tween.kill()
			box._text.visible_ratio = 1.0
			await _shot(name)
			return
		if box.active and box._mode == "line" and i % 4 == 0:
			box._advance.emit()


func _run() -> void:
	SaveManager.delete_all()
	Settings.values["locale"] = "en"
	Loc.apply_locale("en")
	Settings.values["gateway_url"] = "http://127.0.0.1:9"
	GameState.new_game()
	bot = PlaythroughBot.new()
	add_child(bot)
	await bot.start_world()
	await bot.walk_to(bot.tile_x(15))
	await bot.wait_idle()
	await bot.use_id("notice_board")
	await bot.use_npc("NPC_LING", [0])
	await bot._frames(600)
	await bot.use_id("library_door")
	await bot.use_id("supply_crate", [1, 0])
	# C05 at the exit: capture the bell line instead of auto-advancing it.
	var exit_it: Interactable = bot.world.area.interactables["to_forest"]
	await bot.walk_to(exit_it.global_position.x, 8.0)
	exit_it.interact(bot.player())
	var box: DialogueBox = bot.world.dialogue
	for i in 30:
		await get_tree().physics_frame
	box._typing_tween.kill()
	box._text.visible_ratio = 1.0
	await _shot("01_c05_bell_en")
	await bot.wait_area("forest")
	Loc.apply_locale("zh_CN")
	Settings.values["locale"] = "zh_CN"
	bot.world.hud.refresh()
	await bot._frames(30)
	await _shot("02_forest_entrance_zh")
	# F00 with Li: capture her first line.
	bot.player().input_override = {"dir": 1.0}
	await _shot_on_line("F00-03", "03_f00_li_zh")
	bot.choices = [0]
	await bot.wait_idle()
	# First wolf: let it telegraph, capture, then fight.
	# Approach without auto-fighting so the wolf's warning can be captured.
	bot.player().input_override = {"dir": 1.0}
	for i in 400:
		await get_tree().physics_frame
		if bot.player().position.x > bot.tile_x(17):
			bot.player().input_override = {"dir": 0.0}
		var w := bot._nearest_enemy(300.0)
		if w and w.state == "telegraph":
			await _shot("04_wolf_telegraph_zh")
			break
	await bot.fight()
	await bot.walk_to(bot.tile_x(30.5))
	await bot.take_high_route()
	await _shot("05_after_high_route_zh")
	await bot.walk_to(bot.tile_x(66))
	await bot.wait_idle()
	for i in 90:
		await bot._frames(1)
	await _shot("06_f02_echo_glade_zh")
	await bot.walk_to(bot.tile_x(80))
	await bot.use_id("chest_collector")
	await bot._frames(10)
	await _shot("07_chest_rewards_zh")
	await bot.use_id("contact_1")
	await bot.use_id("contact_2", [], true)
	await bot.use_id("contact_3")
	var panel: Interactable = bot.world.area.interactables["collector_panel"]
	await bot.walk_to(panel.global_position.x, 8.0)
	panel.interact(bot.player())
	await _shot_on_line("F03-04", "08_f03_carving_zh")
	await bot.wait_idle()
	bot.world.hud.toggle_journal()
	await bot._frames(5)
	await _shot("09_journal_evidence_zh")
	bot.world.hud.toggle_journal()
	bot.world.open_menu("inventory")
	await bot._frames(5)
	await _shot("10_inventory_zh")
	bot.world._menu.close()
	bot.choices = [0]
	await bot.walk_to(bot.tile_x(98))
	await bot.wait_idle()
	await bot.use_id("to_town")
	await bot.wait_area("town")
	Loc.apply_locale("en")
	Settings.values["locale"] = "en"
	await bot.walk_to(bot.tile_x(52))
	await bot.use(bot.world.area.interactables["skill_desk"])
	await bot._frames(5)
	await _shot("11_skill_desk_en")
	var menu: GameMenus = bot.world._menu
	menu._learn("REC_M_A05", "M_A05")
	menu._set_slot(2, "M_A05")
	await bot._frames(5)
	await _shot("12_skill_slotted_en")
	menu.close()
	await bot._frames(10)
	await _shot("13_back_in_town_en")
