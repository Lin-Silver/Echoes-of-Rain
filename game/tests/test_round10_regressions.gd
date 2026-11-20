extends "res://tests/epilogue_case.gd"
## Round 10 regressions (docs/qa/Round_9_Independent_QA.md):
##   R10-01 a save made during the companion note / C32 resumes and finishes
##   R10-02 plans accepted before the story took an NPC over are cancelled
##   R10-03 reunion, handover and C31 need real arrival, not a travel target
## Epilogue state is rule setup (labelled commits); the steps under test run in
## the real World with production autosave where the finding needs it.

var _snaps := {}
var _bodies := {}


func _disk() -> String:
	return FileAccess.open(SaveManager.main_path, FileAccess.READ).get_as_text()


## Line hook: wait for the queued production autosave, keep the file as written.
func _snap_line(name: String) -> void:
	_seen.append(name)
	for i in 100000:
		if SaveManager.pending_autosave() == "":
			break
		await get_tree().process_frame
	_snaps[name] = _disk()


func _path_flags() -> Array:
	var out: Array = []
	for k in ["P", "R", "I_ACCEPT", "I_DECLINE", "N"]:
		if GameState.has_flag("PROMISE_PATH_" + k):
			out.append(k)
	return out


## C31 by real play from the gate, saving (production autosave) at each line of
## the tail; then every one of those saves is loaded and must finish by itself.
func _interrupt_and_resume(path: String, trust: int, night: bool, choices: Array) -> void:
	var f: Array = ["PENDANT_8", "EV_CHE_REUNION", "CHE_ARRIVED_TOWN", "CHE_TAKES_WATCH", "LING_RECORDS_HANDED", "C30_DONE", "END_HEARD_NPC_LING", "C28_ATTENDED"]
	if night:
		f.append("LING_LIBRARY_NIGHT")
	await _resolved("STABILIZE", "TOWN_GATE", trust, f)
	GameState.data["player"]["area"] = "town"
	GameState.data["player"]["spawn_tag"] = "x:600"
	await bot.start_world()
	await bot.wait_idle()
	SaveManager.autosave_enabled = true
	_snaps.clear()
	bot.shot_cb = _snap_line
	bot.shot_lines = {"C31-X-COMPANION": "note", "C32-01": "c32_01", "C32-02": "c32_02"}
	bot.choices = choices
	check(await bot.walk_to(bot.tile_x(6)), path + ": to the town gate bridge")
	await bot.wait_idle()
	eq(_path_flags(), [path], path + ": the path played")
	check(GameState.has_flag("FREE_EXPLORE_10"), path + ": uninterrupted run finishes")
	var joined: bool = path == "P" or path == "I_ACCEPT"
	eq(_snaps.has("note"), joined, path + ": companion note only when she joined")
	check(_snaps.has("c32_01") and _snaps.has("c32_02"), path + ": a save at each C32 line")
	var res := W.resolution()
	for at in _snaps.keys():
		var label := "%s@%s" % [path, at]
		var d := SaveCodec.decode(String(_snaps[at]))
		check(d["ok"] and d["state"]["world"]["flags"].get("PROMISE_9", false) and not d["state"]["world"]["flags"].get("FREE_EXPLORE_10", false),
			label + ": the autosave holds PROMISE_9 without FREE_EXPLORE_10")
		SaveManager.autosave_enabled = false
		GameState.new_game()
		check(SaveManager.import_text(String(_snaps[at]))["ok"], label + ": import the interrupted save")
		var mem_before: int = GameState.npc("NPC_LING")["memories"].size()
		_seen.clear()
		bot.shot_cb = func(n: String) -> void: _seen.append(n)
		bot.shot_lines = {"C32-01": "resumed_c32", "C31-01": "c31_again", "C31-X-COMPANION": "note_again"}
		bot.choices = [7, 7]  # a sentinel: nothing may be asked again
		await bot.start_world()
		check(await _until(func() -> bool: return GameState.has_flag("FREE_EXPLORE_10"), 2400), label + ": the load resumes and finishes C32")
		await bot.wait_idle()
		check(_seen.has("resumed_c32") and not _seen.has("c31_again"), label + ": C32 played again, C31 did not")
		eq(_seen.has("note_again"), joined, label + ": the companion note returns only for a companion")
		eq(bot.choices, [7, 7], label + ": no choice was asked again")
		eq(_ledger("C32:FREE"), 1, label + ": FREE once")
		eq(_ledger("C31:PROMISE"), 1, label + ": the promise once")
		eq(_path_flags(), [path], label + ": the same single path")
		eq(GameState.has_flag("COMPANION_JOINED"), joined, label + ": companionship unchanged")
		eq(int(GameState.npc("NPC_LING")["trust_hidden"]), trust, label + ": trust unchanged")
		eq(GameState.npc("NPC_LING")["memories"].size(), mem_before, label + ": no duplicate memory")
		eq(GameState.npc("NPC_LING")["memory_event_ids"].count("C31:PROMISE"), 1, label + ": one promise memory")
		eq(W.resolution(), res, label + ": the resolution unchanged")
		check(bot.world.player.control_enabled, label + ": full control afterwards")
		if joined:
			check(bot.world.area.npcs.has("NPC_LING") and absf(bot.world.area.npcs["NPC_LING"].position.x - bot.world.player.position.x) < 140.0,
				label + ": the companion is beside Lian")
		# Loading the finished save again replays nothing.
		var done := SaveManager.export_text()
		GameState.new_game()
		check(SaveManager.import_text(done)["ok"], label + ": reload the finished save")
		_seen.clear()
		bot.shot_lines = {"C32-01": "c32_replayed"}
		await bot.start_world()
		await bot._frames(120)
		await bot.wait_idle()
		check(not _seen.has("c32_replayed"), label + ": a finished chapter does not replay C32")
		eq(_ledger("C32:FREE"), 1, label + ": still once")
	await _stop()


