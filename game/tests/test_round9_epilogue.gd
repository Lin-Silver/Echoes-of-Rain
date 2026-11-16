extends TestCase
## C28-C32 rules. State is set up by labelled commits (rule setup) after a
## resolution; every step after that uses the real World: area changes through
## change_area (time passes only on real travel), real triggers and NPC talks.
## The six route runs in test_playthrough.gd continue from real play.

const W := preload("res://scenes/world/world.gd")

var bot: PlaythroughBot
var _seen: Array = []


func _stop() -> void:
	if bot != null and is_instance_valid(bot.world):
		bot.world.queue_free()
	if bot != null:
		bot.queue_free()
	SaveManager.delete_all()
	Settings.values["ai_enabled"] = true
	await get_tree().process_frame


## After a saved resolution, in the core (rule setup). trust = Ling's hidden trust.
func _resolved(res: String = "STABILIZE", ling_loc: String = "TOWN_LIBRARY", trust: int = 50, flags: Array = [], evidence: Array = ["E_F", "E_S"]) -> void:
	SaveManager.delete_all()
	GameState.new_game()
	Settings.values["gateway_url"] = "http://127.0.0.1:9"
	Settings.values["ai_enabled"] = false
	var ops: Array = [{"op": "set_flag", "key": "CLASS_2"}, {"op": "set_player", "key": "class_id", "value": "WARRIOR"},
		{"op": "set_flag", "key": "MEET_LING"}, {"op": "meet_npc", "npc": "NPC_LING"}, {"op": "set_flag", "key": "ARRIVAL_NOTICE_SEEN"},
		{"op": "set_flag", "key": "C01_STALL_SEEN"}, {"op": "set_flag", "key": "QUEST_INVESTIGATIONS_OPEN"}, {"op": "set_flag", "key": "S03_DONE"},
		{"op": "set_flag", "key": "C20_LINKED"}, {"op": "set_flag", "key": "S04_INVITED"}, {"op": "set_flag", "key": "S04_DECLINED"},
		{"op": "set_flag", "key": "S04_FALLBACK_OFFERED"}, {"op": "milestone", "id": "RESCUE_5"}, {"op": "set_flag", "key": "TOWER_MAINTENANCE_LOG"},
		{"op": "npc_location", "npc": "NPC_CHE", "location": "TOWER_WATCH_ROOM"}, {"op": "npc_location", "npc": "NPC_LING", "location": ling_loc},
		{"op": "boss_victory"}, {"op": "milestone", "id": "WARDEN_6"}, {"op": "milestone", "id": "RESOLUTION_7"},
		{"op": "set_flag", "key": "RESOLUTION_" + res}, {"op": "set_flag", "key": "C27_SEEN"}]
	for f in flags:
		ops.append({"op": "set_flag", "key": f})
	check(GameState.commit("SETUP", ops, "story", false), "setup")
	for e in evidence + ["E_T"]:
		GameState.commit("TEST:" + e, [{"op": "add_evidence", "id": e, "source": "test setup"}], "story", false)
	for id in ["FT_TOWN_GATE", "FT_FOREST_ENTRANCE", "FT_TOWER_FORECOURT"]:
		GameState.commit("T:" + id, [{"op": "activate_node", "id": id, "kind": "travel"}], "story", false)
	GameState.data["npcs"]["NPC_LING"]["trust_hidden"] = trust
	GameState.data["player"]["area"] = "tower_core"
	GameState.data["player"]["position"] = []
	GameState.data["player"]["spawn_tag"] = "x:150"  # outside the pendant trigger
	bot = PlaythroughBot.new()
	bot.shot_cb = func(n: String) -> void: _seen.append(n)
	add_child(bot)
	await bot.start_world()
	await bot.wait_idle()


## A real area change (travel time passes).
func _go(area_id: String, spawn: String) -> void:
	bot.world.change_area(area_id, spawn)
	check(await bot.wait_area(area_id), "arrived in " + area_id)
	await bot._frames(5)
	await bot.wait_idle()


func _loc(npc: String) -> String:
	return String(GameState.npc(npc)["location_id"])


func _ledger(id: String) -> int:
	return GameState.data["event_ledger"]["applied_event_ids"].count(id)


