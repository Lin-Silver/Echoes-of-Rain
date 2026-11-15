extends Node
## Windowed capture of Round 5 content: C00 dream, archive S00-S01, Gu S02/S03,
## Ling's rainy night S04, C20 linkage and the C21 tower forecourt.
## Mostly zh_CN, a few English shots. Real World scene + PlaythroughBot.
## The second route's evidence (E_M) is set by a labelled capture-setup commit
## so the tower can be photographed; route proof is in test_playthrough.gd.
##   godot --path game res://tests/visual_archive.tscn -- --out=<dir>

var out_dir := ""
var bot: PlaythroughBot


func _ready() -> void:
	SaveManager.use_sandbox()  # never touch the player's slot or settings
	Settings.use_sandbox()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(out_dir)
	get_tree().create_timer(900.0).timeout.connect(func() -> void: get_tree().quit(2))
	await get_tree().process_frame
	await _run()
	SaveManager.delete_all()
	get_tree().quit(0)


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out_dir.path_join(name + ".png"))
	print("SHOT ", name)


func _locale(l: String) -> void:
	Loc.apply_locale(l)
	Settings.values["locale"] = l
	if bot != null and is_instance_valid(bot.world):
		bot.world.hud.refresh()


func _journal(name: String) -> void:
	bot.world.hud.toggle_journal()
	await bot._frames(5)
	await _shot(name)
	bot.world.hud.toggle_journal()


func _run() -> void:
	SaveManager.delete_all()
	Settings.values["gateway_url"] = "http://127.0.0.1:9"
	_locale("zh_CN")
	GameState.new_game(true)
	bot = PlaythroughBot.new()
	bot.shot_cb = _shot
	add_child(bot)
	await bot.start_world()
	# C00 dream
	bot.shot_choices = ["01_c00_prompt_zh"]
	bot.shot_lines = {"C00-X-LINE": "02_c00_light_line_zh"}
	await bot.walk_to(bot.tile_x(5))
	await bot.wait_idle()
	await bot.walk_to(bot.tile_x(24))
	await _shot("03_c00_record_room_zh")
	bot.shot_lines = {"C00-03": "04_c00_dont_touch_zh"}
	await bot.use_id("instrument")
	bot.shot_lines = {"C00-06": "05_c00_pendant_zh", "C00-08": "06_c00_wake_zh"}
	await bot.use_id("instrument")
	await bot.wait_area("town")
	# Town C01-C04 (real scenes)
	await bot.walk_to(bot.tile_x(15))
	await bot.wait_idle()
	await bot.use_id("notice_board")
	await bot.use_npc("NPC_LING", [0])
	await bot._frames(720)
	await bot.use_id("library_door")
	await bot.use_id("supply_crate", [0, 0])
	# Archive S00-S01 with Qi
	await bot.walk_to(bot.tile_x(57))
	await bot.use_id("to_archive")
	await bot.wait_area("archive")
	await bot.walk_to(bot.tile_x(9))
	await bot.wait_idle()
	await _shot("07_archive_reading_room_zh")
	await bot.use_id("public_ledger")
	bot.shot_lines = {"S00-03": "08_s00_missing_page_qi_zh"}
	await bot.use_id("loan_register")
	await bot.use_id("maint_summary")
	await bot.use_id("ladder_crank")
	await bot.archive_climb_gallery()
	await _shot("09_archive_gallery_zh")
	bot.shot_lines = {"S01-01": "10_s01_rubbing_zh"}
	await bot.use_id("stele_rubbing")
	await bot.use_id("chest_gallery")
	await bot.archive_leave_gallery()
	bot.shot_choices = ["11_records_cage_lock_choice_zh"]
	await bot.use_id("catalogue_lock", [1])
	await bot._frames(20)
	await _shot("12_records_cage_open_zh")
	await bot.use_id("duty_log")
	bot.shot_choices = ["13_s01_collation_choice_zh"]
	bot.shot_lines = {"S01-05": "14_s01_qi_grounds_zh"}
	await bot.use_id("collation_desk", [1])
	await _journal("15_journal_E_S_verified_zh")
	_locale("en")
	await _journal("16_journal_E_S_verified_en")
	_locale("zh_CN")
	await bot.use_id("to_town")
	await bot.wait_area("town")
	# S03 on the way to Gu, then S02 with the confession
	bot.shot_lines = {"S03-02": "17_s03_qi_gu_argument_zh", "S02-A1": "19_s02_gu_confession_zh"}
	bot.shot_choices = ["", "18_s02_approach_choice_zh"]
	await bot.use_npc("NPC_GU", [0, 0])
	# S04 at the library
	await bot._frames(60 * 10)
	bot.shot_choices = ["20_s04_offer_zh", "22_s04_response_choice_zh"]
	bot.shot_lines = {"S04-04": "21_s04_ling_fear_zh", "S04-08": "23_s04_end_zh"}
	await bot.use_id("library_door", [0, 0])
	# Second evidence for the tower photos (capture setup, not a route proof).
	GameState.commit("VISUAL_SETUP:E_M", [{"op": "add_evidence", "id": "E_M", "source": "visual capture setup"}], "story")
	bot.shot_choices = ["24_c20_link_choice_zh"]
	bot.shot_lines = {"C20-05": "25_c20_qi_route_map_zh"}
	await bot.start_world()  # back into town: C20 linkage
	await bot.wait_idle()
	await bot.walk_to(bot.tile_x(104))
	await bot.use_id("tower_road")
	await bot.wait_area("tower")
	bot.shot_lines = {"C21-01": "26_c21_forecourt_zh"}
	await bot.walk_to(bot.tile_x(7))
	await bot.wait_idle()
	bot.shot_lines = {"C21-X-ANCHOR": "27_c21_node_registered_travel_locked_zh"}
	await bot.use_id("travel_anchor")
	bot.shot_lines = {"C21-X-MARKS-S": "28_c21_marks_compared_zh"}
	await bot.use_id("maint_marks")
	await bot.tower_climb_scaffold()
	await _shot("29_c21_scaffold_zh")
	bot.shot_lines = {"C21-X-NOT-IMPLEMENTED": "30_c21_interior_not_implemented_zh"}
	await bot.use_id("maint_hatch")
	_locale("en")
	bot.shot_lines = {"C21-X-NOT-IMPLEMENTED": "31_c21_interior_not_implemented_en"}
	await bot.use_id("maint_hatch")
	await _journal("32_journal_tower_en")
