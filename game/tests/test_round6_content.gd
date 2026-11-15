extends TestCase
## C22-C24 rules: old saves continue into the tower interior, the bay puzzle
## and the rescue survive save/reload, the rescue cannot be committed before
## the door opens, A-Che is never teleported, and Ling only hears the news when
## she is legitimately at the forecourt. Route proof is in test_playthrough.gd;
## state here is set up by labelled commits only where a rule is tested.

const OLD_FORECOURT := "res://tests/fixtures/save_tower_forecourt_d6b262d.json"

var bot: PlaythroughBot


func _stop() -> void:
	if bot != null and is_instance_valid(bot.world):
		bot.world.queue_free()
	if bot != null:
		bot.queue_free()
	SaveManager.delete_all()
	Settings.values["ai_enabled"] = true
	await get_tree().process_frame


## Interior-ready state: two route classes linked, forecourt reached.
func _tower_state(area_id: String, spawn: String) -> void:
	SaveManager.delete_all()
	GameState.new_game()
	Settings.values["gateway_url"] = "http://127.0.0.1:9"
	var ops: Array = []
	for f in ["MEET_LING", "ARRIVAL_NOTICE_SEEN", "C01_STALL_SEEN", "QUEST_INVESTIGATIONS_OPEN", "CLASS_2", "FIRST_BELL_ANOMALY",
			"C20_LINKED", "TOWER_ACCESS_READY", "TOWER_FORECOURT_REACHED", "TOWER_INNER_PATH_FOUND", "S04_INVITED", "S04_FALLBACK_OFFERED"]:
		ops.append({"op": "set_flag", "key": f})
	ops.append({"op": "set_player", "key": "class_id", "value": "MAGE"})
	ops.append({"op": "meet_npc", "npc": "NPC_LING"})
	GameState.commit("SETUP", ops, "story", false)
	for e in ["E_F", "E_M"]:
		GameState.commit("TEST:" + e, [{"op": "add_evidence", "id": e, "source": "test setup"}], "story", false)
	GameState.data["player"]["area"] = area_id
	GameState.data["player"]["position"] = []
	GameState.data["player"]["spawn_tag"] = spawn
	bot = PlaythroughBot.new()
	add_child(bot)
	await bot.start_world()
	await bot.wait_idle()


func _reload() -> void:
	check(SaveManager.save_game("test"), "save")
	GameState.new_game()
	check(SaveManager.load_game()["ok"], "reload")
	await bot.start_world()
	await bot.wait_idle()


func _wall_solid(col: int) -> bool:
	return bot.world.area.rows[12][col] == "#"


# --- Old saves ---------------------------------------------------------------------

func test_d6b262d_forecourt_save_continues_into_the_interior() -> void:
	var d := SaveCodec.decode(FileAccess.open(OLD_FORECOURT, FileAccess.READ).get_as_text())
	check(d["ok"], "the d6b262d forecourt save (exported by that Web build) decodes: " + String(d["error"]))
	GameState.load_state(d["state"])
	eq(String(GameState.npc("NPC_CHE")["location_id"]), "TOWER_MAINTENANCE_BAY", "A-Che's stored location is still valid")
	check(not GameState.has_flag("E_T_VERIFIED") and not GameState.has_flag("RESCUE_5"), "nothing invented on load")
	bot = PlaythroughBot.new()
	add_child(bot)
	await bot.start_world()
	await bot.wait_idle()
	eq(String(bot.world.area.def["id"]), "tower", "resumes on the forecourt")
	check(await bot.tower_climb_scaffold(), "climb the scaffold")
	check(await bot.use_id("maint_hatch"), "hatch")
	check(await bot.wait_area("tower_inner"), "the old save reaches the new interior")
	check(not bot.world.area.npcs.has("NPC_CHE"), "A-Che is not visible before the rescue")
	check(_wall_solid(22) and _wall_solid(70), "grate and bay door closed")
	await _stop()


# --- Save / reload inside the puzzle --------------------------------------------------