## Out of the tower and into town (rule setup leaves the pendant done).
func _walk_home(attend_choice: Array) -> void:
	await _go("tower_inner", "from_core")        # rest 2
	eq(_loc("NPC_CHE"), "TOWER_WATCH_ROOM", "A-Che still resting in the watch room")
	await _go("tower", "from_inner")             # leg 1
	eq(_loc("NPC_CHE"), "TOWER_FORECOURT", "leg 1: forecourt")
	await _go("town", "x:208")                   # leg 2 (fixed-node travel)
	eq(_loc("NPC_CHE"), "TOWN_BELL_TOWER_ROAD", "leg 2: tower road")
	await _go("forest", "from_town")       # leg 3: arrival while Lian is away (they wait)
	bot.choices = attend_choice


func test_c28_journey_is_tracked_and_reload_safe() -> void:
	await _resolved()
	check(GameState.has_flag("CHE_RESTED_1"), "rest 1 after the resolution")
	eq(_loc("NPC_CHE"), "TOWER_WATCH_ROOM", "A-Che rests first")
	await _go("tower_inner", "from_core")
	await _go("tower", "from_inner")
	eq(_loc("NPC_CHE"), "TOWER_FORECOURT", "leg 1")
	check(bot.world.area.npcs.has("NPC_CHE"), "his body is on the forecourt")
	# Loading a save is not travel: nothing advances, nothing restarts.
	check(SaveManager.save_game("t"), "save")
	GameState.new_game()
	check(SaveManager.load_game()["ok"], "reload")
	await bot.start_world()
	await bot.wait_idle()
	eq(_loc("NPC_CHE"), "TOWER_FORECOURT", "a reload neither advances nor restarts the journey")
	eq(_ledger("C28:LEG:TOWER_FORECOURT"), 1, "each leg once")
	check(not GameState.has_flag("EV_CHE_REUNION"), "no reunion yet")
	await _stop()


func test_c28_attended_reunion_in_town() -> void:
	await _resolved()
	await _go("tower_inner", "from_core")
	await _go("tower", "from_inner")
	await _go("town", "x:208")
	eq(_loc("NPC_CHE"), "TOWN_BELL_TOWER_ROAD", "leg 2")
	_seen.clear()
	bot.shot_lines = {"C28-01": "c28_01", "C28-07": "c28_07"}
	bot.choices = [0]  # attend
	await _go("town", "x:1300")  # walking on through town: leg 3, Ling hears, reunion
	check(GameState.has_flag("CHE_ARRIVED_TOWN"), "arrived in town")
	eq(_loc("NPC_LING"), "TOWN_SQUARE", "Ling went to the square herself")
	check(GameState.has_flag("EV_CHE_REUNION") and GameState.has_flag("C28_ATTENDED"), "attended reunion")
	check(_seen.has("c28_01") and _seen.has("c28_07"), "the C28 scene played")
	check(GameState.npc("NPC_LING")["known_claims"].has("CLAIM_CHE_ALIVE"), "Ling saw him: a fact")
	check(GameState.npc("NPC_LING")["memory_event_ids"].has("C28:REUNION") and GameState.npc("NPC_CHE")["memory_event_ids"].has("C28:REUNION"), "both remember")
	check(not GameState.npc("NPC_QI")["memory_event_ids"].has("C28:REUNION"), "Qi was not there")
	await _go("town", "x:1300")
	eq(_ledger("C28:REUNION"), 1, "the reunion once")
	await _stop()


func test_c28_skipped_reunion_still_happens_with_a_public_record() -> void:
	await _resolved()
	await _walk_home([1])
	await _go("town", "x:1300")
	check(GameState.has_flag("EV_CHE_REUNION") and GameState.has_flag("C28_SKIPPED"), "skipped performance, real reunion")
	check(GameState.data["world"]["journal_hints"].has("NOTE_C28"), "journal note (public notice)")
	await _stop()


func test_c28_offscreen_when_lian_is_elsewhere() -> void:
	await _resolved()
	await _go("tower_inner", "from_core")
	await _go("tower", "from_inner")
	await _go("town", "x:208")
	await _go("forest", "from_town")  # A-Che arrives while Lian is in the forest
	check(not GameState.has_flag("EV_CHE_REUNION"), "they wait a little for Lian")
	await _go("forest", "x:300")
	await _go("forest", "x:400")
	check(GameState.has_flag("EV_CHE_REUNION") and GameState.has_flag("C28_SKIPPED"), "they met without Lian")
	check(not GameState.has_flag("C28_ATTENDED"), "Lian was not there")
	await _stop()


