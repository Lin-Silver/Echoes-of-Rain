extends "res://tests/epilogue_case.gd"
## Round 11 regressions (docs/qa/Round_10_Independent_QA.md):
##   R11-01 Qi away from her desk can no longer lock C30 -> C31 -> C32
##   R11-02 ordinary plan MOVEs take part in real contact (handover, SHARE)
##   R11-05 a visible NPC really crosses areas; arrivals here get a body
## Epilogue/town state is rule setup (labelled commits, as in the QA probes);
## plans go through the real validator and director, bodies walk with the
## production NPC physics, AI is off (no model call anywhere).

const POST_FREE := ["PENDANT_8", "CHE_ARRIVED_TOWN", "EV_CHE_REUNION", "CHE_TAKES_WATCH", "LING_RECORDS_HANDED",
	"C30_DONE", "PROMISE_9", "PROMISE_PATH_R", "FREE_EXPLORE_10"]


func _plan(npc: String, id: String, template: String, steps: Array) -> Dictionary:
	return {"event_id": id, "template_id": template, "steps": steps}


func _move(npc: String, id: String, to: String) -> String:
	var tpl := "EV_QI_RECORD" if npc == "NPC_QI" else "EV_LING_NOTE"
	return _propose(npc, _plan(npc, id, tpl, [{"action_id": "MOVE_TO_KNOWN_LOCATION", "target_id": to}]))


## Proposes through the real validator; "" = admitted (committed as the AI would).
func _propose(npc: String, p: Dictionary) -> String:
	var v: Dictionary = ProposalValidator.validate_plan(GameState.data, npc, p)
	if v["reason"] == "":
		check(GameState.commit(String(p["event_id"]) + ":ADMIT", v["ops"], "ai", false), "plan admitted: " + String(p["event_id"]))
	return v["reason"]


func _body(npc: String) -> Npc:
	return bot.world.area.npcs.get(npc)


func _plan_status(npc: String) -> String:
	var p: Variant = GameState.npc(npc).get("action_plan")
	return String(p["status"]) if typeof(p) == TYPE_DICTIONARY else ""


func _plan_note(npc: String) -> String:
	var p: Variant = GameState.npc(npc).get("action_plan")
	if typeof(p) != TYPE_DICTIONARY:
		return ""
	for st in p["steps"]:
		if st.get("note", "") != "":
			return String(st["note"])
	return ""


func _seconds(sec: float) -> void:
	await bot._frames(int(sec * 60.0))


## Records the bodies' positions at the moment an event commits.
var _at_commit := {}
var _watch_id := ""


func _watch(event_id: String) -> void:
	_at_commit.clear()
	_watch_id = event_id
	if not GameState.state_changed.is_connected(_on_watch):
		GameState.state_changed.connect(_on_watch)


func _on_watch(eid: String) -> void:
	if eid != _watch_id or bot == null or not is_instance_valid(bot) or not is_instance_valid(bot.world):
		return
	for id in ["NPC_LING", "NPC_QI"]:
		var b: Npc = bot.world.area.npcs.get(id)
		_at_commit[id] = {"x": b.position.x if b != null else NAN, "walking": b.is_walking() if b != null else false}


func _stop() -> void:
	if GameState.state_changed.is_connected(_on_watch):
		GameState.state_changed.disconnect(_on_watch)
	await super._stop()


## Loads exported save text into a fresh World (AI off, dead gateway).
func _reload(save: String) -> void:
	await _stop()
	GameState.new_game()
	Settings.values["gateway_url"] = "http://127.0.0.1:9"
	Settings.values["ai_enabled"] = false
	check(SaveManager.import_text(save)["ok"], "import the save")
	bot = PlaythroughBot.new()
	bot.shot_cb = func(n: String) -> void: _seen.append(n)
	add_child(bot)
	await bot.start_world()


## Town epilogue in progress, C30 not yet done; the player goes to town after.
func _epilogue(flags: Array, ling_loc: String = "TOWN_SQUARE", trust: int = 50) -> void:
	await _resolved("STABILIZE", ling_loc, trust, flags)


