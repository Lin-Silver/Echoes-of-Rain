extends Node
## Screenshots for the contest registration article (windowed; not part of the test run):
##   sh tools/godot_isolated.sh --path game res://tests/article_shots.tscn -- "--out=<dir>"
## Chinese UI, current build: the arrival narration, Qi's briefing, the class
## choice, and the Warden in the core.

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
	Settings.values["locale"] = "zh_CN"
	Loc.apply_locale("zh_CN")
	bot = PlaythroughBot.new()
	add_child(bot)
	bot.shot_cb = _shot
	# 1. Arrival: the narration about the town and its bell.
	await _start("town", 200, [], "WARRIOR")
	bot.shot_lines = {"C01-X-ARRIVE-2": "a01_arrival_narration", "C01-03": "a02_townsfolk_memory"}
	bot.choices = [1]
	await bot.walk_to(13 * 32 + 16)
	await bot.wait_idle()
	# 2. Ling and the half-toll, then Qi's briefing at the library.
	bot.shot_lines = {"C02-X-BELL-LING": "a03_ling_half_toll", "C03-X-WHY-YOU": "a04_qi_why_you", "C03-X-NET": "a05_qi_bell_net"}
	bot.choices = [0]
	await bot.use_npc("NPC_LING", [0])
	await bot.wait_idle()
	await bot.use_id("library_door")
	await bot.wait_idle()
	# 3. The Warden in the core.
	await _start("tower_core", 300, ["CLASS_2", "MEET_LING", "RESCUE_5"], "MAGE")
	var b: WardenBoss = bot.world.boss
	if b != null:
		b.activate()
		await bot._frames(50)
		b.attack = "SLAM"
		b._set_stage("warn", 99.0)
		await bot._frames(20)
		await _shot("a06_warden_warning")
		b.stage = "dormant"
	print("ARTICLE_SHOTS done")
	get_tree().quit(0)


func _start(area_id: String, x: float, flags: Array, cls: String) -> void:
	GameState.new_game()
	var ops: Array = [{"op": "set_player", "key": "class_id", "value": cls}]
	if flags.has("CLASS_2"):
		var start: Array = SkillRules.data()["starting"][cls]
		for s in start:
			ops.append({"op": "learn_skill", "skill": s})
		ops.append({"op": "init_loadout", "actives": start})
	for f in flags:
		ops.append({"op": "set_flag", "key": f})
	GameState.commit("SHOT_SETUP", ops, "story", false)
	if not flags.has("CLASS_2"):
		GameState.data["player"]["class_id"] = "UNCHOSEN"
	GameState.data["player"]["area"] = area_id
	GameState.data["player"]["position"] = []
	GameState.data["player"]["spawn_tag"] = "x:%d" % int(x)
	bot.auto_answer = true
	await bot.start_world()
	await bot._frames(30)


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out_dir.path_join(name + ".png"))
	print("SHOT ", name)
