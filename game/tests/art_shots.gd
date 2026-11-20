extends Node
## In-game screenshots of the formal art (windowed; not part of the test run):
##   sh tools/godot_isolated.sh --path game res://tests/art_shots.tscn -- "--out=<dir>"
## Starts the real World in a few areas, stages a moment (an attack, a
## warning, a cast, the Warden, a portrait) and saves the screen as it is.

var out_dir := ""
var bot: PlaythroughBot


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(out_dir)
	TestSandbox.force()
	Settings.use_sandbox()
	SaveManager.use_sandbox()
	bot = PlaythroughBot.new()
	add_child(bot)
	await _town()
	await _forest()
	await _mine_mage()
	await _core()
	await _extras()
	print("ART_SHOTS done")
	get_tree().quit(0)


func _start(area_id: String, x: float, cls: String) -> void:
	GameState.new_game()
	var start: Array = SkillRules.data()["starting"][cls]
	var ops: Array = [{"op": "set_flag", "key": "CLASS_2"}, {"op": "set_player", "key": "class_id", "value": cls},
		{"op": "set_flag", "key": "ARRIVAL_NOTICE_SEEN"}, {"op": "set_flag", "key": "C01_STALL_SEEN"},
		{"op": "set_flag", "key": "MEET_LING"}, {"op": "meet_npc", "npc": "NPC_LING"}]
	for s in start:
		ops.append({"op": "learn_skill", "skill": s})
	ops.append({"op": "init_loadout", "actives": start})
	GameState.commit("SHOT_SETUP", ops, "story", false)
	GameState.data["player"]["area"] = area_id
	GameState.data["player"]["position"] = []
	GameState.data["player"]["spawn_tag"] = "x:%d" % int(x)
	bot.auto_answer = true
	await bot.start_world()
	await bot._frames(30)
	var p: Player = bot.world.player
	p.input_override = {}
	p.combat.input_override = {}
	await bot.wait_idle()


func _enemy(kind: String, dx: float) -> Enemy:
	var p: Player = bot.world.player
	var e := EnemyTypes.create(kind)
	var x := p.position.x + dx
	e.position = Vector2(x, bot.world.area.ground_y_at(x))
	bot.world.area.add_child(e)
	e.target = p
	e.aggro_range = 0.0
	return e


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out_dir.path_join(name + ".png"))
	print("SHOT ", name)


func _town() -> void:
	await _start("town", 900, "WARRIOR")
	await bot._frames(20)
	await _shot("01_town_warrior_idle")
	var box: DialogueBox = bot.world.dialogue
	box._open()
	box._show_text(DialogueBox.speaker_name("NPC_LING"), Loc.line_text("C01-04") if Loc.has_line("C01-04") else "...", "", "", "NPC_LING")
	await bot._frames(40)
	await _shot("02_town_dialogue_portrait")
	box._advance.emit()
	box._close()
	await bot._frames(5)


func _forest() -> void:
	await _start("forest", 600, "WARRIOR")
	var wolf := _enemy("RAIN_WOLF", 150)
	var root := _enemy("FOREST_ROOTBINDER", 330)
	await bot._frames(5)
	wolf._set_state("telegraph")
	wolf.telegraph_time = 99.0
	root.mode = "sweep"
	root._set_state("telegraph")
	root.telegraph_time = 99.0
	var c: PlayerCombat = bot.world.player.combat
	c.input_override = {"attack": true}
	await bot._frames(4)
	await _shot("03_forest_swing_wolf_warning_rootbinder")
	await bot._frames(30)
	bot.world.player.act("skill_heavy", 0.4, "W_A02")
	await bot._frames(14)
	await _shot("04_forest_heavy_strike")


func _mine_mage() -> void:
	await _start("mine", 500, "MAGE")
	var guard := _enemy("MINE_HEAVY_GUARD", 230)
	var cons := _enemy("MINING_CONSTRUCT", -200)
	await bot._frames(5)
	guard._set_state("telegraph")
	guard.telegraph_time = 99.0
	bot.world.player.act("skill_area", 0.5, "M_A02")
	await bot._frames(12)
	await _shot("05_mine_mage_area_guard_construct")
	bot.world.player.act("skill_ring", 0.4, "M_A03")
	await bot._frames(6)
	await _shot("06_mine_mage_frost_ring")


func _core() -> void:
	await _start("tower_core", 300, "WARRIOR")
	var b: WardenBoss = bot.world.boss
	if b == null:
		print("SHOT no boss")
		return
	b.activate()
	await bot._frames(50)
	b.attack = "SLAM"
	b._set_stage("warn", 99.0)
	await bot._frames(20)
	await _shot("07_core_warden_slam_warning")
	b.phase = 2
	b.attack = "EXPOSE"
	b._set_stage("act", 99.0)
	await bot._frames(20)
	await _shot("08_core_warden_phase3_exposed")
	b.stage = "dormant"


## Title, hit effects, a bolt in flight, inventory icons, class cards, a story picture.
func _extras() -> void:
	await _start("forest", 600, "MAGE")
	var p: Player = bot.world.player
	var wolf := _enemy("RAIN_WOLF", 120)
	await bot._frames(3)
	wolf.receive_hit(Hit.make(6, p, Vector2(80, 0), "fire"))
	p.combat._fire(true)
	await bot._frames(5)
	await _shot("09_forest_fire_hit_aura_charged_bolt")
	await _start("town", 900, "WARRIOR")
	GameState.commit("SHOT_ITEMS", [{"op": "grant_generated", "base": "EQ_SWORD_RAINEDGE", "quality": "rare", "seed": "shot"}], "system", false)
	bot.world.open_menu("inventory")
	await bot._frames(10)
	await _shot("10_inventory_icons")
	bot.world._menu.close()
	await bot._frames(5)
	var cards: CanvasLayer = bot.world._class_cards()
	var box: DialogueBox = bot.world.dialogue
	box._open()
	box._show_text("", "...", "", "", "")
	await bot._frames(10)
	await _shot("11_class_cards")
	if is_instance_valid(cards):
		cards.queue_free()
	box._close()
	await bot._frames(3)
	box._open()
	var pic: String = DialogueBox.cutscene_for("C00-04")
	box._cutscene.texture = load(pic)
	box._cutscene.visible = true
	box._show_text("", Loc.line_text("C00-04"), "", "C00-04", Loc.line_speaker("C00-04"))
	await bot._frames(10)
	await _shot("12_cutscene_C00")
	box._close()
	bot.world.queue_free()
	await bot._frames(3)
	var menu: Control = load("res://scenes/main/main_menu.gd").new()
	add_child(menu)
	await bot._frames(10)
	await _shot("13_title")