## Drives the rest of the epilogue from town to FREE: C30 at the library door
## (Qi must really be there), Ling's handover, the gate, C31 (invite -> R).
func _finish_from_town(label: String) -> void:
	if not GameState.has_flag("C30_DONE"):
		check(await _until(func() -> bool: return bot.world._c30_ready(), 1800), label + ": Qi is at her desk in person")
		check(await bot.use_id("library_door"), label + ": library door")
		await bot.wait_idle()
	check(GameState.has_flag("C30_DONE"), label + ": C30 done")
	check(await _until(func() -> bool: return GameState.has_flag("LING_RECORDS_HANDED"), 2400), label + ": Ling's handover (or desk) happened")
	check(await _until(func() -> bool: return _loc("NPC_LING") == "TOWN_GATE" and not W.en_route("NPC_LING"), 3600), label + ": Ling at the gate")
	bot.choices = [0]
	check(await bot.walk_to(bot.tile_x(6)), label + ": to the gate bridge")
	check(await _until(func() -> bool: return GameState.has_flag("FREE_EXPLORE_10"), 2400), label + ": PROMISE and FREE")
	await bot.wait_idle()
	for e in ["C30:RECORD", "C31:PROMISE", "C32:FREE"]:
		eq(_ledger(e), 1, label + ": " + e + " once")
	check(_ledger("C31:HANDOVER") <= 1, label + ": the handover at most once (setup may have it done)")
	eq(GameState.npc("NPC_QI")["memory_event_ids"].count("C30:RECORD"), 1, label + ": Qi's C30 memory once")


## --- R11-01 ---------------------------------------------------------------------

## The QA's exact input: once C30 is due the story owns Qi; a plan to wander
## off is refused (no longer admitted to lock the chapter).
func test_r11_01_qa_input_is_held_while_c30_due() -> void:
	await _epilogue(["PENDANT_8", "CHE_ARRIVED_TOWN", "EV_CHE_REUNION", "CHE_TAKES_WATCH"])
	eq(_move("NPC_QI", "QA:R11:QI_ARCHIVE_AFTER_REUNION", "ARCHIVE_READING_ROOM"), "epilogue_record", "refused: Qi's last record is due")
	eq(_loc("NPC_QI"), "TOWN_LIBRARY", "she stays at her desk")
	await _go("town", "x:1800")
	await _finish_from_town("held")
	await _stop()


## Qi went to the archive legally BEFORE C30 was due (pendant later). The
## imported QA save holds exactly that state: it must still finish offline.
func test_r11_01_qa_save_qi_in_archive_finishes() -> void:
	SaveManager.delete_all()
	GameState.new_game()
	Settings.values["gateway_url"] = "http://127.0.0.1:9"
	Settings.values["ai_enabled"] = false
	var f := FileAccess.open("res://tests/fixtures/save_qi_away_before_c30_60bd6ca.json", FileAccess.READ)
	check(f != null, "QA fixture present")
	check(SaveManager.import_text(f.get_as_text())["ok"], "import the QA save")
	eq(_loc("NPC_QI"), "ARCHIVE_READING_ROOM", "Qi is in the archive (legal plan, completed)")
	check(not GameState.has_flag("C30_DONE"), "C30 not done in the save")
	bot = PlaythroughBot.new()
	bot.shot_cb = func(n: String) -> void: _seen.append(n)
	add_child(bot)
	await bot.start_world()
	await bot.wait_idle()
	var qi := _body("NPC_QI")
	check(qi != null, "Qi walks into town (a body, not only a location)")
	if qi != null:
		check(absf(qi.position.x - bot.world.area.spawn_point("from_archive").x) < 160.0, "she comes in by the archive door, x=%.0f" % qi.position.x)
	check(W.en_route("NPC_QI"), "en route to her desk until she arrives")
	await _finish_from_town("qa-save")
	await _stop()


func _qi_wandered(to: String) -> void:
	await _epilogue(["CHE_ARRIVED_TOWN", "EV_CHE_REUNION", "CHE_TAKES_WATCH"])
	eq(_move("NPC_QI", "T:R11:QI_" + to, to), "", "legal before the pendant")
	await _seconds(8.0)  # Lian is in the tower core: the move ends out of view
	eq(_loc("NPC_QI"), to, "Qi is at " + to)
	eq(_plan_status("NPC_QI"), "completed", "her plan completed")
	check(GameState.commit("T:R11:PENDANT", [{"op": "milestone", "id": "PENDANT_8"}], "story", false), "rule setup: the pendant")
	check(ProposalValidator.c30_due(GameState.data), "C30 now due with Qi away")


