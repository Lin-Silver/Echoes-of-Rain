extends TestCase
## Round 5 content rules: C00 dream (play / skip / old saves), S04 trigger
## matrix, C20 linkage idempotence, Gu disclosure gating and the tower node.
## World-level tests drive the real World scene through PlaythroughBot; route
## evidence is set up by commits here only where a rule (not a route) is tested.

const OLD_SAVE := "res://tests/fixtures/save_forest_milestone_4f0e540.json"

var bot: PlaythroughBot


func _start(prologue: bool = false) -> void:
	SaveManager.delete_all()
	GameState.new_game(prologue)
	Settings.values["gateway_url"] = "http://127.0.0.1:9"
	bot = PlaythroughBot.new()
	add_child(bot)
	await bot.start_world()


func _stop() -> void:
	if is_instance_valid(bot.world):
		bot.world.queue_free()
	bot.queue_free()
	SaveManager.delete_all()
	Settings.values["ai_enabled"] = true
	await get_tree().process_frame


## Town state right after C04 (as the real C01-C04 scenes leave it).
func _town_ready_state() -> void:
	GameState.commit("SETUP", [{"op": "set_flag", "key": "MEET_LING"}, {"op": "set_flag", "key": "ARRIVAL_NOTICE_SEEN"},
		{"op": "set_flag", "key": "C01_STALL_SEEN"},
		{"op": "set_flag", "key": "QUEST_INVESTIGATIONS_OPEN"}, {"op": "set_flag", "key": "CLASS_2"},
		{"op": "set_flag", "key": "FIRST_BELL_ANOMALY"}, {"op": "meet_npc", "npc": "NPC_LING"},
		{"op": "meet_npc", "npc": "NPC_QI"}, {"op": "set_player", "key": "class_id", "value": "WARRIOR"}], "story", false)


func _evidence(e: String) -> void:
	GameState.commit("TEST:" + e, [{"op": "add_evidence", "id": e, "source": "test setup"}], "story", false)


# --- C00 ------------------------------------------------------------------------------

func test_c00_dream_is_playable_and_commits_once() -> void:
	await _start(true)
	eq(String(bot.world.area.def["id"]), "dream", "a new game opens in the dream")
	bot.choices = [0]
	await bot.walk_to(bot.tile_x(5))
	await bot.wait_idle()
	check(GameState.has_flag("C00_STARTED") and not GameState.has_flag("DREAM_0"), "dream begun, not yet committed")
	check(await bot.use_id("instrument"), "first touch")
	check(GameState.has_flag("C00_FIRST_TOUCH") and not GameState.has_flag("DREAM_0"), "first touch fails, no commit")
	check(await bot.use_id("instrument"), "second touch: pendant")
	check(await bot.wait_area("town"), "woke up and reached town")
	check(GameState.has_flag("DREAM_0") and GameState.has_flag("PENDANT_SEEN"), "DREAM_0 + pendant_seen")
	eq(GameState.data["event_ledger"]["applied_event_ids"].count("C00:DREAM"), 1, "DREAM_0 committed exactly once")
	eq(GameState.data["player"]["class_id"], "UNCHOSEN", "no class before C04")
	check(not GameState.has_flag("ARRIVE_1"), "C01 still ahead")
	await _stop()


func test_c00_skip_commits_once_and_goes_to_town() -> void:
	await _start(true)
	bot.choices = [1]
	await bot.walk_to(bot.tile_x(5))
	check(await bot.wait_area("town"), "skip goes straight to town")
	check(GameState.has_flag("DREAM_0"), "skipping still commits DREAM_0")
	check(not GameState.has_flag("C00_FIRST_TOUCH"), "skipped scene left no interaction flags")
	eq(GameState.data["event_ledger"]["applied_event_ids"].count("C00:DREAM"), 1, "once")
	check(not GameState.commit("C00:DREAM", [{"op": "milestone", "id": "DREAM_0"}], "story", false), "replaying the commit is refused")
	await _stop()


