extends TestCase
## Scripted bot playthroughs of the desktop slice from NEW saves (real world
## scenes, real physics, the same interact() path as the E key). These are
## automated runs, not human playtests. Use --fixed-fps 60 for speed.
##
## Routes: town C01-C05 -> Forest F00-F04 and/or Old Mine M00-M04 ->
## back to town -> save -> reload -> identical state.

var bot: PlaythroughBot


func _game_json() -> String:
	var d: Dictionary = GameState.data.duplicate(true)
	d.erase("metadata")
	d["player"].erase("position")
	d["player"].erase("location_id")
	return JSON.stringify(d, "", true)


func _new_run(low_trust_ai_off: bool) -> void:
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


func _end_run() -> void:
	bot.world.queue_free()
	bot.queue_free()
	SaveManager.delete_all()
	Settings.values["ai_enabled"] = true
	await get_tree().process_frame


# --- Town C01-C04 ----------------------------------------------------------

func _town_intro(cls: String, low_trust: bool) -> void:
	check(await bot.walk_to(bot.tile_x(15)), "walk into the market (C01 trigger)")
	await bot.wait_idle()
	check(GameState.has_flag("C01_STALL_SEEN"), "C01 stall scene played")
	check(await bot.use_id("notice_board"), "notice board")
	check(GameState.has_flag("ARRIVE_1"), "ARRIVE_1")
	check(await bot.use_npc("NPC_LING", [2] if low_trust else [0]), "talk to Ling")
	check(GameState.has_flag("MEET_LING"), "C02 MEET_LING")
	await bot._frames(60 * 12)  # Ling walks to the library (scripted, visible)
	check(await bot.use_id("library_door"), "library")
	check(GameState.has_flag("QUEST_INVESTIGATIONS_OPEN"), "C03 investigations open")
	check(await bot.use_id("supply_crate", [0 if cls == "WARRIOR" else 1, 0]), "supply crate")
	await bot.wait_idle()
	eq(GameState.data["player"]["class_id"], cls, "class chosen via C04")
	eq(GameState.data["player"]["loadout"].size(), 2, "starting skills equipped")
	check(GameState.data["player"]["equipment"].has("weapon"), "starting weapon equipped")


func _go(exit_id: String, area_id: String) -> void:
	check(await bot.use_id(exit_id), "use exit " + exit_id)
	check(GameState.has_flag("FIRST_BELL_ANOMALY"), "C05 played before the first route")
	check(await bot.wait_area(area_id), "arrived in " + area_id)


# --- Forest F00-F04 -----------------------------------------------------------