func test_r11_01_qi_in_archive_walks_back_when_lian_returns() -> void:
	await _qi_wandered("ARCHIVE_READING_ROOM")
	await _go("town", "x:1800")
	check(_body("NPC_QI") != null and W.en_route("NPC_QI"), "seen walking back from the archive door")
	bot.shot_lines = {"C30-X-QI-AWAY": "desk_empty"}
	await _finish_from_town("archive")
	await _stop()


func test_r11_01_qi_in_square_walks_back_visibly() -> void:
	await _qi_wandered("TOWN_SQUARE")
	await _go("town", "x:1800")
	var qi := _body("NPC_QI")
	check(qi != null and qi.is_walking() and W.en_route("NPC_QI"), "she walks from the square to her desk")
	await _finish_from_town("square")
	await _stop()


func test_r11_01_qi_found_in_archive_files_there() -> void:
	await _qi_wandered("ARCHIVE_READING_ROOM")
	await _go("archive", "from_town")
	eq(_loc("NPC_QI"), "ARCHIVE_READING_ROOM", "found in the reading room, she stays")
	check(_body("NPC_QI") != null, "her body is here")
	for i in 3:  # her ending reaction may come first
		if GameState.has_flag("C30_DONE"):
			break
		check(await bot.use_npc("NPC_QI"), "talk to Qi")
	check(GameState.has_flag("C30_DONE"), "C30 with Qi in person in the reading room")
	eq(_ledger("C30:RECORD"), 1, "once")
	await _go("town", "from_archive")
	await _finish_from_town("found")
	await _stop()


func test_r11_01_library_door_says_she_is_away_without_inventing_her() -> void:
	await _qi_wandered("ARCHIVE_READING_ROOM")
	await _go("forest", "from_town")  # out of view: she goes back while Lian is away
	eq(_loc("NPC_QI"), "TOWN_LIBRARY", "back at her desk after the area change")
	check(not W.en_route("NPC_QI"), "that walk ended with the area change")
	await _stop()
	# Lian in town while Qi is still in the archive (no area change yet): the door is honest.
	await _qi_wandered("ARCHIVE_READING_ROOM")
	GameState.data["player"]["area"] = "town"
	GameState.data["player"]["spawn_tag"] = "x:1776"
	bot.world.queue_free()
	await bot.start_world()
	await bot._frames(3)
	check(W.en_route("NPC_QI"), "she walks in from the archive")
	_seen.clear()
	bot.shot_lines = {"C30-X-QI-AWAY": "away", "C30-01": "c30"}
	bot.world._library()  # the door, used before she has reached her desk
	await bot.wait_idle()
	check(_seen.has("away") and not _seen.has("c30") and not GameState.has_flag("C30_DONE"), "her desk is empty: said so, no C30 without her")
	await _finish_from_town("door-away")
	await _stop()


## A plan restored from a save that was in flight when C30 became due is
## cancelled on load; the body goes back; C30 completes once.
func test_r11_01_old_plan_in_flight_is_cancelled_on_load() -> void:
	await _epilogue(["CHE_ARRIVED_TOWN", "EV_CHE_REUNION", "CHE_TAKES_WATCH", "LING_RECORDS_HANDED"])
	await _go("town", "x:1800")
	eq(_move("NPC_QI", "T:R11:QI_NOTICE", "TOWN_NOTICE_BOARD"), "", "legal before the pendant")
	await _seconds(2.0)
	check(_body("NPC_QI").is_walking(), "Qi is walking off")
	check(GameState.commit("T:R11:PENDANT", [{"op": "milestone", "id": "PENDANT_8"}], "story", false), "rule setup: the pendant")
	var save := SaveManager.export_text()
	await _seconds(0.5)
	eq(_plan_status("NPC_QI"), "failed", "live: cancelled when C30 became due")
	eq(_plan_note("NPC_QI"), "epilogue_record", "reason recorded")
	var d := SaveCodec.decode(save)
	eq(String(d["state"]["npcs"]["NPC_QI"]["action_plan"]["status"]), "planned", "the old plan is still active in the save")
	await _reload(save)
	await _seconds(1.0)
	eq(_plan_status("NPC_QI"), "failed", "loaded: cancelled before any step commits")
	check(not GameState.has_event("T:R11:QI_NOTICE:s0"), "the move never committed")
	eq(_loc("NPC_QI"), "TOWN_LIBRARY", "Qi is recorded at her desk")
	await _finish_from_town("old-plan")
	await _stop()