func test_c23_progress_and_open_door_survive_reload() -> void:
	await _tower_state("tower_inner", "from_forecourt")
	GameState.commit("TEST:E_T", [{"op": "add_evidence", "id": "E_T", "source": "test setup"},
		{"op": "set_flag", "key": "C22_DECODED"}, {"op": "set_flag", "key": "C22_STAIR_OPEN"}], "story", false)
	await bot.start_world()
	await bot.wait_idle()
	check(not _wall_solid(22), "grate open on load after E_T")
	check(await bot.walk_to(bot.tile_x(46)), "to the bay")
	await bot.wait_idle()
	check(GameState.has_flag("C23_STARTED"), "C23 scene")
	check(await bot.use_id("aux_breaker"), "breaker")
	check(await bot.use_id("gate_lower"), "lower gate")
	await _reload()
	check(GameState.has_flag("C23_AUX_OFF") and GameState.has_flag("C23_GATE_LOWER"), "breaker and lower gate kept")
	check(not GameState.has_flag("RESCUE_DOOR_OPEN") and _wall_solid(70), "door still shut after reload")
	check(await bot.walk_to(bot.tile_x(50)), "back into the bay")
	check(await bot.bay_climb_upper_gate(), "platforms")
	check(await bot.use_id("gate_upper"), "upper gate")
	check(GameState.has_flag("RESCUE_DOOR_OPEN") and not _wall_solid(70), "door opens")
	check(not GameState.has_flag("RESCUE_5"), "not rescued yet")
	await _reload()
	check(not _wall_solid(70), "the open door stays open after reload")
	check(await bot.walk_to(bot.tile_x(72)), "through the door after reload")
	await bot.wait_idle()
	check(GameState.has_flag("RESCUE_5"), "C24 after reload")
	eq(GameState.data["event_ledger"]["applied_event_ids"].count("C24:RESCUE"), 1, "once")
	await _reload()
	check(bot.world.area.npcs.has("NPC_CHE"), "A-Che in the tower after reload")
	var n: Npc = bot.world.area.npcs["NPC_CHE"]
	check(absf(n.position.x - bot.world.area.location_x("NPC_CHE", "TOWER_WATCH_ROOM")) < 4.0, "he is at the watch room")
	await _stop()


## Pulling a gate with the load on resets the gates every time; evidence stays.
func test_c23_wrong_order_resets_and_can_retry() -> void:
	await _tower_state("tower_inner", "from_forecourt")
	GameState.commit("TEST:E_T", [{"op": "add_evidence", "id": "E_T", "source": "test setup"},
		{"op": "set_flag", "key": "C22_STAIR_OPEN"}, {"op": "set_flag", "key": "C23_STARTED"}], "story", false)
	await bot.start_world()
	await bot.wait_idle()
	for i in 2:
		check(await bot.use_id("gate_lower"), "wrong order %d" % i)
		check(not GameState.has_flag("C23_GATE_LOWER") and GameState.has_flag("C23_RESET_SEEN"), "reset %d" % i)
	eq(GameState.data["world"]["evidence_ids"], ["E_F", "E_M", "E_T"], "no evidence lost")
	check(await bot.use_id("aux_breaker"), "breaker")
	check(await bot.use_id("gate_lower"), "now the gate holds")
	check(GameState.has_flag("C23_GATE_LOWER"), "lower gate open")
	await _stop()


# --- Gating -------------------------------------------------------------------------

func test_rescue_needs_the_open_door_and_e_t_needs_the_receiver() -> void:
	await _tower_state("tower_inner", "from_forecourt")
	bot.world._h_c24_rescue({})
	await bot._frames(5)
	check(not GameState.has_flag("RESCUE_5"), "no rescue while the door is shut")
	bot.world._h_c23_enter({})
	await bot._frames(5)
	check(not GameState.has_flag("C23_STARTED"), "no C23 scene without E_T")
	check(not await bot.walk_to(bot.tile_x(30), 10.0, 600), "the locked grate blocks the stairs")
	check(not GameState.has_flag("E_T_VERIFIED"), "walking around grants nothing")
	var rev := GameState.story_revision()
	check(await bot.use_id("stair_grate"), "grate")
	eq(GameState.story_revision(), rev, "examining the grate commits nothing")
	await _stop()