func test_c00_not_forced_on_old_saves() -> void:
	var d := SaveCodec.decode(FileAccess.open(OLD_SAVE, FileAccess.READ).get_as_text())
	check(d["ok"], "fixture decodes")
	GameState.load_state(d["state"])
	check(not GameState.has_flag("DREAM_0"), "old save has no DREAM_0")
	bot = PlaythroughBot.new()
	add_child(bot)
	await bot.start_world()
	await bot.wait_idle()
	eq(String(bot.world.area.def["id"]), "town", "old save resumes in town, not in the dream")
	eq(GameState.data["player"]["class_id"], "WARRIOR", "class kept")
	check(GameState.has_flag("E_F_VERIFIED"), "evidence kept")
	check(not GameState.has_flag("DREAM_0"), "the dream is not replayed or invented")
	await _stop()


# --- S04 matrix ---------------------------------------------------------------------------

func _s04_after(evidence: String, ai_on: bool, accept: bool) -> void:
	await _start()
	Settings.values["ai_enabled"] = ai_on
	_town_ready_state()
	_evidence(evidence)
	# The Qi-Gu argument (S03) is not under test here; it would answer first.
	GameState.commit("TEST:NO_S03", [{"op": "set_flag", "key": "S03_DONE"}], "story", false)
	await bot.start_world()  # "return to town" with the first evidence
	await bot.wait_idle()
	check(GameState.has_flag("S04_INVITED"), "invited after first evidence " + evidence)
	eq(GameState.npc("NPC_LING")["location_id"], "TOWN_LIBRARY", "Ling went to the library")
	await bot._frames(60 * 20)  # she walks there (visible, no teleport)
	var n: Npc = bot.world.area.npcs["NPC_LING"]
	check(absf(n.position.x - bot.world.area.location_x("NPC_LING", "TOWN_LIBRARY")) < 4.0, "Ling's body is at the library")
	check(await bot.use_id("library_door", [0, 1] if accept else [1]), "library")
	eq(GameState.has_flag("LING_LIBRARY_NIGHT"), accept, "night only if accepted")
	eq(GameState.data["world"]["evidence_ids"], [evidence], "S04 grants no evidence")
	await bot.start_world()  # a second return to town
	await bot.wait_idle()
	eq(GameState.data["event_ledger"]["applied_event_ids"].count("S04:INVITE"), 1, "invitation only once")
	await _stop()


func test_s04_after_mine_evidence_ai_off() -> void:
	await _s04_after("E_M", false, true)


func test_s04_after_archive_evidence_declined() -> void:
	await _s04_after("E_S", true, false)
	check(GameState.has_flag("S04_DECLINED"), "decline recorded")


func test_s04_not_offered_when_ling_is_away() -> void:
	await _start()
	_town_ready_state()
	_evidence("E_F")
	_evidence("E_M")
	GameState.commit("TEST:LING_AWAY", [{"op": "npc_location", "npc": "NPC_LING", "location": "TOWER_FORECOURT"}], "story", false)
	await bot.start_world()
	await bot.wait_idle()
	check(not GameState.has_flag("S04_INVITED"), "no invitation while Ling is not in town")
	check(not bot.world.area.npcs.has("NPC_LING"), "no Ling body in town")
	check(GameState.has_flag("C20_LINKED"), "C20 linkage still runs (public map)")
	check(await bot.town_to_tower(), "east gate, forest, tower road")
	check(not GameState.has_flag("S04_FALLBACK_OFFERED"), "fallback not offered without Ling in town")
	check(await bot.wait_area("tower"), "tower reached")
	eq(bot.world.area.npcs.has("NPC_LING"), true, "Ling is at the forecourt by her state")
	await _stop()


func test_s04_invite_survives_save_and_reload() -> void:
	await _start()
	_town_ready_state()
	_evidence("E_F")
	await bot.start_world()
	await bot.wait_idle()
	check(GameState.has_flag("S04_INVITED"), "invited")
	check(SaveManager.save_game("test"), "save")
	GameState.new_game()
	check(SaveManager.load_game()["ok"], "reload")
	await bot.start_world()
	await bot.wait_idle()
	check(GameState.has_flag("S04_INVITED") and not GameState.has_flag("LING_LIBRARY_NIGHT"), "invitation pending after reload")
	await bot._frames(60 * 20)
	check(await bot.use_id("library_door", [0, 2]), "accept after reload")
	check(GameState.has_flag("LING_LIBRARY_NIGHT"), "night after reload")
	await _stop()