func _forest(low_trust: bool, crossing: String) -> void:
	await _go("to_forest", "forest")
	check(GameState.has_flag("F_ENTERED"), "F_ENTERED")
	bot.choices = [1] if low_trust else [0]
	await bot.walk_to(bot.tile_x(12))
	await bot.wait_idle()
	check(GameState.has_flag("MEET_LI"), "F00 met Li")
	if low_trust:
		eq(GameState.npc("NPC_LI")["location_id"], "FOREST_ENTRANCE", "low trust: Li stays at the entrance")
	else:
		eq(GameState.npc("NPC_LI")["location_id"], "FOREST_COLLECTOR", "Li goes ahead to the collector")
	await bot.walk_to(bot.tile_x(24))
	if crossing == "bridge":
		check(await bot.use_id("fiber_1"), "gather fiber 1")
		check(await bot.use_id("fiber_2"), "gather fiber 2")
		check(await bot.use_id("broken_bridge", [0]), "repair the bridge")
		check(GameState.has_flag("F_BRIDGE_FIXED"), "F_BRIDGE_FIXED")
		check(await bot.walk_to(bot.tile_x(45)), "cross the repaired bridge")
	else:
		check(await bot.take_high_route(), "cross via the canopy high route")
		check(GameState.has_flag("F_HIGH_ROUTE_OPEN"), "F_HIGH_ROUTE_OPEN")
	check(await bot.walk_to(bot.tile_x(75)), "through the echo glade")
	await bot.wait_idle()
	check(GameState.has_flag("F02_ECHO_SEEN"), "F02 echo scene")
	check(await bot.use_id("chest_collector"), "open the forest chest")
	check(await bot.use_id("collector_panel"), "panel before contacts")
	check(not GameState.has_flag("E_F_VERIFIED"), "E_F needs all three contacts")
	check(await bot.use_id("contact_1"), "contact 1")
	check(await bot.use_id("contact_2", [], true), "contact 2 (platform)")
	check(await bot.use_id("contact_3"), "contact 3")
	check(await bot.use_id("collector_panel"), "collector panel")
	check(GameState.has_flag("E_F_VERIFIED"), "E_F verified from physical evidence")
	if low_trust:
		check(not GameState.has_event("F03:LI_SAW"), "Li absent: no witness memory invented")
	else:
		check(GameState.has_event("F03:LI_SAW"), "Li present: she witnessed the readings")
	bot.choices = [0]
	await bot.walk_to(bot.tile_x(98))
	await bot.wait_idle()
	check(GameState.has_flag("F04_DONE"), "F04 choice made")
	check(await bot.use_id("to_town"), "forest exit")
	check(await bot.wait_area("town"), "back in town from the forest")


# --- Old Mine M00-M04 ------------------------------------------------------------

