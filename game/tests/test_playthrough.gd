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
	Settings.values["quest_tracker"] = true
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


# --- Archive S00-S03 -----------------------------------------------------------------

## qi_expected: Qi is at the library next to the door and willing (trust), so
## she comes down with Lian; otherwise the public archive is used alone.
func _archive(qi_expected: bool) -> void:
	await bot.walk_to(bot.tile_x(57))
	await _go("to_archive", "archive")
	eq(String(GameState.npc("NPC_QI")["location_id"]) == "ARCHIVE_READING_ROOM", qi_expected, "Qi came down only if present and willing")
	eq(bot.world.area.npcs.has("NPC_QI"), qi_expected, "Qi's body is in the archive only if her state says so")
	check(not GameState.has_flag("E_S_VERIFIED"), "archive entered without E_S")
	check(await bot.use_id("public_ledger"), "public ledger")
	check(GameState.has_flag("S_ARCHIVE_ENTERED"), "archive intro played")
	check(not GameState.has_flag("S_ARCHIVE_MISSING_PAGE_FOUND"), "one record alone proves nothing")
	check(await bot.use_id("loan_register"), "loan register")
	check(GameState.has_flag("S_ARCHIVE_MISSING_PAGE_FOUND"), "S00 missing-page finding")
	check(not GameState.has_flag("E_S_VERIFIED"), "S00 is not E_S")
	check(await bot.use_id("maint_summary"), "public maintenance summary")
	check(await bot.use_id("collation_desk"), "collation desk with records missing")
	check(not GameState.has_flag("E_S_VERIFIED"), "no E_S before all three records")
	check(await bot.use_id("ladder_crank"), "rolling ladder crank")
	check(GameState.has_flag("S_LADDER_SET"), "S_LADDER_SET")
	check(await bot.archive_climb_gallery(), "climb the ladder onto the gallery")
	check(await bot.use_id("stele_rubbing"), "stele rubbing")
	check(await bot.use_id("chest_gallery"), "gallery chest")
	check(await bot.archive_leave_gallery(), "back down to the stacks")
	check(await bot.use_id("catalogue_lock", [0]), "catalogue lock, wrong call number")
	check(not GameState.has_flag("S_CAGE_OPEN"), "wrong call number refused")
	check(await bot.use_id("catalogue_lock", [1]), "catalogue lock, call number from the register")
	check(GameState.has_flag("S_CAGE_OPEN"), "records cage open")
	check(await bot.use_id("duty_log"), "tower duty log inside the cage")
	check(await bot.use_id("collation_desk", [0]), "collation: unsupported conclusion")
	check(not GameState.has_flag("E_S_VERIFIED"), "wrong conclusion grants nothing")
	check(await bot.use_id("collation_desk", [1]), "collation: isolation purpose")
	check(GameState.has_flag("E_S_VERIFIED"), "E_S verified from the three public records")
	eq(GameState.data["world"]["evidence_ids"].count("E_S"), 1, "E_S once")
	var rev := GameState.story_revision()
	check(await bot.use_id("collation_desk"), "desk again")
	eq(GameState.story_revision(), rev, "second collation changes nothing")
	eq(GameState.npc("NPC_QI")["known_claims"].has("CLAIM_TOWER_PROTECTIVE_PURPOSE"), qi_expected, "Qi knows the purpose only if she witnessed it")
	check(not GameState.has_flag("GU_CONFESSION"), "E_S does not need or imply Gu's confession")
	check(await bot.use_id("to_town"), "archive exit")
	check(await bot.wait_area("town"), "back in town from the archive")
	if qi_expected:
		eq(GameState.npc("NPC_QI")["location_id"], "TOWN_LIBRARY", "Qi went back up with Lian")