# --- Ling at the forecourt ---------------------------------------------------------------

func _rescued() -> void:
	GameState.commit("TEST:RESCUED", [{"op": "add_evidence", "id": "E_T", "source": "test setup"},
		{"op": "milestone", "id": "RESCUE_5"}, {"op": "set_flag", "key": "ARCHE_ALIVE_CONFIRMED"},
		{"op": "npc_location", "npc": "NPC_CHE", "location": "TOWER_WATCH_ROOM"}], "story", false)
	GameState.data["player"]["position"] = []
	GameState.data["player"]["spawn_tag"] = "from_inner"  # coming back out of the hatch


func test_ling_hears_the_news_only_when_really_at_the_forecourt() -> void:
	await _tower_state("tower", "from_inner")
	_rescued()
	# Her own plan brought her here (rule test: the location is set directly).
	GameState.commit("TEST:LING_FORECOURT", [{"op": "npc_location", "npc": "NPC_LING", "location": "TOWER_FORECOURT"}], "story", false)
	await bot.start_world()
	await bot.wait_idle()
	check(bot.world.area.npcs.has("NPC_LING"), "Ling's body is on the forecourt")
	check(await bot.walk_to(bot.tile_x(17)), "walk toward her")
	await bot.wait_idle()
	check(GameState.has_flag("LING_KNOWS_CHE_ALIVE"), "she hears it from Lian")
	var rc: Array = GameState.npc("NPC_LING")["received_claims"].filter(func(c: Dictionary) -> bool: return c["claim"] == "CLAIM_CHE_ALIVE")
	eq(rc.size(), 1, "one sourced report")
	if rc.size() == 1:
		eq(rc[0]["claim_type"], "reported_claim", "a report from Lian, not a fact Ling saw")
		eq(rc[0]["origin"], "NPC_CHE")
	check(not GameState.npc("NPC_LING")["known_claims"].has("CLAIM_CHE_ALIVE"), "not promoted to fact")
	eq(String(GameState.npc("NPC_LING")["location_id"]), "TOWER_FORECOURT", "she waits where she is (no teleport)")
	check(await bot.walk_to(bot.tile_x(5)), "walk on")
	eq(GameState.data["event_ledger"]["applied_event_ids"].count("C24:LING_RECEIVES"), 1, "once")
	await _stop()


func test_no_reception_scene_when_ling_is_in_town() -> void:
	await _tower_state("tower", "from_inner")
	_rescued()
	await bot.start_world()
	await bot.wait_idle()
	check(not bot.world.area.npcs.has("NPC_LING"), "Ling is in town by her state")
	check(await bot.walk_to(bot.tile_x(5)), "cross the forecourt")
	check(not GameState.has_flag("LING_KNOWS_CHE_ALIVE"), "nobody tells her by magic")
	check(not GameState.npc("NPC_LING")["received_claims"].any(func(c: Dictionary) -> bool: return c["claim"] == "CLAIM_CHE_ALIVE"), "no claim invented")
	await _stop()


func test_tower_inner_save_round_trips_and_che_moves_are_validated() -> void:
	GameState.new_game()
	GameState.data["player"]["area"] = "tower_inner"
	GameState.data["player"]["location_id"] = "TOWER_WATCH_ROOM"
	GameState.data["player"]["position"] = [200, 448]
	var d := SaveCodec.decode(SaveCodec.encode(GameState.data))
	check(d["ok"], "a save inside the tower validates: " + String(d["error"]))
	check(not StateOps.npc_available(GameState.data, "NPC_CHE"), "A-Che unavailable before RESCUE_5")
	GameState.commit("TEST:R5", [{"op": "milestone", "id": "RESCUE_5"}], "story", false)
	check(StateOps.npc_available(GameState.data, "NPC_CHE"), "available after the rescue")
	check(not bool(WorldRegistry.location("TOWER_MAINTENANCE_BAY")["npc_reachable"]), "nobody can be sent into the bay")
	check(WorldRegistry.npc("NPC_CHE")["allowed_locations"].has("TOWER_WATCH_ROOM"), "the watch room is a legal place for him")
