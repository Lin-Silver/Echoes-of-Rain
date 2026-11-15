extends TestCase
## C27 and E01-E03: plan availability (known conditions only), explicit choice
## with cancel/change, each plan's real steps, safe resets, ONE resolution,
## persistence (save failure, reload mid-operation), travel after every ending,
## and NPC reactions only in person. State setup here is labelled rule setup;
## the six route runs in test_playthrough.gd resolve from real play.

const W := preload("res://scenes/world/world.gd")

var bot: PlaythroughBot
var _seen: Array = []


func _stop() -> void:
	if bot != null and is_instance_valid(bot.world):
		bot.world.queue_free()
	if bot != null:
		bot.queue_free()
	SaveManager.delete_all()
	await get_tree().process_frame


## After a saved victory, in the core chamber; routes F + S (rule setup).
func _after_victory(extra_evidence: Array = [], flags: Array = [], area_id: String = "tower_core", spawn: String = "from_bay") -> void:
	SaveManager.delete_all()
	GameState.new_game()
	Settings.values["gateway_url"] = "http://127.0.0.1:9"
	var ops: Array = [{"op": "set_flag", "key": "CLASS_2"}, {"op": "set_player", "key": "class_id", "value": "MAGE"},
		{"op": "set_flag", "key": "MEET_LING"}, {"op": "set_flag", "key": "QUEST_INVESTIGATIONS_OPEN"}, {"op": "set_flag", "key": "C01_STALL_SEEN"},
		{"op": "milestone", "id": "RESCUE_5"}, {"op": "set_flag", "key": "TOWER_MAINTENANCE_LOG"}, {"op": "set_flag", "key": "S03_DONE"},
		{"op": "npc_location", "npc": "NPC_CHE", "location": "TOWER_WATCH_ROOM"}, {"op": "boss_victory"}, {"op": "milestone", "id": "WARDEN_6"},
		{"op": "set_flag", "key": "C20_LINKED"}, {"op": "set_flag", "key": "S04_INVITED"}, {"op": "set_flag", "key": "S04_DECLINED"},
		{"op": "set_flag", "key": "S04_FALLBACK_OFFERED"}]
	for f in flags:
		ops.append({"op": "set_flag", "key": f})
	check(GameState.commit("SETUP", ops, "story", false), "setup")
	for e in ["E_F", "E_S", "E_T"] + extra_evidence:
		GameState.commit("TEST:" + e, [{"op": "add_evidence", "id": e, "source": "test setup"}], "story", false)
	for id in ["FT_TOWN_GATE", "FT_TOWER_FORECOURT"]:
		GameState.commit("T:" + id, [{"op": "activate_node", "id": id, "kind": "travel"}], "story", false)
	GameState.data["player"]["area"] = area_id
	GameState.data["player"]["position"] = []
	GameState.data["player"]["spawn_tag"] = spawn
	bot = PlaythroughBot.new()
	bot.shot_cb = func(n: String) -> void: _seen.append(n)
	add_child(bot)
	await bot.start_world()
	await bot.wait_idle()


func _ledger(id: String) -> int:
	return GameState.data["event_ledger"]["applied_event_ids"].count(id)


func test_plan_availability_rules() -> void:
	GameState.new_game()
	GameState.commit("A", [{"op": "add_evidence", "id": "E_F", "source": "t"}, {"op": "boss_victory"}], "story", false)
	eq(W.plan_missing("ISOLATE"), PackedStringArray(), "ISOLATE: always available after the victory")
	check(W.plan_missing("STABILIZE").size() == 2, "STABILIZE: needs two route classes and the log")
	GameState.commit("B", [{"op": "add_evidence", "id": "E_M", "source": "t"}, {"op": "set_flag", "key": "TOWER_MAINTENANCE_LOG"}], "story", false)
	eq(W.plan_missing("STABILIZE"), PackedStringArray(), "STABILIZE: any two route classes + log")
	var m := W.plan_missing("PRESERVE")
	eq(m.size(), 2, "PRESERVE: third route and calibration card missing")
	check(m[0].contains(tr("ROUTE_E_F")) and m[0].contains(tr("ROUTE_E_M")), "lists the routes the player already has")
	check(not m[0].contains(tr("ROUTE_E_S")), "does not reveal anything beyond known categories")
	GameState.commit("C", [{"op": "add_evidence", "id": "E_S", "source": "t"}, {"op": "set_flag", "key": "CALIBRATION_SUPPORT"}], "story", false)
	eq(W.plan_missing("PRESERVE"), PackedStringArray(), "PRESERVE: three routes + log + card")