func test_r10_01_c32_resumes_after_interruption_p() -> void:
	await _interrupt_and_resume("P", 80, true, [0, 1])


func test_r10_01_c32_resumes_after_interruption_r() -> void:
	await _interrupt_and_resume("R", 30, false, [0])


func test_r10_01_c32_resumes_after_interruption_i_accept() -> void:
	await _interrupt_and_resume("I_ACCEPT", 80, false, [1, 0])


func test_r10_01_c32_resumes_after_interruption_i_decline() -> void:
	await _interrupt_and_resume("I_DECLINE", 80, false, [1, 1])


func test_r10_01_c32_resumes_after_interruption_n() -> void:
	await _interrupt_and_resume("N", 45, true, [1])


## --- R10-02 -------------------------------------------------------------------

const CHE_PLAN := {"event_id": "T:CHE_PLAN", "template_id": "EV_CHE_REUNION", "steps": [{"action_id": "MOVE_TO_KNOWN_LOCATION", "target_id": "TOWN_LIBRARY"}]}


func _admit(npc: String, plan: Dictionary) -> void:
	var v: Dictionary = ProposalValidator.validate_plan(GameState.data, npc, plan)
	eq(v["reason"], "", "the plan is legal when it is proposed")
	check(GameState.commit("T:ADMIT:" + String(plan["event_id"]), v["ops"], "ai", false), "plan admitted")


func _plan_of(npc: String) -> Dictionary:
	return GameState.npc(npc)["action_plan"]


func _wait_seconds(sec: float) -> void:
	await bot._frames(int(sec * 60.0))


