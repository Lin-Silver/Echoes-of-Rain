extends TestCase
## Round 23 (user requests 2026-11-20): the world joins up (mine head dug into
## the town with the portal at the bottom, the east village gate to the
## forest, the bell tower at the forest's far end), "go to ...?" banners at
## the ways on, and the guide: a glowing trail on the ground toward the
## objective, the objective marker over a person, and the map star.

var bot: PlaythroughBot


func _start(flags: Array = [], area := "town", spawn := "") -> void:
	SaveManager.delete_all()
	GameState.new_game()
	Settings.values["gateway_url"] = "http://127.0.0.1:9"
	var ops: Array = [{"op": "set_flag", "key": "C01_STALL_SEEN"}, {"op": "set_flag", "key": "ARRIVAL_NOTICE_SEEN"}]
	for f in flags:
		ops.append({"op": "set_flag", "key": f})
	if flags.has("MEET_LING"):
		ops.append({"op": "meet_npc", "npc": "NPC_LING"})
	if flags.has("CLASS_2"):
		ops.append({"op": "set_player", "key": "class_id", "value": "WARRIOR"})
	GameState.commit("R23:SETUP", ops, "story", false)
	GameState.data["player"]["area"] = area
	GameState.data["player"]["spawn_tag"] = spawn
	bot = PlaythroughBot.new()
	add_child(bot)
	await bot.start_world()
	await bot.wait_idle()


func _stop() -> void:
	if is_instance_valid(bot.world):
		bot.world.queue_free()
	bot.queue_free()
	await get_tree().process_frame


const OPEN := ["MEET_LING", "QUEST_INVESTIGATIONS_OPEN", "CLASS_2", "FIRST_BELL_ANOMALY"]


## --- Objective rules (pure) -------------------------------------------------------

func test_objective_follows_the_story() -> void:
	GameState.new_game()
	var s := GameState.data
	s["player"]["area"] = "town"
	eq(GuideRules.objective(s), {"area": "town", "npc": "NPC_LING"}, "first: the girl at the notice board")
	s["world"]["flags"]["MEET_LING"] = true
	eq(GuideRules.objective(s), {"area": "town", "anchor": "library"}, "then the library with Ling")
	s["world"]["flags"]["QUEST_INVESTIGATIONS_OPEN"] = true
	eq(GuideRules.objective(s), {"area": "town", "id": "supply_crate"}, "then Yan's crate")
	s["world"]["flags"]["CLASS_2"] = true
	s["player"]["position"] = [100 * 32, 448]
	eq(GuideRules.objective(s), {"area": "mine"}, "in town by the mine head: the nearest open site")
	s["player"]["position"] = [50 * 32, 448]
	eq(GuideRules.objective(s), {"area": "archive"}, "by the library: the archive")
	s["player"]["area"] = "forest"
	eq(GuideRules.objective(s), {"area": "forest", "id": "contact_1"}, "in the forest: the first contact (R24 play)")
	s["world"]["flags"]["F03_CONTACT_1"] = true
	s["world"]["flags"]["F03_CONTACT_3"] = true
	eq(GuideRules.objective(s), {"area": "forest", "id": "contact_2"}, "then the one still unread")
	s["world"]["flags"]["F03_CONTACT_2"] = true
	eq(GuideRules.objective(s), {"area": "forest", "id": "collector_panel"}, "all three read: the collector panel")
	s["world"]["flags"]["E_F_VERIFIED"] = true
	eq(GuideRules.objective(s), {"area": "town"}, "forest done: back to town")
	s["world"]["flags"]["GATHER_3"] = true
	eq(GuideRules.objective(s), {"area": "tower"}, "two kinds: the tower")
	s["world"]["flags"]["C20_LINKED"] = true
	s["world"]["flags"]["TOWER_ACCESS_READY"] = true
	eq(GuideRules.objective(s), {"area": "tower", "id": "maint_hatch"}, "the forecourt hatch")
	s["world"]["flags"]["C22_ENTERED"] = true
	eq(GuideRules.objective(s), {"area": "tower_inner", "id": "receiver"}, "the receiver")
	s["world"]["flags"]["RESCUE_5"] = true
	eq(GuideRules.objective(s), {"area": "tower_core", "tile": 23}, "after the rescue: the core")
	s["world"]["flags"]["BOSS_DEFEATED"] = true
	eq(GuideRules.objective(s), {"area": "tower_core", "id": "core_console"}, "the console")
	s["world"]["flags"]["RESOLUTION_7"] = true
	s["world"]["flags"]["FREE_EXPLORE_10"] = true
	eq(GuideRules.objective(s), {}, "free exploration: nothing to point at")


## --- The world joins up -----------------------------------------------------------

