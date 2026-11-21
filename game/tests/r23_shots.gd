extends Node
## Round 23 screenshots (windowed; not part of the test run):
##   sh tools/godot_isolated.sh --path game res://tests/r23_shots.tscn -- "--out=<dir>"
## The mine head and its portal, the east gate banner, the forest's far end,
## the guide trail toward Ling with her marker, and the map.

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
	# 1. A new arrival: the trail toward the girl at the notice board.
	await _start("town", 600, ["C01_STALL_SEEN", "ARRIVAL_NOTICE_SEEN"])
	await _shot("01_trail_to_ling")
	await bot.walk_to(bot.world.player.position.x + 260.0)
	await bot._frames(20)
	await _shot("01b_trail_reeled_in")
	# 2. The mine head from the street, the dig and the portal.
	var open := ["C01_STALL_SEEN", "ARRIVAL_NOTICE_SEEN", "MEET_LING", "QUEST_INVESTIGATIONS_OPEN", "CLASS_2", "FIRST_BELL_ANOMALY", "E_S_VERIFIED", "S_ARCHIVE_MISSING_PAGE_FOUND"]
	await _start("town", 84 * 32, open)
	await _shot("02_mine_head_street")
	await bot.walk_to(97 * 32 + 16)
	await bot._frames(40)
	await _shot("03_mine_portal_banner")
	# 3. The east gate and its banner.
	await bot.walk_to(116 * 32 + 16)
	await bot._frames(40)
	await _shot("04_east_gate_banner")
	# 4. The map.
	MapScreen.record_view("town", Rect2(0, 0, 3904, 736))
	MapScreen.record_view("forest", Rect2(0, 0, 4864, 640))
	MapScreen.record_view("archive", Rect2(0, 0, 2880, 576))
	bot.world.open_map()
	await bot._frames(10)
	await _shot("05_map_town")
	bot.world.close_map()
	# 5. The forest's far end: the sealed tower road.
	await _start("forest", 146 * 32, open)
	await bot._frames(40)
	await _shot("06_forest_tower_fence")
	print("R23_SHOTS done")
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


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out_dir.path_join(name + ".png"))
	print("SHOT ", name)