## Gu (S02). The S03 trigger lies between the archive door and Gu, so the
## argument may play first; picks = [s03 answer (if it plays), gu approach].
func _gu(picks: Array, expect_confession: bool) -> void:
	var s03_possible := GameState.has_flag("E_S_VERIFIED") and not GameState.has_flag("S03_DONE")
	check(await bot.use_npc("NPC_GU", picks if s03_possible else picks.slice(1)), "talk to Gu (S02)")
	check(GameState.has_flag("S02_DONE"), "S02 done")
	eq(GameState.has_flag("GU_CONFESSION"), expect_confession, "Gu confession matches knowledge + trust + evidence")
	eq(GameState.data["world"]["journal_hints"].has("CLAIM:NPC_GU:CLAIM_GU_SIMPLIFIED_CIRCUIT"), expect_confession, "journal testimony only after a real confession")
	if not expect_confession:
		var heard := false
		for c in GameState.npc("NPC_QI")["received_claims"]:
			heard = heard or c["claim"] == "CLAIM_GU_SIMPLIFIED_CIRCUIT"
		check(not heard and not GameState.npc("NPC_QI")["known_claims"].has("CLAIM_GU_SIMPLIFIED_CIRCUIT"), "Qi cannot know what Gu never said")


## Ling's rainy night at the library. pick: [0 stay, response] or [1] decline.
func _s04_library(pick: Array) -> void:
	check(GameState.has_flag("S04_INVITED"), "Ling invited Lian after the first verified evidence")
	eq(GameState.npc("NPC_LING")["location_id"], "TOWN_LIBRARY", "Ling walked to the library")
	var trust := int(GameState.npc("NPC_LING")["trust_hidden"])
	var evidence: Array = GameState.data["world"]["evidence_ids"].duplicate()
	check(await bot.use_id("library_door", pick), "library at night")
	eq(GameState.data["world"]["evidence_ids"], evidence, "S04 grants no evidence")
	if pick[0] == 0:
		check(GameState.has_flag("LING_LIBRARY_NIGHT"), "LING_LIBRARY_NIGHT")
		eq(GameState.data["event_ledger"]["applied_event_ids"].count("S04:NIGHT"), 1, "night committed once")
		check(int(GameState.npc("NPC_LING")["trust_hidden"]) - trust <= 3, "no trust farming")
		var rev := GameState.story_revision()
		check(await bot.use_id("library_door"), "library again")
		eq(GameState.data["event_ledger"]["applied_event_ids"].count("S04:NIGHT"), 1, "the night is not repeatable")
		check(GameState.story_revision() - rev <= 1, "revisit commits nothing new from S04")
	else:
		check(GameState.has_flag("S04_DECLINED") and not GameState.has_flag("LING_LIBRARY_NIGHT"), "declined, nothing committed but the refusal")