## --- R11-02 -------------------------------------------------------------------

## QA repro A without the hold (no pendant yet): Qi walks off while Ling walks
## in with the records. No hand-to-hand handover until they really meet.
func test_r11_02_handover_waits_for_real_contact() -> void:
	await _epilogue(["CHE_ARRIVED_TOWN", "EV_CHE_REUNION", "CHE_TAKES_WATCH", "LING_RECORDS_HANDED"])
	await _go("town", "x:1800")
	check(GameState.commit("QA:R11:HOLD_HANDOVER_RELEASE", [{"op": "clear_flag", "key": "LING_RECORDS_HANDED"}], "story", false),
		"rule setup (as the QA probe): the handover is still to do")
	bot.world._ling_hands_records()
	var ling := _body("NPC_LING")
	check(ling != null and W.en_route("NPC_LING"), "Ling sets out for Qi")
	var lib: float = bot.world.area.location_x("NPC_LING", "TOWN_LIBRARY")
	check(await _until(func() -> bool: return absf(ling.position.x - lib) < 110.0, 1800), "Ling is close to the library")
	check(not GameState.has_flag("LING_RECORDS_HANDED"), "not yet handed over")
	eq(_move("NPC_QI", "QA:R11:QI_LEAVES_DURING_HANDOVER", "TOWN_SQUARE"), "", "Qi's own plan is legal")
	_watch("C31:HANDOVER")
	await _seconds(3.0)
	check(not GameState.has_flag("LING_RECORDS_HANDED"), "no handover while Qi is walking away")
	check(not GameState.npc("NPC_QI")["memory_event_ids"].has("C31:HANDOVER"), "no witness memory for Qi")
	check(await _until(func() -> bool: return GameState.has_flag("LING_RECORDS_HANDED"), 3600), "Ling follows and hands them over")
	eq(_loc("NPC_QI"), "TOWN_SQUARE", "Qi went to the square")
	eq(_loc("NPC_LING"), "TOWN_SQUARE", "Ling followed her there")
	check(_at_commit.has("NPC_QI") and not _at_commit["NPC_QI"]["walking"] and not _at_commit["NPC_LING"]["walking"],
		"both standing at the handover: %s" % str(_at_commit))
	check(_at_commit.has("NPC_QI") and absf(_at_commit["NPC_QI"]["x"] - _at_commit["NPC_LING"]["x"]) <= NpcDirector.CONTACT_PX,
		"side by side at the handover")
	check(GameState.npc("NPC_QI")["memory_event_ids"].has("C31:HANDOVER"), "Qi's memory is now true")
	eq(_ledger("C31:HANDOVER"), 1, "once")
	await _stop()


