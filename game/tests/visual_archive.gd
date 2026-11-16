extends Node
## Windowed capture of Round 5 content: C00 dream, archive S00-S01, Gu S02/S03,
## Ling's rainy night S04, C20 linkage, the C21 tower forecourt and the
## C22-C24 tower interior (E_T decoding, maintenance bay, rescue) and the
## C25-C26 Warden fight, C27 and the E01 resolution, and the C28-C32 epilogue.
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
	get_tree().create_timer(1500.0).timeout.connect(func() -> void: get_tree().quit(2))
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
	bot.shot_lines = {"C21-X-HATCH": "30_c21_hatch_zh"}
	await bot.use_id("maint_hatch")
	await bot.wait_area("tower_inner")
	# C22 watch room: two timing records, receiver tuning -> E_T
	bot.shot_lines = {"C22-X-ENTER": "31_c22_watch_room_zh"}
	await bot.use_id("timing_record_a")
	bot.shot_lines = {"C22-X-REC-B": "32_c22_timing_record_b_zh"}
	await bot.use_id("timing_record_b")
	bot.shot_choices = ["33_c22_tuning_choice_zh"]
	bot.shot_lines = {"C22-X-PATTERN": "34_c22_lamp_pattern_zh", "C22-04": "35_c22_alive_when_sent_zh"}
	await bot.use_id("receiver", [1])
	await _journal("36_journal_E_T_zh")
	# C23 maintenance bay: knocking, wrong order -> safety reset, breaker, gates
	bot.shot_lines = {"C23-01": "37_c23_knocking_zh", "C23-03": "38_c23_voice_warning_zh"}
	await bot.walk_to(bot.tile_x(46))
	await bot.wait_idle()
	bot.shot_lines = {"C23-X-RESET": "39_c23_safety_reset_zh"}
	await bot.use_id("gate_lower")
	await bot.use_id("aux_breaker")
	await bot.use_id("gate_lower")
	await bot.bay_climb_upper_gate()
	await _shot("40_c23_upper_gate_platform_zh")
	bot.shot_lines = {"C23-X-DOOR-OPEN": "41_c23_door_open_zh"}
	await bot.use_id("gate_upper")
	await bot.bay_leave_platform()
	# C24 rescue
	bot.shot_lines = {"C24-X-ACTION": "42_c24_che_steps_out_zh", "C24-06": "43_c24_prism_zh", "C24-10": "44_c24_warden_zh"}
	await bot.walk_to(bot.tile_x(72))
	await bot.wait_idle()
	await bot._frames(120)
	await _shot("45_c24_che_walks_to_safety_zh")
	await _journal("46_journal_rescue_zh")
	# C25-C26: the core chamber, the console, the Warden (bot reading the warnings)
	bot.shot_lines = {"C24-X-CORE-DOOR": "47_core_door_zh"}
	await bot.use_id("core_door")
	await bot.wait_area("tower_core")
	bot.shot_choices = ["48_c25_console_choice_zh"]
	bot.shot_lines = {"C25-02": "49_c25_threat_zh", "C25-06": "50_c25_title_zh", "C26-X-TRAVEL": "54_c26_travel_unlocked_zh"}
	await bot.use_id("core_console", [0])
	_watch_fight(bot.world.boss)
	await bot.fight_warden(bot.world.boss)
	await bot.wait_idle()
	await _journal("55_journal_warden_zh")
	# C27 and E01 (STABILIZE): the menu, the cost, a wrong notch, the ending
	bot.shot_lines = {"C27-01": "56_c27_che_note_zh", "C27-X-COST-STABILIZE": "58_c27_cost_zh"}
	bot.shot_choices = ["57_c27_plan_menu_zh", ""]
	await bot.use_id("core_console", [0, 0])
	bot.shot_lines = {"C27-X-LINE-WRONG": "59_e01_wrong_notch_safe_reset_zh"}
	await bot.use_id("prot_line_a", [0])
	await bot.use_id("prot_line_a", [1])
	bot.shot_lines = {"E01-01": "60_e01_bell_zh", "E-X-AFTER-CORE": "61_e01_after_zh", "C29-03": "64_c29_record_room_zh", "C29-04": "65_c29_voice_zh"}
	bot.shot_choices = ["63_c29_touch_choice_zh"]
	await bot.use_id("prot_line_b", [2])
	await bot.wait_area("tower_core")
	await bot.wait_idle()
	_locale("en")
	await _journal("62_journal_resolution_en")
	_locale("zh_CN")
	# C28: A-Che walks home; the reunion in town (attended)
	await bot.use_id("to_bay")
	await bot.wait_area("tower_inner")
	await bot.walk_to(bot.tile_x(2))
	await bot.use_id("to_forecourt")
	await bot.wait_area("tower")
	await bot.wait_idle()
	await bot._frames(120)
	await _shot("66_c28_che_on_the_forecourt_zh")
	await bot.walk_to(bot.tile_x(3))
	await bot.use_id("to_town")
	await bot.wait_area("town")
	await bot.wait_idle()
	await bot.walk_to(bot.tile_x(57))
	await bot.use_id("to_archive")
	await bot.wait_area("archive")
	await bot.wait_idle()
	bot.shot_lines = {"C28-01": "67_c28_reunion_zh", "C28-07": "68_c28_lian_inner_zh"}
	bot.choices = [0]
	await bot.use_id("to_town")
	await bot.wait_area("town")
	await bot._frames(10)
	await bot.wait_idle()
	# C30: the last public record
	bot.shot_lines = {"C30-01": "69_c30_last_record_zh"}
	for i in 3:
		if GameState.has_flag("C30_DONE"):
			break
		await bot.walk_to(bot.tile_x(53))
		await bot.use_npc("NPC_QI")
	await bot.walk_to(bot.tile_x(57))
	await bot.use_id("to_archive")
	await bot.wait_area("archive")
	await bot.wait_idle()
	await bot.use_id("to_town")
	await bot.wait_area("town")
	await bot.wait_idle()
	# C31-C32 at the town gate bridge
	bot.shot_lines = {"C31-01": "70_c31_you_are_leaving_zh", "C32-01": "72_c32_last_page_zh"}
	bot.shot_choices = ["71_c31_invite_choice_zh"]
	bot.choices = [0]
	await bot.walk_to(bot.tile_x(6))
	await bot.wait_idle()
	await bot._frames(30)
	await _shot("73_free_exploration_zh")
	_locale("en")
	await _journal("74_journal_epilogue_en")


## One shot per phase, taken while the fight runs (not awaited by the fight).
func _watch_fight(b: WardenBoss) -> void:
	var want := {
		"51_c26_p1_sweep_warning_zh": func() -> bool: return b.phase == 0 and b.attack == "SWEEP" and b.stage == "warn" and b.stage_time > 0.4,
		"52_c26_p2_crystal_waves_zh": func() -> bool: return b.phase == 1 and b.attack == "CRYSTALS" and b.stage == "warn" and b.stage_time > 0.5,
		"53_c26_p3_core_exposed_zh": func() -> bool: return b.phase == 2 and b.exposed and b.stage_time > 0.5,
	}
	while is_instance_valid(b) and b.stage != "dead" and not want.is_empty():
		for k in want.keys():
			if want[k].call():
				await _shot(k)
				want.erase(k)
				break
		await get_tree().physics_frame