## Tower forecourt (C21). fallback: picks if the S04 fallback is offered.
func _tower(fallback: Array, wrong_tune: bool = false, wrong_gate: bool = false) -> void:
	check(GameState.has_flag("C20_LINKED") and GameState.has_flag("TOWER_ACCESS_READY"), "C20 linkage done on return to town")
	await bot.walk_to(bot.tile_x(104))
	var offered: bool = not GameState.has_flag("LING_LIBRARY_NIGHT") and not GameState.has_flag("S04_FALLBACK_OFFERED") \
		and WorldRegistry.location(String(GameState.npc("NPC_LING")["location_id"])).get("area", "") == "town"
	bot.choices = []
	check(await bot.use_id("tower_road", fallback if offered else []), "tower road")
	if offered:
		check(GameState.has_flag("S04_FALLBACK_OFFERED"), "S04 offered once before the tower")
	if not _reloading_to_tower() and GameState.has_flag("LING_LIBRARY_NIGHT"):
		await bot.walk_to(bot.tile_x(104))
		check(await bot.use_id("tower_road"), "tower road after the night")
	check(await bot.wait_area("tower"), "arrived at the tower forecourt")
	check(await bot.walk_to(bot.tile_x(7)), "into the forecourt")
	await bot.wait_idle()
	check(GameState.has_flag("TOWER_FORECOURT_REACHED") and GameState.has_flag("TOWER_4"), "C21: TOWER_4, forecourt reached")
	check(await bot.use_id("travel_anchor"), "register the fixed node")
	check(GameState.data["world"]["activated_fast_travel"].has("FT_TOWER_FORECOURT"), "travel node recorded")
	check(not bool(GameState.data["world"]["fast_travel_unlocked"]), "travel still locked before the Boss")
	eq(GameState.data["world"]["last_respawn"], "CP_TOWER_FORECOURT", "respawn at the forecourt")
	check(await bot.use_id("maint_marks"), "compare the maintenance marks")
	check(await bot.use_id("outer_gate"), "outer gate sealed")
	check(await bot.tower_climb_scaffold(), "climb the collapsed scaffold")
	check(not GameState.has_flag("RESCUE_5") and not GameState.data["world"]["evidence_ids"].has("E_T"), "no rescue or E_T before the interior")
	check(await bot.use_id("maint_hatch"), "maintenance hatch")
	check(GameState.has_flag("TOWER_INNER_PATH_FOUND"), "physical way in found")
	check(await bot.wait_area("tower_inner"), "through the hatch into the tower")
	await _tower_interior(wrong_tune, wrong_gate)
	check(await bot.wait_area("tower"), "back out on the forecourt")
	# After the Warden: fixed-node travel from the forecourt pillar to the town gate.
	var dest: Array = load("res://scenes/world/world.gd").travel_destinations("FT_TOWER_FORECOURT")
	if dest.has("FT_TOWN_GATE"):
		check(await bot.use_id("travel_anchor", [dest.find("FT_TOWN_GATE")]), "forecourt node: travel to the town gate")
		check(await bot.wait_area("town"), "travelled to town")
		check(absf(bot.world.player.position.x - bot.world.area.tile_x_pos(6.0)) < 8.0, "arrived at the town gate node")
	else:
		check(false, "the town gate node was registered on the way (checkpoint at x4)")
		check(await bot.walk_to(bot.tile_x(3)), "back across the forecourt")
		check(await bot.use_id("to_town"), "forecourt exit")
		check(await bot.wait_area("town"), "back in town from the tower")
	check(not bot.world.area.npcs.has("NPC_CHE") or _npc_loc("NPC_CHE") == "TOWN_BELL_TOWER_ROAD", "A-Che is not teleported to town")
	await _epilogue()


## Route runs pick one legal plan each (two-route minimum: STABILIZE/ISOLATE).
var ending_plan := ""
## Epilogue choices per route: attend the reunion (0) or not (1); C31 answers.
var reunion_choice := 0
var c31_choices: Array = [0]
## Back in town after the rescue, Lian tells Ling herself (natural relationship
## source); expect_path = the C31 outcome these authored choices must reach.
var tell_ling := false
var expect_path := ""


## Waits with the dialogue autopilot running; false on timeout.
func _until(cond: Callable, max_frames: int = 3600) -> bool:
	for i in max_frames:
		if cond.call():
			return true
		await bot._frames(1)
	return cond.call()


func _npc_loc(npc: String) -> String:
	return String(GameState.npc(npc)["location_id"])


## To the archive and back: real area changes (time passes on the way home).
func _archive_round_trip(choices_on_return: Array) -> void:
	check(await bot.walk_to(bot.tile_x(57)), "to the archive door")
	check(await bot.use_id("to_archive"), "into the archive")
	check(await bot.wait_area("archive"), "archive")
	await bot.wait_idle()
	check(await bot.use_id("to_town", choices_on_return), "back to town")
	check(await bot.wait_area("town"), "town")
	await bot._frames(10)
	await bot.wait_idle()


