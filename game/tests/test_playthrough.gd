extends TestCase
## End-to-end bot playthroughs of the desktop slice from a NEW save:
## C01-C05 in town -> F00-F04 in the Sunken Forest -> E_F verified ->
## walk back to town -> learn the found skill at the library -> save ->
## reload -> identical state. Runs for Warrior, Mage, and a low-trust /
## AI-off Warrior. Use --fixed-fps 60 for speed (game time is unchanged).

var bot: PlaythroughBot


func _game_json() -> String:
	var d: Dictionary = GameState.data.duplicate(true)
	d.erase("metadata")
	d["player"].erase("position")
	d["player"].erase("location_id")
	return JSON.stringify(d, "", true)


func _run(cls: String, low_trust_ai_off: bool, crossing: String) -> void:
	SaveManager.delete_all()
	GameState.new_game()
	Settings.values["ai_enabled"] = not low_trust_ai_off
	Settings.values["gateway_url"] = "http://127.0.0.1:9"
	if low_trust_ai_off:
		for n in GameState.data["npcs"].keys():
			GameState.data["npcs"][n]["trust_hidden"] = 0
	bot = PlaythroughBot.new()
	add_child(bot)
	await bot.start_world()
	var t0 := bot.frames

	# --- Town: C01-C04 ---------------------------------------------------
	check(await bot.walk_to(bot.tile_x(15)), "walk into the market (C01 trigger)")
	await bot.wait_idle()
	check(GameState.has_flag("C01_STALL_SEEN"), "C01 stall scene played")
	check(await bot.use_id("notice_board"), "notice board")
	check(GameState.has_flag("ARRIVE_1"), "ARRIVE_1")
	check(await bot.use_npc("NPC_LING", [2] if low_trust_ai_off else [0]), "talk to Ling")
	check(GameState.has_flag("MEET_LING"), "C02 MEET_LING")
	await bot._frames(60 * 12)  # Ling walks to the library (scripted, visible)
	check(await bot.use_id("library_door"), "library")
	check(GameState.has_flag("QUEST_INVESTIGATIONS_OPEN"), "C03 investigations open")
	check(await bot.use_id("supply_crate", [0 if cls == "WARRIOR" else 1, 0]), "supply crate")
	await bot.wait_idle()
	eq(GameState.data["player"]["class_id"], cls, "class chosen via C04")
	eq(GameState.data["player"]["loadout"].size(), 2, "starting skills equipped")
	check(GameState.data["player"]["equipment"].has("weapon"), "starting weapon equipped")

	# --- Exit to the forest: C05 plays first --------------------------------
	check(await bot.use_id("to_forest"), "use town exit")
	check(GameState.has_flag("FIRST_BELL_ANOMALY"), "C05 played before leaving")
	check(await bot.wait_area("forest"), "arrived in the forest")
	check(GameState.has_flag("F_ENTERED"), "F_ENTERED")

	# --- F00 -----------------------------------------------------------------
	bot.choices = [1] if low_trust_ai_off else [0]
	await bot.walk_to(bot.tile_x(12))
	await bot.wait_idle()
	check(GameState.has_flag("MEET_LI"), "F00 met Li")
	if low_trust_ai_off:
		eq(GameState.npc("NPC_LI")["location_id"], "FOREST_ENTRANCE", "low trust: Li stays at the entrance")
	else:
		eq(GameState.npc("NPC_LI")["location_id"], "FOREST_COLLECTOR", "Li goes ahead to the collector")

	# --- F01 crossing ---------------------------------------------------------
	await bot.walk_to(bot.tile_x(24))
	if crossing == "bridge":
		check(await bot.use_id("fiber_1"), "gather fiber 1")
		check(await bot.use_id("fiber_2"), "gather fiber 2")
		eq(int(GameState.data["player"]["inventory"].get("MAT_FIBER", 0)), 2, "two fibers")
		check(await bot.use_id("broken_bridge", [0]), "repair the bridge")
		check(GameState.has_flag("F_BRIDGE_FIXED"), "F_BRIDGE_FIXED")
		check(await bot.walk_to(bot.tile_x(45)), "cross the repaired bridge")
	else:
		check(await bot.take_high_route(), "cross via the canopy high route")
		check(GameState.has_flag("F_HIGH_ROUTE_OPEN"), "F_HIGH_ROUTE_OPEN")
	check(bot.player().position.x > bot.tile_x(42), "past the broken bridge")

	# --- F02, chest, F03 ------------------------------------------------------
	check(await bot.walk_to(bot.tile_x(75)), "through the echo glade")
	await bot.wait_idle()
	check(GameState.has_flag("F02_ECHO_SEEN"), "F02 echo scene")
	check(await bot.use_id("chest_collector"), "open the guaranteed chest")
	var rec := "REC_W_A06" if cls == "WARRIOR" else "REC_M_A05"
	eq(int(GameState.data["player"]["inventory"].get(rec, 0)), 1, "skill record from chest")
	check(await bot.use_id("collector_panel"), "panel before contacts")
	check(not GameState.has_flag("E_F_VERIFIED"), "evidence needs all three contacts")
	check(await bot.use_id("contact_1"), "contact 1")
	check(await bot.use_id("contact_2", [], true), "contact 2 (platform)")
	check(await bot.use_id("contact_3"), "contact 3")
	check(await bot.use_id("collector_panel"), "collector panel")
	check(GameState.has_flag("E_F_VERIFIED"), "E_F verified from physical evidence")
	eq(GameState.data["world"]["evidence"].get("E_F", {}).get("status", ""), "verified")
	if low_trust_ai_off:
		check(not GameState.has_event("F03:LI_SAW"), "Li absent: no witness memory invented")
	else:
		check(GameState.has_event("F03:LI_SAW"), "Li present: she witnessed the readings")

	# --- F04 and the way back ------------------------------------------------
	bot.choices = [0]
	await bot.walk_to(bot.tile_x(98))
	await bot.wait_idle()
	check(GameState.has_flag("F04_DONE"), "F04 choice made")
	check(await bot.use_id("to_town"), "walk back to the forest exit")
	check(await bot.wait_area("town"), "back in town")

	# --- Library: learn the found skill and slot it ---------------------------
	await bot.walk_to(bot.tile_x(52))
	var desk: Interactable = bot.world.area.interactables["skill_desk"]
	check(await bot.use(desk), "skill desk")
	var menu: GameMenus = bot.world._menu
	check(is_instance_valid(menu), "skill desk menu opened")
	var sid := SkillRules.record_skill(rec)
	menu._learn(rec, sid)
	menu._set_slot(2, sid)
	menu.close()
	await bot._frames(2)
	check(GameState.data["player"]["learned_skills"].has(sid), "learned " + sid)
	eq(GameState.data["player"]["loadout"].size(), 3, "3 actives equipped")
	check(GameState.data["player"]["loadout"].has(sid), "found skill slotted")

	# --- Save, wipe, reload -------------------------------------------------------
	check(SaveManager.save_game("playthrough"), "save")
	var snap := _game_json()
	GameState.new_game()
	var l := SaveManager.load_game()
	check(l["ok"], "reload ok")
	eq(_game_json(), snap, "state identical after reload")
	await bot.start_world()
	eq(String(bot.world.area.def["id"]), "town", "world rebuilt in town after reload")
	check(GameState.has_flag("E_F_VERIFIED") and GameState.has_flag("F04_DONE"), "progress kept")
	print("  [%s%s] frames=%d (%.1f game-min), deaths=%d, coins=%d, items=%d, trust Li=%d" % [cls,
		" low-trust/AI-off" if low_trust_ai_off else "", bot.frames - t0, (bot.frames - t0) / 3600.0, bot.deaths,
		int(GameState.data["player"]["currency"]), GameState.data["player"]["items"].size(), int(GameState.npc("NPC_LI")["trust_hidden"])])
	bot.world.queue_free()
	bot.queue_free()
	SaveManager.delete_all()
	Settings.values["ai_enabled"] = true
	await get_tree().process_frame


func test_playthrough_warrior_bridge() -> void:
	await _run("WARRIOR", false, "bridge")


func test_playthrough_mage_high_route() -> void:
	await _run("MAGE", false, "high")


func test_playthrough_low_trust_ai_off() -> void:
	await _run("WARRIOR", true, "high")
