extends Node
## Framing and feel screenshots (windowed; not part of the test run):
##   sh tools/godot_isolated.sh --path game res://tests/feel_shots.tscn -- "--out=<dir>"
## The arrival narration (with its toasts), the town street, a line of NPC
## dialogue, and one view of each main area, for before/after comparisons.

var out_dir := ""
var bot: PlaythroughBot
const OPEN := ["C01_STALL_SEEN", "ARRIVAL_NOTICE_SEEN", "MEET_LING", "QUEST_INVESTIGATIONS_OPEN", "CLASS_2", "FIRST_BELL_ANOMALY"]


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
	# 0. A brand-new arrival: the opening narration as it plays.
	bot.shot_lines = {"C01-X-ARRIVE-2": "00_arrival_narration"}
	bot.shot_cb = func(n: String) -> void: await _shot(n)
	await _start("town", 3 * 32 + 16, [])
	bot.choices = [1]
	await bot.walk_to(13 * 32 + 16)  # the arrival trigger
	await bot.wait_idle()
	bot.shot_cb = Callable()
	# 1. The street by the notice board, then a line from Ling over it.
	await _start("town", 22 * 32, OPEN)
	await _shot("01_town_street")
	bot.world.dialogue.show_lines(["C02-06"], "NPC_LING")
	for i in 90:
		await get_tree().process_frame
	await _shot("02_town_dialogue")
	bot.world.dialogue._advance.emit()
	await bot._frames(5)
	# 2. One view of each main area.
	for s in [["archive", 14, "03_archive"], ["forest", 24, "04_forest"], ["mine", 12, "05_mine"],
			["tower", 14, "06_tower_forecourt"], ["tower_core", 8, "07_core_arena"]]:
		await _start(s[0], s[1] * 32, OPEN)
		await _shot(s[2])
	# 3. The Boss bar's name line (it rendered as boxes in R24 browser play).
	bot.world.hud.show_boss(bot.world.boss)
	await bot._frames(10)
	await _shot("08_boss_bar")
	print("FEEL_SHOTS done")
	get_tree().quit(0)


func _start(area_id: String, x: float, flags: Array) -> void:
	GameState.new_game()
	var ops: Array = [{"op": "set_player", "key": "class_id", "value": "WARRIOR"}]
	for f in flags:
		ops.append({"op": "set_flag", "key": f})
	if flags.has("MEET_LING"):
		ops.append({"op": "meet_npc", "npc": "NPC_LING"})
	GameState.commit("SHOT_SETUP", ops, "story", false)
	GameState.data["player"]["area"] = area_id
	GameState.data["player"]["position"] = []
	GameState.data["player"]["spawn_tag"] = "x:%d" % int(x)
	bot.auto_answer = true
	await bot.start_world()
	await bot._frames(45)
	await bot.wait_idle()
	await bot._frames(30)


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out_dir.path_join(name + ".png"))
	print("SHOT ", name)