## path: "lift" or "side_shaft". use_yan: get tools from Yan (M00) or the cabinet.
func _mine(path: String, use_yan: bool) -> void:
	if use_yan:
		await bot.walk_to(bot.tile_x(69))
		check(await bot.use_id("smithy_door"), "talk to Yan (M00)")
		check(GameState.has_flag("M00_YAN_TALKED") and GameState.has_flag("M_TOOL_ACCESS"), "M00: tools from Yan")
		var menu: GameMenus = bot.world._menu
		check(is_instance_valid(menu) and menu.mode == "smith", "M00 opens the forge (upgrade tutorial)")
		if is_instance_valid(menu):
			_check_smith_insufficient(menu)
			menu.close()
		await bot._frames(3)
	await _go("to_mine", "mine")
	check(not GameState.has_flag("E_M_VERIFIED"), "mine entered without E_M")
	if not use_yan:
		check(await bot.use_id("tool_cabinet"), "public maintenance cabinet")
		check(GameState.has_flag("M_TOOL_ACCESS"), "tools without Yan")
		check(not GameState.has_flag("M00_YAN_TALKED"), "Yan not involved")
	check(await bot.use_id("ore_1"), "mine ore 1")
	if path == "lift":
		check(await bot.use_id("lift_control_top"), "inspect the stuck lift")
		check(not GameState.has_flag("M_LIFT_FIXED"), "cannot repair without parts")
		check(await bot.use_id("machine_gear"), "machine-room gear")
		check(await bot.use_id("ore_2"), "mine ore 2")
		check(await bot.mine_fetch_fuse(), "fuse plate from the shaft, climbed back out")
		check(await bot.use_id("lift_control_top", [0]), "repair the lift")
		check(GameState.has_flag("M_LIFT_FIXED"), "M_LIFT_FIXED")
		await bot._frames(120)
		check(await bot.ride_lift(), "ride the lift down")
		check(absf(bot.y() - 800.0) < 4.0, "on the lower level (y=%.0f)" % bot.y())
		check(GameState.has_flag("MINE_LIFT_DOWN"), "lift position saved as down")
	else:
		check(await bot.cross_lift_gap(true), "jump the open lift shaft (eastbound)")
		check(await bot.side_shaft_down(), "down the side shaft")
		check(GameState.has_flag("M_SIDE_SHAFT_OPEN"), "M_SIDE_SHAFT_OPEN")
		check(GameState.has_event("BREAK:mine:boulder_side_shaft"), "boulder broken once")
		check(not GameState.has_flag("M_LIFT_FIXED"), "side shaft needs no lift repair")
	check(await bot.use_id("che_note", [], true), "A-Che's note (M02, on the raised platform)")
	check(GameState.has_flag("M_CHE_NOTE_READ"), "M_CHE_NOTE_READ")
	check(not GameState.npc("NPC_LING")["known_claims"].has("CLAIM_CHE_IN_MAINTENANCE_BAY"), "note reveals no exact location")
	check(not GameState.data["world"]["journal_hints"].has("FACT:CLAIM_CHE_IN_MAINTENANCE_BAY"), "journal holds no location fact")
	# M03 gating: nothing grants E_M early or out of order.
	check(await bot.use_id("guard_console"), "guard console")
	check(GameState.has_flag("M03_GUARD_CLEARED"), "guard powered down with tools")
	check(await bot.use_id("prism_view"), "prism before steps")
	check(not GameState.has_flag("E_M_VERIFIED"), "no E_M before comparing/disconnecting")
	check(await bot.use_id("inspection_switch"), "switch before comparing")
	check(not GameState.has_flag("M03_CIRCUIT_OFF"), "cannot disconnect before comparing")
	check(await bot.use_id("old_params"), "compare old parameters")
	check(await bot.use_id("prism_view"), "prism before disconnecting")
	check(not GameState.has_flag("E_M_VERIFIED"), "no E_M with circuit still on")
	check(await bot.use_id("inspection_switch"), "disconnect the inspection circuit")
	var ore_before := int(GameState.data["player"]["inventory"].get("MAT_ORE_COMMON", 0))
	check(await bot.use_id("prism_view"), "observe reverse flow")
	check(GameState.has_flag("E_M_VERIFIED"), "E_M verified")
	eq(GameState.data["world"]["evidence"].get("E_M", {}).get("status", ""), "verified")
	eq(int(GameState.data["player"]["inventory"].get("MAT_ORE_COMMON", 0)), ore_before + 1, "repair material granted")
	var rev := GameState.story_revision()
	check(await bot.use_id("prism_view"), "observe again")
	eq(GameState.story_revision(), rev, "second observation changes nothing")
	eq(GameState.data["world"]["evidence_ids"].count("E_M"), 1, "E_M not duplicated")
	eq(int(GameState.data["player"]["inventory"].get("MAT_ORE_COMMON", 0)), ore_before + 1, "material not granted twice")
	check(await bot.use_id("chest_inspection"), "mine chest")
	# Back up and out.
	if path == "lift":
		check(await bot.ride_lift(), "ride the lift up")
	else:
		check(await bot.side_shaft_up(), "climb the side shaft back up")
		check(await bot.cross_lift_gap(false), "jump the open lift shaft (westbound)")
	check(absf(bot.y() - 320.0) < 4.0, "upper level (y=%.0f)" % bot.y())
	check(await bot.use_id("to_town"), "mine exit")
	check(await bot.wait_area("town"), "back in town from the mine")


func _check_smith_insufficient(menu: GameMenus) -> void:
	var p: Dictionary = GameState.data["player"]
	var weapon: Dictionary = p["items"][0]
	var cost := ItemRules.upgrade_cost(weapon)
	var can_afford: bool = int(p["currency"]) >= int(cost["coins"]) and int(p["inventory"].get(cost["material"], 0)) >= int(cost["amount"])
	check(not can_afford, "fresh save cannot afford an upgrade")
	var disabled := true
	for c in menu._box.get_children():
		if c is Button and String(c.text).begins_with(tr("SMITH_UPGRADE").get_slice("%", 0)) and not c.disabled:
			disabled = false
	check(disabled, "upgrade buttons disabled when materials are insufficient")
	menu._upgrade(weapon)
	eq(menu._status, tr("SMITH_FAIL"), "forced upgrade attempt refused with a message")
	eq(int(GameState.data["player"]["items"][0]["level"]), 0, "item unchanged")