# --- C20 / Gu / tower -----------------------------------------------------------------------

func test_c20_runs_once_even_when_gather3_already_committed() -> void:
	await _start()
	_town_ready_state()
	_evidence("E_F")
	_evidence("E_M")
	check(GameState.has_flag("GATHER_3"), "GATHER_3 auto-committed by the rules")
	var coins := int(GameState.data["player"]["currency"])
	var inv: Dictionary = GameState.data["player"]["inventory"].duplicate()
	bot.choices = []
	await bot.start_world()
	await bot.wait_idle()
	check(GameState.has_flag("C20_LINKED") and GameState.has_flag("TOWER_ACCESS_READY"), "C20 played although GATHER_3 existed")
	check(GameState.has_flag("C20_PAIR_E_F_E_M"), "linked the pair the player chose")
	eq(int(GameState.data["player"]["currency"]), coins, "no reward")
	eq(GameState.data["player"]["inventory"], inv, "no items")
	check(not GameState.has_flag("E_S_VERIFIED"), "third route not auto-completed")
	var rev := GameState.story_revision()
	await bot.start_world()
	await bot.wait_idle()
	eq(GameState.data["event_ledger"]["applied_event_ids"].count("C20:LINKED"), 1, "C20 once")
	check(GameState.story_revision() - rev <= 1, "a second return commits nothing for C20")
	await _stop()


func test_tower_road_needs_two_evidence_classes() -> void:
	await _start()
	_town_ready_state()
	_evidence("E_S")
	await bot.start_world()
	await bot.wait_idle()
	bot.choices = [1]  # decline the S04 fallback if it comes up
	check(await bot.use_id("to_forest"), "east gate")
	check(await bot.wait_area("forest"), "the forest itself is open")
	check(not await bot.forest_to_tower(), "tower road at the forest's end")
	await bot._frames(10)
	eq(String(bot.world.area.def["id"]), "forest", "one evidence class: the road stays closed")
	check(not GameState.has_flag("C20_LINKED"), "no linkage with one class")
	await _stop()


func test_gu_disclosure_gates() -> void:
	GameState.new_game()
	var s := GameState.data
	s["npcs"]["NPC_GU"]["trust_hidden"] = 40
	check(not ProposalValidator.can_disclose(s, "NPC_GU", "CLAIM_GU_SIMPLIFIED_CIRCUIT"), "no story condition: refused")
	s["world"]["flags"]["E_M_VERIFIED"] = true
	check(ProposalValidator.can_disclose(s, "NPC_GU", "CLAIM_GU_SIMPLIFIED_CIRCUIT"), "knows + trust 40 + evidence: allowed")
	s["npcs"]["NPC_GU"]["trust_hidden"] = 39
	check(not ProposalValidator.can_disclose(s, "NPC_GU", "CLAIM_GU_SIMPLIFIED_CIRCUIT"), "trust 39: refused")
	s["npcs"]["NPC_GU"]["trust_hidden"] = 80
	s["npcs"]["NPC_GU"]["known_claims"].erase("CLAIM_GU_SIMPLIFIED_CIRCUIT")
	check(not ProposalValidator.can_disclose(s, "NPC_GU", "CLAIM_GU_SIMPLIFIED_CIRCUIT"), "cannot disclose what he does not know")


func test_archive_and_tower_saves_round_trip() -> void:
	for area_id in ["archive", "tower", "dream"]:
		GameState.new_game()
		GameState.data["player"]["area"] = area_id
		GameState.data["player"]["position"] = [200, 448]
		var d := SaveCodec.decode(SaveCodec.encode(GameState.data))
		check(d["ok"], "save in %s validates: %s" % [area_id, String(d["error"])])