func test_stabilize_with_wrong_notch_then_done() -> void:
	await _after_victory()
	check(await bot.use_id("prot_line_a"), "station before any plan")
	check(not GameState.has_flag("LINE_A_SET"), "nothing happens without a plan")
	check(await bot.use_id("core_console", [0, 1, 3]), "STABILIZE: read the cost, go back, leave")
	eq(W.current_plan(), "", "going back chose nothing")
	check(await bot.use_id("core_console", [0, 0]), "adopt STABILIZE")
	eq(W.current_plan(), "STABILIZE", "plan recorded")
	check(await bot.use_id("prot_line_a", [0]), "line A: wrong notch")
	check(not GameState.has_flag("LINE_A_SET"), "wrong notch: safe reset")
	check(await bot.use_id("prot_line_a", [1]), "line A: notch 2")
	check(await bot.use_id("prot_line_b", [2]), "line B: notch 3 -> done")
	check(await bot.wait_area("tower_core"), "chamber reloaded")
	await bot.wait_idle()
	check(GameState.has_flag("RESOLUTION_STABILIZE") and GameState.has_flag("BELL_RHYTHM_RESTORED"), "E01 committed")
	check(not GameState.has_flag("RESOLUTION_ISOLATE") and not GameState.has_flag("RESOLUTION_PRESERVE"), "exclusive")
	eq(W.current_plan(), "", "plan cleared")
	var d := SaveCodec.decode(FileAccess.open(SaveManager.main_path, FileAccess.READ).get_as_text())
	check(d["ok"] and bool(d["state"]["world"]["flags"].get("RESOLUTION_STABILIZE", false)), "resolution saved")
	check(not bot.world.area.interactables.has("prot_line_a"), "stations gone")
	eq(W.travel_destinations("FT_TOWER_FORECOURT"), ["FT_TOWN_GATE"], "travel after E01")
	await _stop()


func test_isolate_order_and_lamps() -> void:
	await _after_victory()
	check(await bot.use_id("core_console", [1, 0]), "adopt ISOLATE")
	check(await bot.use_id("isolation_bolt"), "bolt first")
	check(not GameState.has_flag("BOLT_LOCKED"), "bolt blocked by the bridge")
	check(await bot.use_id("prot_line_a"), "a station of another plan")
	check(not GameState.has_flag("LINE_A_SET"), "not part of ISOLATE")
	check(await bot.use_id("relay_bridge"), "bridge")
	check(await bot.use_id("isolation_bolt"), "bolt -> done")
	check(await bot.wait_area("tower_core"), "reloaded")
	await bot.wait_idle()
	check(GameState.has_flag("RESOLUTION_ISOLATE") and GameState.has_flag("LOCAL_NODE_ISOLATED"), "E02 committed")
	check(bool(GameState.data["world"]["fast_travel_unlocked"]), "isolation keeps local fixed-node travel")
	eq(W.travel_destinations("FT_TOWER_FORECOURT"), ["FT_TOWN_GATE"], "travel after E02")
	var lights := 0
	for c in bot.world.area.get_children():
		if c is PointLight2D:
			lights += 1
	eq(lights, 0, "the chamber's lamps are dark")
	await _stop()


func test_preserve_needs_card_and_resets_safely() -> void:
	await _after_victory(["E_M"], [], "tower_inner", "x:560")
	check(not W.plan_missing("PRESERVE").is_empty(), "no card yet")
	check(await bot.use_npc("NPC_CHE"), "ask A-Che in the watch room")
	check(GameState.has_flag("CALIBRATION_SUPPORT"), "calibration card received in person")
	eq(W.plan_missing("PRESERVE"), PackedStringArray(), "PRESERVE available now")
	GameState.data["player"]["area"] = "tower_core"
	GameState.data["player"]["spawn_tag"] = "from_bay"
	await bot.start_world()
	await bot.wait_idle()
	check(await bot.use_id("core_console", [3]), "first visit: intro, leave")
	check(await bot.use_id("core_console", [2, 0]), "adopt PRESERVE")
	check(await bot.use_id("record_ring"), "ring before the lines")
	check(not GameState.has_flag("RING_1"), "ring needs the lines")
	check(await bot.use_id("prot_line_a", [0]), "line A notch 1")
	check(await bot.use_id("prot_line_b", [2]), "line B notch 3")
	check(not GameState.has_flag("RESOLUTION_7"), "lines alone do not finish PRESERVE")
	check(await bot.use_id("record_ring", [0, 2]), "outer, then a wrong ring")
	check(not GameState.has_flag("RING_1") and GameState.has_flag("RING_RESET_SEEN"), "rings reset")
	check(GameState.has_flag("LINE_A_SET") and GameState.has_flag("LINE_B_SET"), "line calibration kept")
	check(await bot.use_id("record_ring", [0, 1, 2]), "outer, middle, inner")
	check(await bot.wait_area("tower_core"), "reloaded")
	await bot.wait_idle()
	check(GameState.has_flag("RESOLUTION_PRESERVE") and GameState.has_flag("RECORDS_PRESERVED"), "E03 committed")
	eq(W.travel_destinations("FT_TOWER_FORECOURT"), ["FT_TOWN_GATE"], "travel after E03")
	await _stop()