func test_mine_head_gate_and_tower_road() -> void:
	await _start(OPEN)
	var a: GameArea = bot.world.area
	eq(int(a.ground_y_at(a.tile_x_pos(97))), 19 * 32, "the dig goes down five tiles")
	eq(int(a.npc_ground_y_at(a.tile_x_pos(97))), 14 * 32, "NPCs cross it on the trestle")
	var portal: Node2D = a.interactables["to_mine"]
	eq(int(portal.position.y), 19 * 32, "the mine portal stands at the bottom of the dig")
	eq(int(a.interactables["to_forest"].position.x), int(a.tile_x_pos(119)), "the east gate is at the town's right end")
	check(a.has_node("Struct_mine_portal") and a.has_node("Struct_village_gate") and a.has_node("Struct_trestle"), "built pieces drawn")
	check(not a.interactables.has("tower_road"), "no tower road in town any more")
	eq(NpcRoutes.path("town", "tower"), ["forest", "tower"], "the tower lies past the forest")
	# On foot: down the steps, past the portal, up the far side to the gate.
	bot.world.player.position = Vector2(a.tile_x_pos(82), a.ground_y_at(a.tile_x_pos(82)) - 1)
	await bot._frames(3)
	check(await bot.walk_to(a.tile_x_pos(97)), "walked down into the dig")
	check(bot.world.player.position.y > 18 * 32, "at the bottom (y=%.0f)" % bot.world.player.position.y)
	check(await bot.walk_to(a.tile_x_pos(116)), "and up the other side to the gate")
	check(absf(bot.world.player.position.y - 14 * 32) < 4.0, "back on the street")
	# The banner over the gate fades in near it, and out away from it.
	await bot._frames(30)
	var banner: Label = a.interactables["to_forest"].get_node("AskBanner")
	check(banner.visible and banner.modulate.a > 0.9, "'Go to the Sunken Forest?' shows by the gate")
	eq(banner.text, "EXIT_TO_FOREST_ASK", "its text")
	check(await bot.walk_to(a.tile_x_pos(100)), "walk away")
	await bot._frames(30)
	check(not banner.visible, "gone away from the gate")
	await _stop()


func test_forest_far_end_holds_the_tower_road() -> void:
	await _start(OPEN, "forest", "from_tower")
	var a: GameArea = bot.world.area
	check(a.interactables.has("tower_road"), "the tower road at the forest's end")
	check(absf(bot.world.player.position.x - a.tile_x_pos(146)) < 2.0, "coming back from the tower: the far end")
	check(a.has_node("Struct_tower_fence"), "the sealed fence")
	check(await bot.use_id("tower_road"), "try the road")
	await bot._frames(10)
	eq(String(GameState.data["player"]["area"]), "forest", "sealed without two kinds of evidence")
	await _stop()


## --- Guide trail and markers ----------------------------------------------------------

func test_trail_points_to_the_next_step() -> void:
	await _start(["C01_STALL_SEEN"])
	var w := bot.world
	await bot._frames(3)
	var ling: Npc = w.area.npcs.get("NPC_LING")
	check(ling != null, "Ling is in town")
	var g: Dictionary = w.guide_point()
	check(not g.is_empty() and not g["via_exit"], "the objective is here")
	check(absf(g["at"].x - ling.position.x) < 1.0, "it is Ling")
	check(ling._objective, "Ling carries the objective marker")
	var motes: Array = w.guide.motes()
	check(motes.size() >= 3, "a trail is laid (%d motes)" % motes.size())
	var dir := signf(ling.position.x - w.player.position.x)
	check(signf(motes[1].x - motes[0].x) == dir, "it runs toward her")
	for m in motes:
		check(absf(m.y - (w.area.ground_y_at(m.x) - 6.0)) < 0.5, "on the ground")
		check(absf(fmod(m.x, GuideTrail.STEP)) < 0.01, "at a fixed world place (x %.1f)" % m.x)
	check(absf(motes[-1].x - ling.position.x) <= GuideTrail.STEP, "the line runs all the way to her")
	# Like a rope: walking toward her reels it in, the motes stay where they are.
	var n0 := motes.size()
	var kept: Vector2 = motes[-1]
	check(await bot.walk_to(w.player.position.x + dir * 200.0, 6.0), "walk toward her")
	var after: Array = w.guide.motes()
	check(after.size() < n0, "shorter after walking toward her (%d -> %d)" % [n0, after.size()])
	check(after.has(kept), "the far motes did not move")
	check(await bot.walk_to(w.player.position.x - dir * 150.0, 6.0), "walk away")
	check(w.guide.motes().size() > after.size(), "longer after walking away")
	Settings.values["quest_tracker"] = false
	await bot._frames(2)
	check(not w.guide.visible, "tracker off: no trail")
	Settings.values["quest_tracker"] = true
	await _stop()


func test_trail_leads_out_toward_another_area() -> void:
	await _start(OPEN + ["E_S_VERIFIED", "E_M_VERIFIED", "S_ARCHIVE_MISSING_PAGE_FOUND"])
	var w := bot.world
	await bot._frames(3)
	var g: Dictionary = w.guide_point()
	check(g["via_exit"], "the forest is the open site: the way out")
	eq(int(g["at"].x), int(w.area.tile_x_pos(119)), "the east gate")
	await _stop()


func test_map_shows_routes_badges_and_the_goal() -> void:
	await _start(OPEN)
	var w := bot.world
	MapScreen.record_view("town", Rect2(0, 0, 3904, 736))
	w.open_map()
	await bot._frames(3)
	var m: MapScreen = w._map
	check(m.find_child("Routes", true, false) != null and m.find_child("Tab_town", true, false) != null, "route graph with the town")
	check(m.objective_area != "", "the objective's area is known to the map")
	check(m.objective_pos != Vector2.INF, "the goal star has a place")
	w.close_map()
	await _stop()