## C28-C32 from real play: A-Che walks home, the reunion, C30, C31, C32.
func _epilogue() -> void:
	check(GameState.has_flag("PENDANT_8"), "C29: the pendant moment happened after the resolution")
	eq(GameState.data["event_ledger"]["applied_event_ids"].count("C29:PENDANT"), 1, "pendant once")
	check(not GameState.data["event_ledger"]["applied_event_ids"].any(func(e: String) -> bool: return e.begins_with("FIXTURE:") or e.begins_with("TEST:")),
		"no fixture or test setup event in this save: real route play only")
	if tell_ling:
		check(await bot.use_npc("NPC_LING"), "find Ling in town")
		check(GameState.has_flag("LING_KNOWS_CHE_ALIVE"), "Lian told Ling in person that A-Che is alive")
		eq(GameState.data["event_ledger"]["applied_event_ids"].count("LING:PROMISE_KEPT"), 1, "the kept promise counts once")
	await _archive_round_trip([reunion_choice])
	check(GameState.has_flag("CHE_ARRIVED_TOWN"), "A-Che arrived in town by the tower road")
	# No more area changes: they walk to the square, the reunion follows arrival.
	check(await _until(func() -> bool: return GameState.has_flag("EV_CHE_REUNION")), "C28 reunion once both had arrived")
	await bot.wait_idle()
	check(GameState.has_flag("C28_ATTENDED") == (reunion_choice == 0), "attended as chosen")
	check(GameState.npc("NPC_LING")["memory_event_ids"].has("C28:REUNION"), "Ling remembers the reunion")
	for i in 3:
		if GameState.has_flag("C30_DONE"):
			break
		check(await bot.walk_to(bot.tile_x(53)), "to the library")
		check(await bot.use_npc("NPC_QI"), "talk to Qi")
	check(GameState.has_flag("C30_DONE"), "C30 last public record")
	# Her handover and her walk to the gate happen in real time, in front of Lian.
	check(await _until(func() -> bool: return GameState.has_flag("LING_RECORDS_HANDED")), "Ling handed the records to Qi")
	check(await _until(func() -> bool: return _npc_loc("NPC_LING") == "TOWN_GATE" and not ProposalValidator.en_route(GameState.data, "NPC_LING")),
		"Ling walked to the town gate after her work")
	bot.choices = c31_choices.duplicate()
	check(await bot.walk_to(bot.tile_x(6)), "to the town gate bridge")
	await bot.wait_idle()
	check(GameState.has_flag("PROMISE_9") and GameState.has_flag("FREE_EXPLORE_10"), "C31 promise and C32 free exploration")
	var path := ""
	for k in ["P", "R", "I_ACCEPT", "I_DECLINE", "N"]:
		if GameState.has_flag("PROMISE_PATH_" + k):
			path = k
	check(path != "", "one C31 path")
	if expect_path != "":
		eq(path, expect_path, "C31 path reached by these authored choices")
	print("  [epilogue] reunion=%s path=%s companion=%s trust_ling=%d" % ["attended" if reunion_choice == 0 else "skipped", path,
		GameState.has_flag("COMPANION_JOINED"), int(GameState.npc("NPC_LING")["trust_hidden"])])
	if GameState.has_flag("COMPANION_JOINED"):
		await _archive_round_trip([])
		check(bot.world.area.npcs.has("NPC_LING") and absf(bot.world.area.npcs["NPC_LING"].position.x - bot.world.player.position.x) < 140.0,
			"the companion came along to the archive and back")
	check(bot.world.player.control_enabled, "full control in free exploration")