func test_unavailable_plan_explains_and_commits_nothing() -> void:
	await _after_victory()
	var rev := GameState.story_revision()
	check(await bot.use_id("core_console", [2, 3]), "pick PRESERVE without its conditions, then leave")
	eq(W.current_plan(), "", "nothing adopted")
	check(GameState.story_revision() - rev <= 1, "only the 'seen the note' flag may be committed")
	await _stop()


func test_change_plan_resets_and_only_one_resolution() -> void:
	await _after_victory()
	check(await bot.use_id("core_console", [0, 0]), "adopt STABILIZE")
	check(await bot.use_id("prot_line_a", [1]), "line A set")
	check(await bot.use_id("core_console", [1, 1, 0]), "change plan -> ISOLATE")
	eq(W.current_plan(), "ISOLATE", "plan changed")
	check(not GameState.has_flag("LINE_A_SET"), "earlier work safely reset")
	check(await bot.use_id("relay_bridge"), "bridge")
	check(await bot.use_id("isolation_bolt"), "bolt")
	check(await bot.wait_area("tower_core"), "reloaded")
	await bot.wait_idle()
	eq(_ledger("E:RESOLUTION"), 1, "one resolution event")
	await bot.world._finish_resolution("STABILIZE")
	check(not GameState.has_flag("RESOLUTION_STABILIZE"), "a second plan cannot resolve")
	check(not GameState.commit("E:RESOLUTION", [{"op": "set_flag", "key": "RESOLUTION_PRESERVE"}], "story", false), "the event id is spent")
	await _stop()


func test_partial_progress_survives_reload() -> void:
	await _after_victory()
	check(await bot.use_id("core_console", [1, 0]), "adopt ISOLATE")
	check(await bot.use_id("relay_bridge"), "bridge pulled")
	var x: float = bot.world.player.position.x
	check(SaveManager.save_game("mid"), "save mid-operation")
	GameState.new_game()
	check(SaveManager.load_game()["ok"], "reload")
	await bot.start_world()
	await bot.wait_idle()
	check(GameState.has_flag("PLAN_ISOLATE") and GameState.has_flag("BRIDGE_REMOVED"), "plan and progress kept")
	check(absf(bot.world.player.position.x - x) < 2.0, "after the victory, a reload keeps the position")
	check(bot.world.area.interactables.has("isolation_bolt"), "stations still there")
	await _stop()


func test_resolution_save_failure_then_retry() -> void:
	await _after_victory()
	check(await bot.use_id("core_console", [1, 0]), "adopt ISOLATE")
	check(await bot.use_id("relay_bridge"), "bridge")
	SaveManager.fail_next = "write"
	_seen.clear()
	bot.shot_lines = {"SAVE-X-FAILED": "save_failed", "E02-01": "ending"}
	check(await bot.use_id("isolation_bolt", [0]), "bolt; first write fails -> retry")
	check(await bot.wait_area("tower_core"), "reloaded")
	check(_seen.find("save_failed") >= 0 and _seen.find("save_failed") < _seen.find("ending"), "ending only after the retry saved")
	var d := SaveCodec.decode(FileAccess.open(SaveManager.main_path, FileAccess.READ).get_as_text())
	check(d["ok"] and bool(d["state"]["world"]["flags"].get("RESOLUTION_ISOLATE", false)), "resolution in the slot")
	await _stop()


## E01 reactions: only where the NPC is, once, after Lian tells them.
func test_ending_reactions_are_in_person_only() -> void:
	await _after_victory([], ["RESOLUTION_7", "RESOLUTION_STABILIZE"], "town", "x:2000")
	GameState.commit("T:QI", [{"op": "meet_npc", "npc": "NPC_QI"}], "story", false)
	check(not GameState.npc("NPC_QI")["memory_event_ids"].has("END:NPC_QI"), "Qi does not know before meeting Lian")
	check(await bot.use_npc("NPC_QI"), "talk to Qi")
	check(GameState.has_flag("END_HEARD_NPC_QI"), "Qi reacts once Lian tells her")
	check(GameState.npc("NPC_QI")["memory_event_ids"].has("END:NPC_QI"), "sourced memory")
	check(not GameState.has_flag("END_HEARD_NPC_LING"), "Ling, not met, knows nothing")
	check(await bot.use_npc("NPC_QI"), "talk to Qi again")
	check(_ledger("END:NPC_QI") == 1, "the reaction plays once")
	await _stop()


func test_gu_line_needs_his_disclosure() -> void:
	await _after_victory(["E_M"], ["RESOLUTION_7", "RESOLUTION_PRESERVE"], "town", "x:1800")
	check(bot.world.area.npcs.has("NPC_GU"), "Gu is in town")
	check(not await bot.world._ending_reaction("NPC_GU"), "no E03-05 without his earlier disclosure")
	GameState.commit("T:GU", [{"op": "set_flag", "key": "GU_CONFESSION"}], "story", false)
	bot.world._ending_reaction("NPC_GU")  # plays the scene; the bot advances it
	await bot._frames(3)
	await bot.wait_idle()
	check(GameState.has_flag("END_HEARD_NPC_GU"), "heard once")
	await _stop()