## QA repro B: Ling walks away (ordinary MOVE), Qi's SHARE must not reach her.
func test_r11_02_share_needs_contact() -> void:
	await _resolved("STABILIZE", "TOWN_LIBRARY", 50, POST_FREE)
	await _go("town", "x:1800")
	eq(_move("NPC_LING", "QA:R11:LING_ORDINARY_MOVE", "TOWN_NOTICE_BOARD"), "", "Ling's plan is legal")
	await _seconds(4.0)
	check(_body("NPC_LING").is_walking(), "Ling is walking")
	eq(_plan_status("NPC_LING"), "planned", "her own move is not cancelled by its own movement")
	var share := _plan("NPC_QI", "QA:R11:QI_SHARE_TO_WALKING_LING", "EV_QI_RECORD",
		[{"action_id": "SHARE_CLAIM", "target_id": "NPC_LING", "claim_id": "CLAIM_CHE_MISSING"}])
	eq(_propose("NPC_QI", share), "", "the SHARE is legal when proposed")
	await _seconds(1.0)
	check(not GameState.has_event("QA:R11:QI_SHARE_TO_WALKING_LING:s0"), "not told while she walks away")
	check(await _until(func() -> bool: return _plan_status("NPC_LING") == "completed", 1800), "Ling's move completed (not cancelled)")
	check(await _until(func() -> bool: return _plan_status("NPC_QI") == "failed", 60 * 32), "the SHARE times out apart")
	eq(_plan_note("NPC_QI"), "target_not_present", "reason")
	eq(GameState.npc("NPC_LING")["received_claims"].size(), 0, "Ling received nothing")
	# Positive: Qi walks over to her, then tells her (reported claim, sender Qi).
	var p := _plan("NPC_QI", "T:R11:QI_GOES_AND_SHARES", "EV_QI_RECORD", [
		{"action_id": "MOVE_TO_KNOWN_LOCATION", "target_id": "TOWN_NOTICE_BOARD"},
		{"action_id": "SHARE_CLAIM", "target_id": "NPC_LING", "claim_id": "CLAIM_CHE_MISSING"}])
	eq(_propose("NPC_QI", p), "", "move-then-share is legal")
	_watch("T:R11:QI_GOES_AND_SHARES:s1")
	check(await _until(func() -> bool: return _plan_status("NPC_QI") == "completed", 2400), "Qi walked over and told her")
	check(_at_commit.has("NPC_QI") and absf(_at_commit["NPC_QI"]["x"] - _at_commit["NPC_LING"]["x"]) <= NpcDirector.CONTACT_PX
		and not _at_commit["NPC_QI"]["walking"], "together when told: %s" % str(_at_commit))
	var rc: Array = GameState.npc("NPC_LING")["received_claims"]
	check(rc.size() == 1 and rc[0]["claim_type"] == "reported_claim" and rc[0]["sender"] == "NPC_QI" and rc[0]["origin"] == "NPC_QI",
		"a report from Qi, not a fact: %s" % str(rc))
	# Replays: the same admission or step event cannot apply twice.
	check(not GameState.commit("T:R11:QI_GOES_AND_SHARES:ADMIT", [], "ai", false), "duplicate admission refused")
	eq(_ledger("T:R11:QI_GOES_AND_SHARES:s1"), 1, "the SHARE step once")
	await _stop()


## In transit (either party, own plan MOVE or authored walk) is never contact.
func test_r11_02_moving_state_rules() -> void:
	GameState.new_game()
	GameState.commit("T", [{"op": "set_flag", "key": "MEET_LING"}, {"op": "set_flag", "key": "QUEST_INVESTIGATIONS_OPEN"},
		{"op": "npc_location", "npc": "NPC_LING", "location": "TOWN_LIBRARY"}], "story", false)
	NpcDirector.area = null
	check(NpcDirector.in_contact("NPC_LING", "NPC_QI"), "offscreen, both recorded at the library, nobody moving")
	var v: Dictionary = ProposalValidator.validate_plan(GameState.data, "NPC_LING",
		{"event_id": "T:M", "template_id": "EV_LING_NOTE", "steps": [{"action_id": "MOVE_TO_KNOWN_LOCATION", "target_id": "TOWN_SQUARE"}]})
	GameState.commit("T:M:ADMIT", v["ops"], "ai", false)
	check(ProposalValidator.moving(GameState.data, "NPC_LING"), "an active MOVE step = in transit")
	check(not NpcDirector.in_contact("NPC_LING", "NPC_QI"), "so no contact, although still recorded at the library")
	check(not NpcDirector.in_contact("NPC_QI", "NPC_LING"), "either side")
	eq(ProposalValidator.story_hold(GameState.data, "NPC_LING"), "", "her own move is not a story hold")
	GameState.commit("T:EN", [{"op": "set_flag", "key": "EN_ROUTE:NPC_QI:TOWN_SQUARE"}], "story", false)
	check(ProposalValidator.moving(GameState.data, "NPC_QI"), "an authored walk = in transit")


## Story takeover cancels an old ordinary plan without undoing the new walk.
func test_r11_02_takeover_cancel_keeps_the_story_walk() -> void:
	await _resolved("STABILIZE", "TOWN_NOTICE_BOARD", 50, ["PENDANT_8"])
	GameState.commit("T:CHE", [{"op": "npc_location", "npc": "NPC_CHE", "location": "TOWN_SQUARE"}], "story", false)
	await _go("town", "x:1300")
	eq(_move("NPC_LING", "T:R11:LING_TO_LIB", "TOWN_LIBRARY"), "", "Ling's own plan")
	await _seconds(1.5)
	var ling := _body("NPC_LING")
	check(ling.is_walking() and ling._target_location == "TOWN_LIBRARY", "walking to the library")
	check(GameState.commit("T:R11:CHE_HOME", [{"op": "set_flag", "key": "CHE_ARRIVED_TOWN"}], "story", false), "rule setup: A-Che is home")
	bot.world._ling_leg()  # the story sends her to the square
	await _seconds(0.5)
	eq(_plan_status("NPC_LING"), "failed", "the old plan is cancelled")
	eq(_plan_note("NPC_LING"), "epilogue_duty", "reason")
	eq(_loc("NPC_LING"), "TOWN_SQUARE", "the story walk stands")
	check(ling.is_walking() and ling._target_location == "TOWN_SQUARE", "the body follows the story walk, not the old plan's way back")
	check(await _until(func() -> bool: return not W.en_route("NPC_LING"), 1800), "she arrives at the square")
	check(absf(ling.position.x - bot.world.area.location_x("NPC_LING", "TOWN_SQUARE")) <= 2.0, "at the square anchor")
	await _stop()