## C27 at the console, the plan's real steps, the single resolution commit.
func _resolve(plan: String) -> void:
	var W := load("res://scenes/world/world.gd")
	check(W.plan_missing(plan).is_empty(), plan + " is available on this route")
	check(await bot.use_id("core_console", [W.PLANS.find(plan), 0]), "C27: adopt " + plan)
	eq(W.current_plan(), plan, "plan recorded")
	check(not GameState.has_flag("RESOLUTION_7"), "choosing is not resolving")
	match plan:
		"STABILIZE":
			check(await bot.use_id("prot_line_a", [1]), "line A to notch 2")
			check(await bot.use_id("prot_line_b", [2]), "line B to notch 3")
		"ISOLATE":
			check(await bot.use_id("relay_bridge"), "pull the relay bridge")
			check(await bot.use_id("isolation_bolt"), "lock the isolation bolt")
	check(await bot.wait_area("tower_core"), "the chamber shows the outcome")
	await bot.wait_idle()
	check(GameState.has_flag("RESOLUTION_" + plan) and GameState.has_flag("RESOLUTION_7"), plan + " resolution committed")
	eq(GameState.data["event_ledger"]["applied_event_ids"].count("E:RESOLUTION"), 1, "one resolution")
	check(bool(GameState.data["world"]["fast_travel_unlocked"]), "travel still unlocked after " + plan)
	check(not bot.world.area.interactables.has("relay_bridge"), "the stations are gone after the resolution")


## C25-C26: through the core door, the console, the Warden. A defeat retries
## from the final checkpoint (counted in deaths); victory must unlock travel.
func _core_fight() -> void:
	check(await bot.use_id("core_door"), "core door")
	check(await bot.wait_area("tower_core"), "into the core chamber")
	eq(GameState.data["world"]["last_respawn"], "CP_TOWER_CORE", "final checkpoint")
	check(not bool(GameState.data["world"]["fast_travel_unlocked"]), "travel locked before the fight")
	var won := false
	for attempt in 3:
		check(await bot.use_id("core_console", [0]), "C25 console (attempt %d)" % (attempt + 1))
		check(GameState.has_flag("BOSS_ENCOUNTER_STARTED"), "encounter started")
		won = await bot.fight_warden(bot.world.boss)
		if won:
			break
		check(await bot.wait_area("tower_core"), "back at the final checkpoint after a defeat")
		await bot.wait_idle()
	check(won, GameState.data["player"]["class_id"] + " defeats the Warden")
	await bot.wait_idle()
	await _resolve(ending_plan if ending_plan != "" else ("STABILIZE" if GameState.data["player"]["class_id"] == "WARRIOR" else "ISOLATE"))
	await bot.wait_idle()
	var w: Dictionary = GameState.data["world"]
	check(bool(w["boss_defeated"]) and bool(w["fast_travel_unlocked"]) and GameState.has_flag("WARDEN_6"), "victory: Boss + travel in one commit")
	eq(GameState.data["event_ledger"]["applied_event_ids"].count("C26:WARDEN_DEFEATED"), 1, "victory once")
	check(await bot.use_id("to_bay"), "back to the bay")
	check(await bot.wait_area("tower_inner"), "out of the core chamber")