## Before the resolution (A-Che rescued, the Warden beaten): rule setup.
func _before_resolution() -> void:
	SaveManager.delete_all()
	GameState.new_game()
	Settings.values["gateway_url"] = "http://127.0.0.1:9"
	Settings.values["ai_enabled"] = false
	var ops: Array = [{"op": "set_flag", "key": "CLASS_2"}, {"op": "set_player", "key": "class_id", "value": "WARRIOR"},
		{"op": "set_flag", "key": "MEET_LING"}, {"op": "meet_npc", "npc": "NPC_LING"}, {"op": "meet_npc", "npc": "NPC_QI"},
		{"op": "set_flag", "key": "QUEST_INVESTIGATIONS_OPEN"}, {"op": "milestone", "id": "RESCUE_5"},
		{"op": "set_flag", "key": "TOWER_MAINTENANCE_LOG"}, {"op": "set_flag", "key": "C27_SEEN"},
		{"op": "npc_location", "npc": "NPC_CHE", "location": "TOWER_WATCH_ROOM"}, {"op": "boss_victory"}, {"op": "milestone", "id": "WARDEN_6"}]
	check(GameState.commit("SETUP", ops, "story", false), "setup")
	for e in ["E_F", "E_S", "E_T"]:
		GameState.commit("TEST:" + e, [{"op": "add_evidence", "id": e, "source": "test setup"}], "story", false)
	GameState.data["player"]["area"] = "tower_core"
	GameState.data["player"]["position"] = []
	GameState.data["player"]["spawn_tag"] = "from_bay"
	bot = PlaythroughBot.new()
	bot.shot_cb = func(n: String) -> void: _seen.append(n)
	add_child(bot)
	await bot.start_world()
	await bot.wait_idle()


## The QA case: a plan legally accepted before the resolution must not move
## A-Che once his walk home has begun; other NPCs keep their own plans.
func test_r10_02_admitted_plan_cannot_move_a_che_on_his_way_home() -> void:
	await _before_resolution()
	check(await bot.use_id("core_console", [1, 0]), "adopt ISOLATE")
	check(await bot.use_id("relay_bridge"), "bridge")
	_admit("NPC_CHE", CHE_PLAN)  # legal now: the resolution has not happened
	_admit("NPC_QI", {"event_id": "T:QI_PLAN", "template_id": "EV_QI_RECORD", "steps": [{"action_id": "MOVE_TO_KNOWN_LOCATION", "target_id": "TOWN_SQUARE"}]})
	eq(_plan_of("NPC_CHE")["status"], "planned", "A-Che's plan is active before the resolution")
	check(await bot.use_id("isolation_bolt"), "bolt: the resolution")
	check(await bot.wait_area("tower_core"), "back in the core")
	bot.choices = [1]
	await bot.wait_idle()
	check(GameState.has_flag("RESOLUTION_7"), "resolved")
	await _wait_seconds(8.0)
	eq(_loc("NPC_CHE"), "TOWER_WATCH_ROOM", "A-Che stays on his authored journey")
	check(not GameState.has_event("T:CHE_PLAN:s0"), "the old step never commits")
	eq(_plan_of("NPC_CHE")["status"], "failed", "the plan is ended, not left hanging")
	eq(_plan_of("NPC_CHE")["steps"][0]["note"], "on_the_way_home", "with the reason recorded")
	eq(_loc("NPC_QI"), "TOWN_SQUARE", "Qi's own legal plan still ran")
	eq(_plan_of("NPC_QI")["status"], "completed", "...to completion")
	# He walks home as authored; afterwards he may take plans again.
	await _go("tower_inner", "from_core")
	await _go("tower", "from_inner")
	eq(_loc("NPC_CHE"), "TOWER_FORECOURT", "the journey continues")
	await _stop()


## A step that is about to commit (travel time almost over) is re-checked too.
func test_r10_02_step_about_to_commit_is_revalidated() -> void:
	GameState.new_game()
	GameState.commit("SETUP", [{"op": "milestone", "id": "RESCUE_5"}, {"op": "npc_location", "npc": "NPC_CHE", "location": "TOWER_WATCH_ROOM"}], "story", false)
	NpcDirector.reset()
	NpcDirector.present_npcs = {}
	NpcDirector.active = true
	_admit("NPC_CHE", CHE_PLAN)
	var dt := 1.0 / 60.0
	for i in int(5.9 * 60.0):
		NpcDirector._physics_process(dt)
	eq(_plan_of("NPC_CHE")["status"], "planned", "still travelling (not committed)")
	GameState.commit("T:RES", [{"op": "milestone", "id": "RESOLUTION_7"}], "story", false)
	for i in 60:
		NpcDirector._physics_process(dt)
	eq(_loc("NPC_CHE"), "TOWER_WATCH_ROOM", "the commit one tick later is refused")
	eq(_plan_of("NPC_CHE")["status"], "failed", "cancelled")
	check(not GameState.has_event("T:CHE_PLAN:s0"), "no step event")
	for i in 600:
		NpcDirector._physics_process(dt)
	eq(_ledger("T:CHE_PLAN:fail0"), 1, "cancelled once; replaying the director repeats nothing")
	NpcDirector.active = false