## A plan in flight saved and loaded restarts from its origin and commits once.
func test_r11_02_saved_move_restarts_and_commits_once() -> void:
	await _resolved("STABILIZE", "TOWN_LIBRARY", 50, POST_FREE)
	await _go("town", "x:1300")
	eq(_move("NPC_LING", "T:R11:LING_SAVE", "TOWN_NOTICE_BOARD"), "", "legal")
	await _seconds(2.0)
	var save := SaveManager.export_text()
	await _reload(save)
	await _seconds(0.2)
	var ling := _body("NPC_LING")
	check(ling != null and ling.is_walking(), "she sets out again")
	check(absf(ling.position.x - bot.world.area.location_x("NPC_LING", "TOWN_LIBRARY")) < 40.0, "from her recorded origin")
	check(await _until(func() -> bool: return _plan_status("NPC_LING") == "completed", 1800), "completed")
	eq(_ledger("T:R11:LING_SAVE:s0"), 1, "the move committed once")
	await _stop()


## --- R11-05 -------------------------------------------------------------------

func test_r11_05_visible_qi_walks_out_to_the_archive() -> void:
	await _resolved("STABILIZE", "TOWN_LIBRARY", 50, POST_FREE)
	await _go("town", "x:1800")
	eq(_move("NPC_QI", "QA:R11:VISIBLE_QI_ARCHIVE", "ARCHIVE_READING_ROOM"), "", "legal")
	await _seconds(0.5)
	var qi := _body("NPC_QI")
	check(qi != null and qi.is_walking(), "she sets out at once (no endless 'planned')")
	var door: float = bot.world.area.tile_x_pos(58.0)
	check(await _until(func() -> bool: return _body("NPC_QI") == null, 900), "she walks out through the archive door")
	check(not NpcDirector.present_npcs.has("NPC_QI"), "no longer present here")
	eq(_loc("NPC_QI"), "TOWN_LIBRARY", "still recorded at the origin while between")
	check(await _until(func() -> bool: return _plan_status("NPC_QI") == "completed", 900), "the move completes out of view")
	eq(_loc("NPC_QI"), "ARCHIVE_READING_ROOM", "in the reading room")
	check(door > 0.0, "door x %.0f" % door)
	await _go("archive", "from_town")
	check(_body("NPC_QI") != null, "and she is there when Lian enters")
	await _stop()


func test_r11_05_arrival_in_the_current_area_has_a_body() -> void:
	await _resolved("STABILIZE", "TOWN_LIBRARY", 50, POST_FREE)
	await _go("archive", "from_town")
	check(_body("NPC_QI") == null, "Qi is in town")
	eq(_move("NPC_QI", "T:R11:QI_COMES_DOWN", "ARCHIVE_READING_ROOM"), "", "legal")
	await _seconds(5.0)
	check(_body("NPC_QI") == null, "on her way (out of view)")
	check(await _until(func() -> bool: return _body("NPC_QI") != null, 300), "she walks in")
	var qi := _body("NPC_QI")
	check(absf(qi.position.x - bot.world.area.spawn_point("from_town").x) < 80.0, "through the town door, x=%.0f" % qi.position.x)
	check(not GameState.has_event("T:R11:QI_COMES_DOWN:s0"), "not committed before she gets there")
	check(await _until(func() -> bool: return _plan_status("NPC_QI") == "completed", 900), "arrives")
	check(absf(qi.position.x - bot.world.area.location_x("NPC_QI", "ARCHIVE_READING_ROOM")) <= 2.0, "standing at the reading room")
	check(NpcDirector.present_npcs.has("NPC_QI"), "present")
	check(await bot.use_npc("NPC_QI"), "and Lian can talk to her")
	await _stop()