## C22 watch room -> E_T; C23 bay (breaker, two gates, door); C24 rescue.
## wrong_tune: tune to the main beat first. wrong_gate: pull a gate with the
## auxiliary load still on (safety reset) before doing it right.
func _tower_interior(wrong_tune: bool, wrong_gate: bool) -> void:
	check(not GameState.has_flag("E_T_VERIFIED"), "no E_T on entering")
	check(await bot.use_id("stair_grate"), "stair grate")
	check(not GameState.has_flag("C22_STAIR_OPEN"), "the grate is locked before decoding")
	check(await bot.use_id("receiver"), "receiver before reading the records")
	check(not GameState.has_flag("E_T_VERIFIED"), "no E_T without the timing records")
	check(await bot.use_id("timing_record_a"), "timing record A")
	check(await bot.use_id("timing_record_b"), "timing record B")
	if wrong_tune:
		check(await bot.use_id("receiver", [0]), "tune to the 12 s main beat")
		check(not GameState.has_flag("E_T_VERIFIED"), "the main beat is not the signal")
	check(await bot.use_id("receiver", [1]), "tune to the 20 s second layer")
	check(GameState.has_flag("E_T_VERIFIED") and GameState.has_flag("C22_STAIR_OPEN"), "E_T verified by decoding; grate unlocked")
	eq(GameState.data["event_ledger"]["applied_event_ids"].count("C22:E_T"), 1, "E_T committed once")
	check(not GameState.has_flag("ARCHE_ALIVE_CONFIRMED") and not GameState.has_flag("RESCUE_5"), "E_T does not confirm A-Che is alive (NAR-04)")
	check(GameState.has_flag("GATHER_3"), "E_T does not disturb the route evidence")
	check(await bot.walk_to(bot.tile_x(46)), "down the stairs into the bay")
	await bot.wait_idle()
	check(GameState.has_flag("C23_STARTED"), "C23: knocking and the voice behind the door")
	check(not GameState.has_flag("RESCUE_5") and not GameState.has_flag("ARCHE_ALIVE_CONFIRMED"), "a voice is not yet a rescue")
	if wrong_gate:
		check(await bot.use_id("gate_lower"), "pull the lower gate with the load still on")
		check(GameState.has_flag("C23_RESET_SEEN") and not GameState.has_flag("C23_GATE_LOWER"), "safety reset: gate back")
		check(GameState.has_flag("E_T_VERIFIED") and not GameState.has_flag("RESCUE_DOOR_OPEN"), "evidence kept, door shut, nobody hurt")
	check(await bot.use_id("safety_door"), "read the safety door plate")
	check(await bot.use_id("aux_breaker"), "cut the auxiliary load")
	check(await bot.use_id("gate_lower"), "lower gate")
	check(not GameState.has_flag("RESCUE_DOOR_OPEN"), "one gate is not enough")
	check(await bot.bay_climb_upper_gate(), "up the platforms to the upper gate")
	check(await bot.use_id("gate_upper"), "upper gate")
	check(GameState.has_flag("RESCUE_DOOR_OPEN"), "both gates: the door opens")
	check(not GameState.has_flag("RESCUE_5"), "door open, rescue not yet committed")
	check(await bot.bay_leave_platform(), "down from the platform")
	check(await bot.walk_to(bot.tile_x(72)), "through the open door")
	await bot.wait_idle()
	check(GameState.has_flag("RESCUE_5") and GameState.has_flag("ARCHE_ALIVE_CONFIRMED") and GameState.has_flag("TOWER_MAINTENANCE_LOG"), "C24 committed")
	eq(GameState.data["event_ledger"]["applied_event_ids"].count("C24:RESCUE"), 1, "rescue committed once")
	check(bool(GameState.npc("NPC_CHE")["met"]), "A-Che met")
	for c in ["CLAIM_CHE_ALIVE", "CLAIM_MAINTENANCE_LOG_PLANS", "CLAIM_GUARDIAN_MISIDENTIFIES"]:
		check(GameState.npc("NPC_CHE")["known_claims"].has(c), "A-Che knows " + c)
	check(not GameState.npc("NPC_CHE")["known_claims"].has("CLAIM_TOWER_PROTECTIVE_PURPOSE"), "A-Che does not know the wider network origin")
	eq(GameState.npc("NPC_CHE")["location_id"], "TOWER_WATCH_ROOM", "A-Che moved to a reachable safe place")
	check(bot.world.area.npcs.has("NPC_CHE"), "A-Che's body is in the tower")
	var che: Npc = bot.world.area.npcs["NPC_CHE"]
	check(che.position.x > bot.tile_x(60), "he starts at the bay (no teleport)")
	check(not bool(GameState.data["world"]["fast_travel_unlocked"]), "travel still locked before the Boss")
	for h in ["NOTE_C22", "NOTE_C23", "NOTE_C24"]:
		check(GameState.data["world"]["journal_hints"].has(h), "journal note " + h)
	check(not GameState.has_flag("BOSS_ENCOUNTER_STARTED"), "no Boss flag invented")
	var x0 := che.position.x
	await bot._frames(90)
	check(che.position.x < x0 - 40.0, "A-Che is visibly walking toward the watch room")
	await _core_fight()
	che = bot.world.area.npcs.get("NPC_CHE")
	check(che != null, "A-Che is still in the tower after the fight")
	check(await bot.walk_to(bot.tile_x(20)), "back up to the watch room")
	var target: float = bot.world.area.location_x("NPC_CHE", "TOWER_WATCH_ROOM")
	for i in 60 * 60:
		if absf(che.position.x - target) < 4.0:
			break
		await bot._frames(1)
	check(absf(che.position.x - target) < 4.0, "A-Che walked to the watch room")
	check(await bot.use_npc("NPC_CHE"), "talk to A-Che: Lian tells him in person")
	check(GameState.has_flag("END_HEARD_NPC_CHE"), "A-Che hears the outcome from Lian, in person")
	var rev := GameState.story_revision()
	check(await bot.use_npc("NPC_CHE"), "talk to A-Che again")
	eq(GameState.story_revision(), rev, "a second talk commits nothing")
	check(await bot.use_id("to_forecourt"), "out through the hatch")