## A save that still holds an admitted plan is cancelled when it is loaded.
func test_r10_02_restored_save_with_an_old_plan() -> void:
	await _resolved()  # resolved: A-Che resting in the watch room
	var plan: Dictionary = {"event_id": "T:OLD", "template_id": "EV_CHE_REUNION", "status": "in_progress", "created_revision": 1,
		"steps": [{"action_id": "MOVE_TO_KNOWN_LOCATION", "target_id": "TOWN_LIBRARY", "claim_id": "", "status": "planned"}]}
	check(GameState.commit("T:OLD_PLAN_IN_SAVE", [{"op": "set_plan", "npc": "NPC_CHE", "plan": plan}], "ai", false), "an old save's plan")
	var text := SaveManager.export_text()
	GameState.new_game()
	check(SaveManager.import_text(text)["ok"], "import")
	eq(_plan_of("NPC_CHE")["status"], "in_progress", "the save really holds the active plan")
	await bot.start_world()
	await _wait_seconds(8.0)
	eq(_loc("NPC_CHE"), "TOWER_WATCH_ROOM", "not moved after the load")
	eq(_plan_of("NPC_CHE")["status"], "failed", "cancelled on load")
	await _stop()


## Ling: a plan from before her epilogue duties ends when they begin, and one
## still held by a save cannot pull the companion away.
func test_r10_02_ling_old_plans_end_when_the_story_takes_over() -> void:
	await _resolved("STABILIZE", "TOWN_GATE", 80, ["PENDANT_8", "EV_CHE_REUNION", "CHE_ARRIVED_TOWN", "CHE_TAKES_WATCH", "LING_RECORDS_HANDED", "C30_DONE",
		"END_HEARD_NPC_LING", "LING_LIBRARY_NIGHT"])
	eq(ProposalValidator.story_hold(GameState.data, "NPC_LING"), "epilogue_duty", "her epilogue duties hold her")
	var steps: Array = [{"action_id": "MOVE_TO_KNOWN_LOCATION", "target_id": "TOWN_LIBRARY", "claim_id": "", "status": "planned"},
		{"action_id": "LEAVE_NOTE", "target_id": "TOWN_LIBRARY", "claim_id": "", "status": "planned"}]
	check(GameState.commit("T:LING_OLD_PLAN", [{"op": "set_plan", "npc": "NPC_LING",
		"plan": {"event_id": "T:LING_OLD", "template_id": "EV_LING_NOTE", "status": "planned", "created_revision": 1, "steps": steps.duplicate(true)}}], "ai", false), "a plan from before")
	GameState.data["player"]["area"] = "town"
	GameState.data["player"]["spawn_tag"] = "x:600"
	await bot.start_world()
	await bot.wait_idle()
	await _wait_seconds(1.0)
	eq(_plan_of("NPC_LING")["status"], "failed", "the old plan is ended")
	eq(_plan_of("NPC_LING")["steps"][0]["note"], "epilogue_duty", "reason recorded")
	eq(_plan_of("NPC_LING")["steps"][1]["status"], "cancelled", "the rest cancelled")
	eq(_loc("NPC_LING"), "TOWN_GATE", "she stays where the story has her")
	bot.choices = [0, 1]  # invite; no tender line
	check(await bot.walk_to(bot.tile_x(6)), "to the gate")
	await bot.wait_idle()
	check(GameState.has_flag("COMPANION_JOINED"), "she joins")
	check(GameState.commit("T:LING_OLD_PLAN_2", [{"op": "set_plan", "npc": "NPC_LING",
		"plan": {"event_id": "T:LING_OLD_2", "template_id": "EV_LING_NOTE", "status": "in_progress", "created_revision": 1, "steps": steps.duplicate(true)}}], "ai", false),
		"an active plan as an old save would hold it")
	await _wait_seconds(8.0)
	eq(_plan_of("NPC_LING")["status"], "failed", "ended")
	eq(_plan_of("NPC_LING")["steps"][0]["note"], "travelling_with_lian", "reason recorded")
	check(not GameState.has_event("T:LING_OLD_2:s0"), "no step committed")
	eq(GameState.data["world"]["notes"].size(), 0, "no note left")
	check(bot.world.area.npcs.has("NPC_LING") and absf(bot.world.area.npcs["NPC_LING"].position.x - bot.world.player.position.x) < 140.0, "she is still beside Lian")
	await _stop()