func test_c28_ling_waiting_at_the_forecourt_walks_him_home() -> void:
	await _resolved("ISOLATE", "TOWER_FORECOURT")
	await _go("tower_inner", "from_core")
	await _go("tower", "from_inner")
	eq(_loc("NPC_CHE"), "TOWER_FORECOURT", "A-Che reaches the forecourt where Ling waits")
	await _go("town", "x:208")
	check(GameState.has_flag("LING_ESCORTS_CHE"), "Ling walks back with him")
	eq(_loc("NPC_LING"), "TOWN_BELL_TOWER_ROAD", "...together on the tower road")
	bot.choices = [0]
	await _go("town", "x:1300")
	check(GameState.has_flag("EV_CHE_REUNION"), "reunion in town after arriving together")
	await _stop()


func test_c29_pendant_touch_and_not_touch() -> void:
	for touch in [true, false]:
		await _resolved()
		check(not GameState.has_flag("PENDANT_8"), "nothing yet")
		_seen.clear()
		bot.shot_lines = {"C29-04": "voice"}
		bot.choices = [0 if touch else 1]
		bot.world._h_c29_crystal({})
		await bot._frames(3)
		await bot.wait_idle()
		check(GameState.has_flag("PENDANT_8"), "PENDANT_8 (%s)" % ("touch" if touch else "no touch"))
		check(GameState.has_flag("PENDANT_TOUCHED") == touch, "the choice is recorded")
		check(_seen.has("voice"), "the unnamed voice line plays either way")
		eq(Loc.line_speaker("C29-04"), "SPK_BLURRED_VOICE", "the voice is unnamed (no character, no TTS)")
		bot.world._h_c29_near({})
		await bot._frames(3)
		eq(_ledger("C29:PENDANT"), 1, "once")
		for n in ["NPC_LING", "NPC_QI", "NPC_CHE"]:
			check(not GameState.npc(n)["memory_event_ids"].has("C29:PENDANT"), n + " did not witness the pendant")
		check(not GameState.has_flag("CHAPTER_2"), "no chapter two")
		await _stop()


func test_c29_forecourt_fallback_if_lian_left_the_core() -> void:
	await _resolved()
	GameState.data["player"]["area"] = "tower"
	GameState.data["player"]["spawn_tag"] = "from_inner"
	await bot.start_world()
	await bot.wait_idle()
	check(await bot.walk_to(bot.tile_x(50)), "walk across the forecourt")
	await bot.wait_idle()
	check(GameState.has_flag("PENDANT_8") and GameState.has_flag("PENDANT_NOT_TOUCHED"), "near-field echo on the way out")
	await _stop()


func _to_c30(res: String, flags: Array = [], evidence: Array = ["E_F", "E_S"]) -> void:
	await _resolved(res, "TOWN_LIBRARY", 50, ["PENDANT_8", "EV_CHE_REUNION", "CHE_ARRIVED_TOWN", "CHE_TAKES_WATCH"] + flags, evidence)
	GameState.commit("T:CHE", [{"op": "npc_location", "npc": "NPC_CHE", "location": "TOWN_SQUARE"}], "story", false)
	GameState.data["player"]["area"] = "town"
	GameState.data["player"]["spawn_tag"] = "x:1600"
	await bot.start_world()
	await bot.wait_idle()


func test_c30_record_and_route_aware_lines() -> void:
	await _to_c30("STABILIZE", ["RESOLUTION_STABILIZE"])
	# Qi's E01 reaction (deferred, Round 8) comes first, then the record.
	check(await bot.use_npc("NPC_QI"), "talk to Qi")
	check(GameState.has_flag("END_HEARD_NPC_QI") and not GameState.has_flag("C30_DONE"), "ending reaction first")
	check(await bot.use_npc("NPC_QI"), "talk to Qi again")
	check(GameState.has_flag("C30_DONE"), "C30 record")
	check(await bot.use_npc("NPC_YAN"), "Yan")
	check(GameState.has_flag("C30_HEARD_NPC_YAN"), "Yan's line")
	check(not GameState.has_flag("E_M_VERIFIED"), "the mine route was not done: Yan's 'not fixed' variant")
	check(await bot.use_npc("NPC_GU"), "Gu")
	check(not GameState.has_flag("GU_CONFESSION"), "Gu does not confess because of C30")
	await _stop()