## True if the tower road already switched the area (world is reloading).
func _reloading_to_tower() -> bool:
	return bot._reloading or String(GameState.data["player"]["area"]) == "tower"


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
	reunion_choice = 0
	c31_choices = [0, 1]  # invite; keep the optional tender line unsaid
	tell_ling = true
	expect_path = "P"
	await _tower([0, 0], true)  # S04 via the pre-tower fallback, honest answer; mistunes first
	check(GameState.has_flag("LING_LIBRARY_NIGHT"), "S04 attended via the fallback")
	await _save_reload(["E_M", "E_F", "E_T"])
	_report("WARRIOR mine->forest", t0)
	await _end_run()


## Mage: Forest -> Mine (public cabinet, side shaft, no Yan).
func test_route_mage_forest_then_mine() -> void:
	await _new_run(false)
	var t0 := bot.frames
	await _town_intro("MAGE", false)
	await _forest(false, "high")
	check(not GameState.has_flag("GATHER_3"), "one route does not qualify for the tower")
	await _s04_library([0, 2])
	await _mine("side_shaft", false)
	check(GameState.has_flag("GATHER_3"), "E_F + E_M -> GATHER_3")
	reunion_choice = 1
	c31_choices = [1, 1]  # goodbye; decline if she proposes
	tell_ling = true
	expect_path = "N"
	await _tower([], false, true)
	await _save_reload(["E_F", "E_M", "E_T"])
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


## Warrior: Forest -> S04 (honest) -> Archive with Qi -> Gu confesses -> tower.
func test_route_warrior_forest_then_archive() -> void:
	await _new_run(false)
	Settings.values["ai_enabled"] = false  # AI off, normal starting trust: the natural companion route
	var t0 := bot.frames
	await _town_intro("WARRIOR", false)
	await _forest(false, "bridge")
	await _s04_library([0, 0])
	await _archive(true)
	check(GameState.has_flag("GATHER_3") and GameState.has_flag("C20_LINKED"), "E_F + E_S -> GATHER_3 and C20")
	await _gu([0, 0], true)
	check(GameState.has_flag("S03_DONE") and GameState.has_flag("S03_PUBLIC_NOTICE"), "S03 played with both present")
	reunion_choice = 0
	c31_choices = [0, 0]  # invite; take the tender line (honest S04 answer: shared context)
	tell_ling = true
	expect_path = "P"
	await _tower([])
	check(not bool(Settings.values["ai_enabled"]) and GameState.has_flag("COMPANION_JOINED"), "AI off: Ling chose to come along")
	eq(int(GameState.npc("NPC_LING")["trust_hidden"]), 55, "trust 40 + S04 3 + kept promise 6 + reunion 6, nothing injected")
	await _save_reload(["E_F", "E_S", "E_T"])
	_report("WARRIOR forest->archive", t0)
	await _end_run()