## --- R10-03 -------------------------------------------------------------------

func _body(npc: String) -> Npc:
	return bot.world.area.npcs.get(npc)


func _snap_bodies(name: String) -> void:
	_seen.append(name)
	var row := {"player": bot.world.player.position.x}
	for id in ["NPC_CHE", "NPC_LING"]:
		var n := _body(id)
		row[id] = {"x": n.position.x if n != null else -1.0, "walking": n.is_walking() if n != null else true,
			"en_route": W.en_route(id), "here": bot.world.npc_here(id)}
	_bodies[name] = row


## The QA case: at C28-01 both must really be at the square, however fast the
## player confirms lines; nothing commits while they are still on their way.
func test_r10_03_reunion_waits_for_real_arrival() -> void:
	await _resolved()
	await _go("tower_inner", "from_core")
	await _go("tower", "from_inner")
	await _go("town", "x:208")
	_bodies.clear()
	bot.shot_cb = _snap_bodies
	bot.shot_lines = {"C28-01": "C28-01", "C28-07": "C28-07"}
	bot.choices = [0]
	await _go("town", "x:1300")
	eq(_loc("NPC_CHE"), "TOWN_SQUARE", "his destination is recorded")
	check(W.en_route("NPC_CHE"), "...but he is still on his way")
	check(_body("NPC_CHE") != null and _body("NPC_CHE").is_walking(), "his body is walking there")
	check(not GameState.has_flag("EV_CHE_REUNION") and not _seen.has("C28-01"), "no reunion scene or record yet")
	check(not GameState.npc("NPC_LING")["memory_event_ids"].has("C28:REUNION"), "no memory yet")
	eq(GameState.npc("NPC_LING")["known_claims"].has("CLAIM_CHE_ALIVE"), false, "Ling has not seen him yet")
	await _await_reunion()
	var sq_che: float = bot.world.area.location_x("NPC_CHE", "TOWN_SQUARE")
	var sq_ling: float = bot.world.area.location_x("NPC_LING", "TOWN_SQUARE")
	for line in ["C28-01", "C28-07"]:
		check(_bodies.has(line), line + " was shown")
		var row: Dictionary = _bodies.get(line, {})
		if row.is_empty():
			continue
		check(absf(float(row["NPC_CHE"]["x"]) - sq_che) <= 2.0 and not row["NPC_CHE"]["walking"] and not row["NPC_CHE"]["en_route"], line + ": A-Che stands in the square")
		check(absf(float(row["NPC_LING"]["x"]) - sq_ling) <= 2.0 and not row["NPC_LING"]["walking"] and not row["NPC_LING"]["en_route"], line + ": Ling stands in the square")
		check(row["NPC_CHE"]["here"] and row["NPC_LING"]["here"], line + ": both are in the scene with Lian")
	eq(_ledger("C28:REUNION"), 1, "one reunion")
	await _stop()