## Lian follows into the destination while the walker is between areas: the
## step restarts from the origin (deterministic) and she walks in.
func test_r11_05_lian_changes_area_mid_journey() -> void:
	await _resolved("STABILIZE", "TOWN_LIBRARY", 50, POST_FREE)
	await _go("town", "x:1800")
	eq(_move("NPC_QI", "T:R11:QI_MID", "ARCHIVE_READING_ROOM"), "", "legal")
	check(await _until(func() -> bool: return _body("NPC_QI") == null, 900), "she left town")
	await _go("archive", "from_town")
	check(await _until(func() -> bool: return _plan_status("NPC_QI") == "completed", 1200), "the move completes")
	check(_body("NPC_QI") != null, "with a body in the reading room")
	eq(_ledger("T:R11:QI_MID:s0"), 1, "once")
	await _stop()


## Cancelled after the body already left: it turns back into view.
func test_r11_05_cancel_after_leaving_turns_back() -> void:
	await _resolved("STABILIZE", "TOWN_LIBRARY", 50, ["CHE_ARRIVED_TOWN", "EV_CHE_REUNION", "CHE_TAKES_WATCH", "LING_RECORDS_HANDED"])
	await _go("town", "x:1300")
	eq(_move("NPC_QI", "T:R11:QI_CANCEL", "ARCHIVE_READING_ROOM"), "", "legal before the pendant")
	check(await _until(func() -> bool: return _body("NPC_QI") == null, 900), "she left through the archive door")
	check(GameState.commit("T:R11:PENDANT", [{"op": "milestone", "id": "PENDANT_8"}], "story", false), "rule setup: the pendant (C30 due)")
	check(await _until(func() -> bool: return _plan_status("NPC_QI") == "failed", 120), "cancelled")
	check(await _until(func() -> bool: return _body("NPC_QI") != null, 120), "she comes back in")
	var qi := _body("NPC_QI")
	check(absf(qi.position.x - bot.world.area.spawn_point("from_archive").x) < 80.0, "by the archive door")
	check(await _until(func() -> bool: return not qi.is_walking(), 900), "and walks back to her desk")
	check(absf(qi.position.x - bot.world.area.location_x("NPC_QI", "TOWN_LIBRARY")) <= 2.0, "at the library")
	eq(_loc("NPC_QI"), "TOWN_LIBRARY", "recorded there")
	await _finish_from_town("cancel")
	await _stop()


## No route between areas -> refused (bodies never teleport).
func test_r11_05_routes_are_real_links() -> void:
	eq(NpcRoutes.path("town", "archive"), ["archive"], "town -> archive")
	eq(NpcRoutes.path("tower_inner", "town"), ["tower", "forest", "town"], "through the tower and the forest (R23)")
	eq(NpcRoutes.entry_from("town", "ARCHIVE_READING_ROOM")["spawn"], "from_archive", "entry from the archive")
	eq(NpcRoutes.entry_from("town", "TOWER_WATCH_ROOM")["spawn"], "from_forest", "from the tower: in through the east gate")
	eq(NpcRoutes.entry_from("tower", "TOWN_SQUARE")["spawn"], "from_forest", "to the tower: up the tower road out of the forest")
	eq(NpcRoutes.exit_toward("town", "ARCHIVE_READING_ROOM")["tile_x"], 58, "the archive door")
	eq(NpcRoutes.path("town", "dream"), [], "no link into the dream")


## Found while building the visible loop: a note left earlier was only drawn
## after the next state change, so a loaded save showed none.
func test_notes_are_there_when_a_save_is_loaded() -> void:
	await _resolved("STABILIZE", "TOWN_LIBRARY", 50, POST_FREE)
	check(GameState.commit("T:R11:NOTE", [{"op": "leave_note", "id": "T:R11:NOTE", "npc": "NPC_LING", "location": "TOWN_LIBRARY"}], "story", false),
		"rule setup: a note at the library")
	GameState.data["player"]["area"] = "town"
	GameState.data["player"]["spawn_tag"] = ""
	GameState.data["player"]["position"] = [1500, 448]
	await _reload(SaveManager.export_text())
	await bot._frames(2)
	check(bot.world.area.has_node("Note_T_R11_NOTE"), "the note is drawn on load")
	await _stop()