func test_c30_needs_reunion_and_pendant() -> void:
	await _resolved("STABILIZE", "TOWN_LIBRARY", 50, ["END_HEARD_NPC_QI"])
	GameState.data["player"]["area"] = "town"
	GameState.data["player"]["spawn_tag"] = "x:1600"
	await bot.start_world()
	await bot.wait_idle()
	check(await bot.use_npc("NPC_QI"), "talk to Qi")
	check(not GameState.has_flag("C30_DONE"), "no last record before the reunion and the pendant")
	await _stop()


## C31: at the gate with Ling really there. choices = the player's answers.
func _c31(trust: int, night: bool, choices: Array) -> void:
	var f: Array = ["PENDANT_8", "EV_CHE_REUNION", "CHE_ARRIVED_TOWN", "CHE_TAKES_WATCH", "LING_RECORDS_HANDED", "C30_DONE",
		"END_HEARD_NPC_LING"]
	if night:
		f.append("LING_LIBRARY_NIGHT")
	await _resolved("STABILIZE", "TOWN_GATE", trust, f)
	GameState.data["player"]["area"] = "town"
	GameState.data["player"]["spawn_tag"] = "x:600"
	await bot.start_world()
	await bot.wait_idle()
	_seen.clear()
	bot.shot_lines = {"C31-H1": "tender", "C32-01": "c32"}
	bot.choices = choices
	check(await bot.walk_to(bot.tile_x(6)), "to the town gate bridge")
	await bot.wait_idle()
	check(GameState.has_flag("PROMISE_9") and GameState.has_flag("FREE_EXPLORE_10"), "PROMISE_9 and FREE_EXPLORE_10")
	check(_seen.has("c32"), "C32 page")


func test_c31_p_invite_accepted_with_tender_option() -> void:
	await _c31(80, true, [0, 0])
	check(GameState.has_flag("PROMISE_PATH_P") and GameState.has_flag("COMPANION_JOINED"), "P: both agreed")
	check(_seen.has("tender"), "tender lines offered and chosen in mutual context")
	await _stop()


func test_c31_r_invite_refused_keeps_trust() -> void:
	await _c31(30, false, [0])
	check(GameState.has_flag("PROMISE_PATH_R") and not GameState.has_flag("COMPANION_JOINED"), "R: she chooses to stay")
	eq(int(GameState.npc("NPC_LING")["trust_hidden"]), 30, "refusal does not punish trust")
	check(not _seen.has("tender"), "no tender lines after a refusal")
	await _stop()


func test_c31_i_proposal_accept_and_decline() -> void:
	await _c31(80, false, [1, 0, 1])
	check(GameState.has_flag("PROMISE_PATH_I_ACCEPT") and GameState.has_flag("COMPANION_JOINED"), "I: she proposes, Lian accepts")
	check(not _seen.has("tender"), "no tender option without the shared night")
	await _stop()
	await _c31(80, false, [1, 1])
	check(GameState.has_flag("PROMISE_PATH_I_DECLINE") and not GameState.has_flag("COMPANION_JOINED"), "I: Lian declines")
	await _stop()


func test_c31_n_neither_invites() -> void:
	await _c31(45, true, [1])
	check(GameState.has_flag("PROMISE_PATH_N") and not GameState.has_flag("COMPANION_JOINED"), "N: no invitation, no proposal")
	check(bot.world.player.control_enabled, "full control after C32")
	await _stop()


func test_c31_needs_ling_really_at_the_gate() -> void:
	await _resolved("STABILIZE", "TOWN_LIBRARY", 80, ["PENDANT_8", "EV_CHE_REUNION", "CHE_ARRIVED_TOWN"])
	GameState.commit("T:C30", [{"op": "set_flag", "key": "C30_DONE"}], "story", false)
	check(_loc("NPC_LING") != "TOWN_GATE", "Ling is not at the gate yet")
	GameState.data["player"]["area"] = "town"
	GameState.data["player"]["spawn_tag"] = ""  # loading a save: no time passes
	GameState.data["player"]["position"] = [600, 448]
	await bot.start_world()
	await bot.wait_idle()
	check(await bot.walk_to(bot.tile_x(6)), "to the gate")
	await bot.wait_idle()
	check(not GameState.has_flag("PROMISE_9"), "no C31 while Ling is not at the gate")
	await _go("town", "x:900")  # time passes: her handover, then she walks to the gate
	eq(_loc("NPC_LING"), "TOWN_GATE", "she goes to the gate after her duties")
	check(GameState.has_flag("LING_RECORDS_HANDED"), "records handed to Qi first")
	await _stop()