## A save made while they walk: loading it neither completes the walk nor the
## reunion; they set out again and the reunion follows their real arrival.
func test_r10_03_reload_while_walking() -> void:
	await _resolved()
	await _go("tower_inner", "from_core")
	await _go("tower", "from_inner")
	await _go("town", "x:208")
	bot.auto_answer = false
	await _go("town", "x:1300")
	check(W.en_route("NPC_CHE") and W.en_route("NPC_LING"), "both on their way")
	var text := SaveManager.export_text()
	var events: Array = GameState.data["event_ledger"]["applied_event_ids"].duplicate()
	GameState.new_game()
	check(SaveManager.import_text(text)["ok"], "import the mid-walk save")
	await bot.start_world()
	await bot._frames(5)
	eq(GameState.data["event_ledger"]["applied_event_ids"], events, "loading commits nothing")
	check(W.en_route("NPC_CHE") and _body("NPC_CHE").is_walking(), "A-Che is walking again, not standing at the square")
	check(absf(_body("NPC_CHE").position.x - bot.world.area.location_x("NPC_CHE", "TOWN_SQUARE")) > 200.0, "...from where he set out")
	check(not GameState.has_flag("EV_CHE_REUNION"), "no reunion on load")
	bot.auto_answer = true
	bot.choices = [1]  # leave them be
	await _await_reunion()
	check(GameState.has_flag("C28_SKIPPED"), "skipped as chosen, after they had arrived")
	eq(_ledger("C28:REUNION"), 1, "once")
	await _stop()


## Leaving town while they walk: the walk ends offscreen with that area change,
## then they wait for Lian as before (no repeated trips needed to "arrive").
func test_r10_03_offscreen_completion_is_a_real_area_change() -> void:
	await _resolved()
	await _go("tower_inner", "from_core")
	await _go("tower", "from_inner")
	await _go("town", "x:208")
	bot.auto_answer = false
	await _go("town", "x:1300")
	check(W.en_route("NPC_CHE"), "walking")
	bot.auto_answer = true
	await _go("forest", "from_town")
	check(not W.en_route("NPC_CHE") and not W.en_route("NPC_LING"), "arrived while Lian was away")
	check(not GameState.has_flag("EV_CHE_REUNION"), "they wait for her first")
	bot.choices = [0]
	await _go("town", "x:1300")
	await _await_reunion()
	check(GameState.has_flag("C28_ATTENDED"), "attended on her return, both standing in the square")
	await _stop()


## The handover is recorded only once Ling has really reached Qi.
func test_r10_03_handover_needs_ling_at_qi() -> void:
	await _resolved("STABILIZE", "TOWN_SQUARE", 50, ["PENDANT_8", "CHE_ARRIVED_TOWN", "CHE_RESTED_1", "CHE_RESTED_2"])
	GameState.commit("T:CHE", [{"op": "npc_location", "npc": "NPC_CHE", "location": "TOWN_SQUARE"}], "story", false)
	GameState.data["player"]["area"] = "town"
	GameState.data["player"]["spawn_tag"] = "x:1300"
	bot.choices = [0]
	await bot.start_world()
	await _await_reunion()
	eq(_loc("NPC_LING"), "TOWN_LIBRARY", "after the reunion she sets out for Qi")
	check(W.en_route("NPC_LING") and _body("NPC_LING").is_walking(), "walking, not there yet")
	check(not GameState.has_flag("LING_RECORDS_HANDED"), "nothing handed over while she walks")
	check(not GameState.npc("NPC_QI")["memory_event_ids"].has("C31:HANDOVER"), "Qi has no memory of it yet")
	check(await _until(func() -> bool: return GameState.has_flag("LING_RECORDS_HANDED"), 3600), "handed over on arrival")
	check(absf(_body("NPC_LING").position.x - bot.world.area.location_x("NPC_LING", "TOWN_LIBRARY")) <= 2.0, "she is standing at the library")
	check(GameState.npc("NPC_QI")["memory_event_ids"].has("C31:HANDOVER"), "Qi was there: she remembers")
	eq(_ledger("C31:HANDOVER"), 1, "once")
	await _stop()