## Mage: Archive first (Qi present) -> Gu calm -> S04 declined -> Forest -> fallback accepted.
func test_route_mage_archive_then_forest() -> void:
	await _new_run(false)
	var t0 := bot.frames
	await _town_intro("MAGE", false)
	await _archive(true)
	check(not GameState.has_flag("GATHER_3"), "one route does not qualify for the tower")
	await _gu([1, 0], true)
	check(GameState.has_flag("S03_PRIVATE_FIRST"), "S03: private talk first")
	await _s04_library([1])
	check(await bot.use_id("library_door"), "library after declining")
	check(not GameState.has_flag("LING_LIBRARY_NIGHT"), "declined invitation is not re-offered at the library")
	await _forest(false, "high")
	reunion_choice = 0
	c31_choices = [1, 0, 1]  # goodbye; she proposes, accept; tender line left unsaid
	tell_ling = true
	expect_path = "I_ACCEPT"
	await _tower([0, 1], true, true)
	check(GameState.has_flag("LING_LIBRARY_NIGHT"), "fallback offer accepted")
	await _save_reload(["E_S", "E_F", "E_T"])
	_report("MAGE archive->forest", t0)
	await _end_run()


## Low trust, AI off, quest tracker off: Mine (cabinet, lift) -> Archive without
## Qi -> Gu refuses -> public route map -> tower without Ling; S04 fallback declined.
func test_route_mine_then_archive_low_trust_ai_off() -> void:
	await _new_run(true)
	Settings.values["quest_tracker"] = false
	bot.world.hud.refresh()
	var t0 := bot.frames
	await _town_intro("WARRIOR", true)
	check(not bot.world.hud._quest.visible, "quest tracker hidden")
	await _mine("lift", false)
	await _archive(false)
	await _gu([2, 0], false)
	check(GameState.has_flag("C20_LINKED"), "C20 linkage without Qi (public map)")
	ending_plan = "ISOLATE"
	reunion_choice = 1
	c31_choices = [0]  # invite at low trust
	tell_ling = false
	expect_path = "R"
	await _tower([1], false, true)
	ending_plan = ""
	check(not GameState.has_flag("LING_LIBRARY_NIGHT") and GameState.has_flag("S04_FALLBACK_DECLINED"), "S04 skipped; tower still reached")
	check(GameState.has_flag("RESCUE_5"), "rescue with low trust, AI off, no Qi, Gu refusing")
	await _save_reload(["E_M", "E_S", "E_T"])
	_report("WARRIOR mine->archive low-trust/AI-off/tracker-off", t0)
	await _end_run()


## Mage: Archive -> Gu accused (refuses) -> Mine (side shaft, Yan) -> tower; S04 skipped twice.
func test_route_mage_archive_then_mine_gu_refuses() -> void:
	await _new_run(false)
	var t0 := bot.frames
	await _town_intro("MAGE", false)
	await _archive(true)
	await _gu([2, 1], false)
	await _s04_library([1])
	await _mine("side_shaft", true)
	reunion_choice = 0
	c31_choices = [0]
	tell_ling = true
	expect_path = "R"  # no rainy night: 52 < 70, she chooses to stay
	await _tower([1])
	check(not GameState.has_flag("LING_LIBRARY_NIGHT"), "S04 never forced")
	check(GameState.has_flag("TOWER_FORECOURT_REACHED"), "tower reached without the night or a confession")
	check(GameState.has_flag("RESCUE_5"), "rescue without the night or a confession")
	await _save_reload(["E_S", "E_M", "E_T"])
	_report("MAGE archive->mine Gu refuses", t0)
	await _end_run()