func _smith_upgrade_success() -> void:
	await bot.walk_to(bot.tile_x(69))
	check(await bot.use_id("smithy_door"), "back to Yan")
	var menu: GameMenus = bot.world._menu
	check(is_instance_valid(menu) and menu.mode == "smith", "forge open")
	if not is_instance_valid(menu):
		return
	var p: Dictionary = GameState.data["player"]
	var weapon: Dictionary = p["items"][0]
	var before: Array = weapon["affixes"].duplicate(true)
	var coins := int(p["currency"])
	menu._upgrade(weapon)
	eq(menu._status, tr("SMITH_DONE"), "upgrade succeeded")
	var after: Dictionary = GameState.data["player"]["items"][0]
	eq(int(after["level"]), 1, "weapon +1")
	eq(after["affixes"][0]["stat"], before[0]["stat"], "affix kept, not rerolled")
	check(int(after["affixes"][0]["value"]) > int(before[0]["value"]), "affix value grew")
	eq(int(GameState.data["player"]["currency"]), coins - 20, "coins spent")
	menu.close()
	await bot._frames(3)


func _m04_materials() -> void:
	await bot.walk_to(bot.tile_x(69))
	var stock := int(GameState.npc("NPC_YAN")["inventory"].get("MAT_ORE_COMMON", 0))
	var ore := int(GameState.data["player"]["inventory"].get("MAT_ORE_COMMON", 0))
	check(await bot.use_id("smithy_door", [0]), "M04 with Yan")
	check(GameState.has_flag("M04_DONE") and GameState.has_flag("M04_MATERIALS_GIVEN"), "M04 materials chosen")
	eq(int(GameState.npc("NPC_YAN")["inventory"].get("MAT_ORE_COMMON", 0)), stock - 2, "taken from Yan's existing stock")
	eq(int(GameState.data["player"]["inventory"].get("MAT_ORE_COMMON", 0)), ore + 2, "player received exactly 2")
	check(await bot.use_id("smithy_door"), "talk to Yan again")
	if is_instance_valid(bot.world._menu):
		bot.world._menu.close()
	await bot._frames(3)
	eq(int(GameState.data["player"]["inventory"].get("MAT_ORE_COMMON", 0)), ore + 2, "M04 gift not repeatable")
	check(not GameState.commit("M04:CHOICE", [{"op": "give_item", "npc": "NPC_YAN", "item": "MAT_ORE_COMMON"}], "story", false), "replayed M04 event refused")


# --- Finish: save, wipe, reload -----------------------------------------------

func _save_reload(expect_evidence: Array) -> void:
	for e in expect_evidence:
		check(GameState.data["world"]["evidence"].get(e, {}).get("status", "") == "verified", e + " verified before saving")
	check(SaveManager.save_game("playthrough"), "save")
	var snap := _game_json()
	GameState.new_game()
	var l := SaveManager.load_game()
	check(l["ok"], "reload ok")
	eq(_game_json(), snap, "state identical after reload")
	await bot.start_world()
	eq(String(bot.world.area.def["id"]), "town", "world rebuilt in town after reload")
	for e in expect_evidence:
		check(GameState.has_flag(e + "_VERIFIED"), e + " survives reload")
	eq(ConvergenceRules.tower_ready(GameState.data), expect_evidence.size() >= 2, "tower convergence = two distinct routes")
	eq(GameState.has_flag("GATHER_3"), expect_evidence.size() >= 2, "GATHER_3 milestone matches")


func _learn_found_skill(rec: String) -> void:
	await bot.walk_to(bot.tile_x(52))
	check(await bot.use(bot.world.area.interactables["skill_desk"]), "skill desk")
	var menu: GameMenus = bot.world._menu
	check(is_instance_valid(menu), "skill desk menu opened")
	if not is_instance_valid(menu):
		return
	var sid := SkillRules.record_skill(rec)
	menu._learn(rec, sid)
	menu._set_slot(2, sid)
	menu.close()
	await bot._frames(2)
	check(GameState.data["player"]["loadout"].has(sid), "found skill slotted: " + sid)