## Qi away where Ling cannot go: the records go on the desk, Qi gets no memory.
## Round 11: once C30 is due (pendant done) Qi goes back to her desk while
## Lian is elsewhere, so the desk alternative is checked before the pendant,
## and with the pendant the handover becomes hand to hand at the library.
func test_r10_03_handover_alternative_when_qi_is_away() -> void:
	await _resolved("STABILIZE", "TOWN_SQUARE", 50, ["CHE_ARRIVED_TOWN", "EV_CHE_REUNION", "CHE_TAKES_WATCH"])
	eq(_loc("NPC_LING"), "TOWN_LIBRARY", "she set out for Qi (offscreen)")
	check(not GameState.has_flag("LING_RECORDS_HANDED"), "not handed over in the same step")
	GameState.commit("T:QI", [{"op": "npc_location", "npc": "NPC_QI", "location": "ARCHIVE_READING_ROOM"}], "story", false)
	await _go("tower_inner", "from_core")
	check(GameState.has_flag("LING_RECORDS_HANDED") and GameState.has_flag("LING_RECORDS_ON_DESK"), "left on the library desk")
	check(not GameState.npc("NPC_QI")["memory_event_ids"].has("C31:HANDOVER"), "Qi did not witness it")
	check(GameState.npc("NPC_LING")["memory_event_ids"].has("C31:HANDOVER"), "Ling remembers what she did")
	await _stop()
	await _resolved("STABILIZE", "TOWN_SQUARE", 50, ["PENDANT_8", "CHE_ARRIVED_TOWN", "EV_CHE_REUNION", "CHE_TAKES_WATCH"])
	GameState.commit("T:QI", [{"op": "npc_location", "npc": "NPC_QI", "location": "ARCHIVE_READING_ROOM"}], "story", false)
	await _go("tower_inner", "from_core")
	eq(_loc("NPC_QI"), "TOWN_LIBRARY", "with C30 due she went back to her desk")
	check(GameState.has_flag("LING_RECORDS_HANDED") and not GameState.has_flag("LING_RECORDS_ON_DESK"), "then handed over in person")
	check(GameState.npc("NPC_QI")["memory_event_ids"].has("C31:HANDOVER"), "Qi was really there")
	await _stop()


## C31 does not start while Ling is still walking to the gate; it starts when
## she arrives, even if Lian is already standing on the bridge.
func test_r10_03_c31_waits_for_ling_to_arrive_at_the_gate() -> void:
	await _resolved("STABILIZE", "TOWN_LIBRARY", 30, ["PENDANT_8", "CHE_ARRIVED_TOWN", "EV_CHE_REUNION", "CHE_TAKES_WATCH", "LING_RECORDS_HANDED", "END_HEARD_NPC_LING"])
	GameState.data["player"]["area"] = "town"
	GameState.data["player"]["spawn_tag"] = ""
	GameState.data["player"]["position"] = [1700, 448]
	await bot.start_world()
	await bot.wait_idle()
	bot.world._c30()
	await bot._frames(3)
	await bot.wait_idle()
	check(GameState.has_flag("C30_DONE"), "C30 done")
	eq(_loc("NPC_LING"), "TOWN_GATE", "she sets out for the gate")
	check(W.en_route("NPC_LING"), "still walking")
	bot.auto_answer = false
	_body("NPC_LING").speed_mult = 0.2  # (test) slow enough for Lian to get there first
	check(await bot.walk_to(bot.tile_x(6)), "Lian reaches the bridge first")
	await bot._frames(30)
	check(not bot.world.dialogue.active and not GameState.has_flag("PROMISE_9"), "C31 has not started without her")
	_body("NPC_LING").speed_mult = 6.0
	bot.auto_answer = true
	bot.choices = [0]
	check(await _until(func() -> bool: return GameState.has_flag("FREE_EXPLORE_10"), 3600), "C31 starts when she arrives, then C32")
	check(GameState.has_flag("PROMISE_PATH_R"), "invite refused at low trust")
	await _stop()