## Accepted companionship really works: areas, travel, save/export/import.
func test_companion_follows_across_areas_travel_and_import() -> void:
	await _c31(80, true, [0, 1])
	check(GameState.has_flag("COMPANION_JOINED"), "joined")
	await _go("forest", "from_town")
	check(bot.world.area.npcs.has("NPC_LING"), "Ling is with Lian in the forest")
	check(absf(bot.world.area.npcs["NPC_LING"].position.x - bot.world.player.position.x) < 120.0, "beside Lian")
	eq(String(WorldRegistry.location(_loc("NPC_LING"))["area"]), "forest", "her state location follows")
	check(await bot.walk_to(bot.world.player.position.x + 400.0), "walk on")
	await bot._frames(90)
	check(absf(bot.world.area.npcs["NPC_LING"].position.x - bot.world.player.position.x) < 140.0, "she follows")
	check(await bot.use_id("travel_node", [0]), "forest node: travel to the town gate")
	check(await bot.wait_area("town"), "travelled")
	await bot.wait_idle()
	check(bot.world.area.npcs.has("NPC_LING") and absf(bot.world.area.npcs["NPC_LING"].position.x - bot.world.player.position.x) < 120.0, "she travelled too")
	var text := SaveManager.export_text()
	GameState.new_game()
	check(SaveManager.import_text(text)["ok"], "export/import")
	await bot.start_world()
	await bot.wait_idle()
	check(bot.world.area.npcs.has("NPC_LING") and absf(bot.world.area.npcs["NPC_LING"].position.x - bot.world.player.position.x) < 120.0, "after import she is beside Lian")
	var v := ProposalValidator.validate_plan(GameState.data, "NPC_LING", {"template_id": "EV_LING_NOTE", "steps": [{"action_id": "MOVE_TO_KNOWN_LOCATION", "target_id": "TOWN_LIBRARY"}]})
	eq(v["reason"], "travelling_with_lian", "AI plans cannot pull the companion away")
	await _stop()


func test_c32_free_exploration_keeps_resolution_and_third_route() -> void:
	await _c31(45, true, [1])
	check(bot.world.area.interactables.has("to_mine"), "the unplayed mine route is still reachable from town")
	var res := W.resolution()
	GameState.commit("T:E_M", [{"op": "add_evidence", "id": "E_M", "source": "later play"}], "story", false)
	eq(W.resolution(), res, "a later third route leaves the resolution unchanged")
	eq(_ledger("E:RESOLUTION"), 0, "(rule setup resolution) no new resolution event")
	check(not W.travel_destinations("FT_TOWN_GATE").is_empty(), "fixed-node travel still available")
	check(not GameState.has_flag("CHAPTER_2"), "no enterable chapter two")
	await _stop()


func test_ai_cannot_move_a_che_on_his_way_home() -> void:
	await _resolved()
	var v := ProposalValidator.validate_plan(GameState.data, "NPC_CHE", {"template_id": "EV_CHE_REUNION", "steps": [{"action_id": "MOVE_TO_KNOWN_LOCATION", "target_id": "TOWN_LIBRARY"}]})
	eq(v["reason"], "on_the_way_home", "the tracked journey is not an AI move")
	await _stop()


## Real Round 8 ending saves (exported by the a36e813 Web build) continue.
func test_round8_ending_saves_continue_into_the_epilogue() -> void:
	for n in ["e01", "e02", "e03"]:
		SaveManager.delete_all()
		var d := SaveCodec.decode(FileAccess.open("res://tests/fixtures/save_ending_%s_a36e813.json" % n, FileAccess.READ).get_as_text())
		check(d["ok"], n + " decodes")
		GameState.load_state(d["state"])
		bot = PlaythroughBot.new()
		add_child(bot)
		await bot.start_world()
		await bot.wait_idle()
		eq(_loc("NPC_CHE"), "TOWER_WATCH_ROOM", n + ": loading changes nothing")
		await _go("tower_inner", "from_core")
		await _go("tower_inner", "x:560")
		await _go("tower", "from_inner")
		eq(_loc("NPC_CHE"), "TOWER_FORECOURT", n + ": the journey starts from the old save")
		await _stop()