func _report(label: String, t0: int) -> void:
	print("  [%s] frames=%d (%.1f game-min), deaths=%d, coins=%d, items=%d, evidence=%s, trust Li=%d Yan=%d" % [label,
		bot.frames - t0, (bot.frames - t0) / 3600.0, bot.deaths, int(GameState.data["player"]["currency"]),
		GameState.data["player"]["items"].size(), str(GameState.data["world"]["evidence_ids"]),
		int(GameState.npc("NPC_LI")["trust_hidden"]), int(GameState.npc("NPC_YAN")["trust_hidden"])])


# --- Runs ---------------------------------------------------------------------------

func test_playthrough_warrior_bridge() -> void:
	await _new_run(false)
	var t0 := bot.frames
	await _town_intro("WARRIOR", false)
	await _forest(false, "bridge")
	await _learn_found_skill("REC_W_A06")
	await _save_reload(["E_F"])
	_report("WARRIOR forest", t0)
	await _end_run()


func test_playthrough_mage_high_route() -> void:
	await _new_run(false)
	var t0 := bot.frames
	await _town_intro("MAGE", false)
	await _forest(false, "high")
	await _learn_found_skill("REC_M_A05")
	await _save_reload(["E_F"])
	_report("MAGE forest", t0)
	await _end_run()


func test_playthrough_low_trust_ai_off() -> void:
	await _new_run(true)
	var t0 := bot.frames
	await _town_intro("WARRIOR", true)
	await _forest(true, "high")
	await _save_reload(["E_F"])
	_report("WARRIOR forest low-trust/AI-off", t0)
	await _end_run()


## Warrior: Mine (Yan's tools, lift) -> M04 -> smith upgrade -> Forest.
func test_route_warrior_mine_then_forest() -> void:
	await _new_run(false)
	var t0 := bot.frames
	await _town_intro("WARRIOR", false)
	await _mine("lift", true)
	check(not GameState.has_flag("E_F_VERIFIED"), "mine completed without forest evidence")
	check(not GameState.has_flag("GATHER_3"), "one route does not qualify for the tower")
	await _m04_materials()
	await _smith_upgrade_success()
	await _forest(false, "bridge")
	check(GameState.has_flag("GATHER_3"), "E_M + E_F -> GATHER_3")
	await _save_reload(["E_M", "E_F"])
	_report("WARRIOR mine->forest", t0)
	await _end_run()


## Mage: Forest -> Mine (public cabinet, side shaft, no Yan).
func test_route_mage_forest_then_mine() -> void:
	await _new_run(false)
	var t0 := bot.frames
	await _town_intro("MAGE", false)
	await _forest(false, "high")
	check(not GameState.has_flag("GATHER_3"), "one route does not qualify for the tower")
	await _mine("side_shaft", false)
	check(GameState.has_flag("GATHER_3"), "E_F + E_M -> GATHER_3")
	await _save_reload(["E_F", "E_M"])
	_report("MAGE forest->mine", t0)
	await _end_run()


## Low trust, AI disabled, no help from Yan: mine via cabinet tools and lift.
func test_route_mine_low_trust_ai_off_no_yan() -> void:
	await _new_run(true)
	var t0 := bot.frames
	await _town_intro("WARRIOR", true)
	await _mine("lift", false)
	check(not GameState.has_flag("M00_YAN_TALKED") and not GameState.has_flag("M04_DONE"), "Yan never helped")
	eq(int(GameState.npc("NPC_YAN")["inventory"].get("MAT_ORE_COMMON", 0)), 3, "Yan's stock untouched")
	await _save_reload(["E_M"])
	_report("WARRIOR mine low-trust/AI-off/no-Yan", t0)
	await _end_run()
