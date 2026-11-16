extends "res://tests/epilogue_case.gd"
## S04 own words and Ling away, the kept-promise telling, earned willingness.
## Town state is rule setup (labelled commits); scenes run in the real World.
## The natural routes (no injected trust) are in test_playthrough.gd.


## In town with one verified route, Ling met and invited to the library.
func _town(ling_loc: String, extra: Array = [], promised: bool = true) -> void:
	SaveManager.delete_all()
	GameState.new_game()
	Settings.values["gateway_url"] = "http://127.0.0.1:9"
	Settings.values["ai_enabled"] = false
	var ops: Array = [{"op": "set_flag", "key": "CLASS_2"}, {"op": "set_player", "key": "class_id", "value": "WARRIOR"},
		{"op": "set_flag", "key": "MEET_LING"}, {"op": "meet_npc", "npc": "NPC_LING"}, {"op": "set_flag", "key": "ARRIVAL_NOTICE_SEEN"},
		{"op": "set_flag", "key": "C01_STALL_SEEN"}, {"op": "set_flag", "key": "QUEST_INVESTIGATIONS_OPEN"},
		{"op": "npc_location", "npc": "NPC_LING", "location": ling_loc}]
	if promised:
		ops.append({"op": "set_flag", "key": "PROMISED_LING_HELP"})
	for f in extra:
		ops.append({"op": "set_flag", "key": f})
	check(GameState.commit("SETUP", ops, "story", false), "setup")
	GameState.commit("TEST:E_F", [{"op": "add_evidence", "id": "E_F", "source": "test setup"}], "story", false)
	GameState.data["player"]["area"] = "town"
	GameState.data["player"]["position"] = []
	GameState.data["player"]["spawn_tag"] = "x:600"
	bot = PlaythroughBot.new()
	bot.shot_cb = func(n: String) -> void: _seen.append(n)
	add_child(bot)
	await bot.start_world()
	await bot.wait_idle()


func _trust() -> int:
	return int(GameState.npc("NPC_LING")["trust_hidden"])


## Library at night, stay, then "in my own words" (option 5) with `text`.
func _own_words(text: String, picks: Array) -> void:
	await _town("TOWN_LIBRARY", ["S04_INVITED"])
	check(bot.world._s04_pending(), "S04 pending")
	bot.text_answers = [text]
	check(await bot.use_npc("NPC_LING", [0, 4] + picks), "S04 at the library")
	await bot.wait_idle()


func test_s04_intent_matcher_is_deterministic() -> void:
	var W2 := load("res://scenes/world/world.gd")
	eq(W2.s04_intent("Yes. I'm afraid too."), "A", "honest fear")
	eq(W2.s04_intent("我也会害怕"), "A", "honest fear (zh)")
	eq(W2.s04_intent("I'll stay with you until the lamp goes out"), "B", "staying")
	eq(W2.s04_intent("Let's write down every lead with a time and a source"), "C", "practical")
	eq(W2.s04_intent("I can't promise anything."), "D", "distant")
	eq(W2.s04_intent("I'm not afraid of anything"), "D", "negated fear is not honesty about fear")
	eq(W2.s04_intent("purple elephants"), "", "no match")
	eq(W2.s04_intent(""), "", "empty")


func test_s04_own_words_confirmed_plays_the_authored_branch() -> void:
	var t0 := 40
	await _own_words("Honestly? Yes, I'm afraid of those blanks.", [0])  # confirm the match
	check(GameState.has_flag("S04_RESPONSE_A") and GameState.has_flag("S04_OWN_WORDS"), "matched to the honest answer and confirmed")
	check(GameState.has_flag("LING_LIBRARY_NIGHT"), "the night is committed")
	eq(_trust(), t0 + 3, "the same authored +3, once")
	eq(_ledger("S04:RESPONSE"), 1, "one response")
	check(GameState.npc("NPC_LING")["memory_event_ids"].has("S04:RESPONSE"), "Ling remembers the answer (authored summary)")
	for m in GameState.npc("NPC_LING")["memories"]:
		check(not String(m["summary"]).contains("Honestly?"), "the typed text is not stored as Ling's memory")
	await _stop()


func test_s04_own_words_rejected_match_or_no_match_falls_back_to_choices() -> void:
	await _own_words("I'll stay with you.", [1, 2])  # match B rejected, then choose C
	check(GameState.has_flag("S04_RESPONSE_C") and not GameState.has_flag("S04_RESPONSE_B"), "the player's own choice wins")
	check(not GameState.has_flag("S04_OWN_WORDS"), "not recorded as own words")
	await _stop()
	await _own_words("purple elephants", [3])  # no match -> the four choices -> distant
	check(GameState.has_flag("S04_RESPONSE_D") and GameState.has_flag("LING_LIBRARY_NIGHT"), "no match: chose distant; the night still happens")
	eq(_trust(), 40, "distant answer: no trust gain, no penalty")
	await _stop()
	await _own_words("", [1])  # Esc / empty
	check(GameState.has_flag("S04_RESPONSE_B"), "Esc returns to the choices")
	await _stop()


## Ling away from town on the first return: truthful note, no invented scene,
## routes stay open; the invitation comes when she is back.
func test_s04_when_ling_is_away() -> void:
	await _town("TOWER_FORECOURT")
	check(GameState.has_flag("S04_LING_AWAY"), "her absence is noted once")
	check(not GameState.has_flag("S04_INVITED"), "no invitation from someone who is not here")
	check(GameState.data["world"]["journal_hints"].has("NOTE_S04_LING_AWAY"), "journal note")
	check(bot.world.area.interactables.has("to_forest") or bot.world.area.interactables.has("to_mine"), "investigation exits stay available")
	check(not bot.world.area.npcs.has("NPC_LING"), "Ling's body is not invented in town")
	GameState.commit("T:LING_BACK", [{"op": "npc_location", "npc": "NPC_LING", "location": "TOWN_NOTICE_BOARD"}], "story", false)
	await _go("town", "x:600")
	check(GameState.has_flag("S04_INVITED"), "invited once she is back in town")
	eq(_ledger("S04:LING_AWAY"), 1, "the absence note once")
	await _stop()


## The pre-tower fallback while Ling is away: said once, the tower is not held up.
func test_s04_fallback_when_ling_is_away() -> void:
	await _town("TOWER_FORECOURT", ["C20_LINKED", "TOWER_ACCESS_READY"])
	GameState.commit("TEST:E_M", [{"op": "add_evidence", "id": "E_M", "source": "test setup"}], "story", false)
	_seen.clear()
	bot.shot_lines = {"S04-X-AWAY-FALLBACK": "away"}
	check(await bot.walk_to(bot.tile_x(104)), "to the tower road")
	check(await bot.use_id("tower_road"), "tower road")
	check(await bot.wait_area("tower"), "on to the tower without her")
	check(_seen.has("away") and GameState.has_flag("S04_FALLBACK_AWAY"), "told truthfully that Ling is away")
	check(not GameState.has_flag("LING_LIBRARY_NIGHT"), "no night invented")
	await _stop()


## Telling Ling in town after the rescue: once, +6 after the C02 promise.
func test_telling_ling_in_town_keeps_the_promise_once() -> void:
	await _town("TOWN_NOTICE_BOARD", ["RESCUE_5", "S04_INVITED", "S04_DECLINED"])
	eq(_trust(), 40, "start")
	check(await bot.use_npc("NPC_LING"), "talk to Ling")
	check(GameState.has_flag("LING_KNOWS_CHE_ALIVE") and GameState.has_flag("LING_PROMISE_KEPT"), "told; the promise kept")
	eq(_trust(), 46, "+6 for the kept promise")
	var rc: Array = GameState.npc("NPC_LING")["received_claims"]
	check(rc.size() == 1 and rc[0]["claim"] == "CLAIM_CHE_ALIVE" and rc[0]["sender"] == "PLAYER" and rc[0]["claim_type"] == "reported_claim",
		"a report from Lian, not a first-hand fact")
	check(not GameState.npc("NPC_LING")["known_claims"].has("CLAIM_CHE_ALIVE"), "she has not seen him herself")
	check(not KnowledgeFilter.knows(GameState.data, "NPC_QI", "RESCUE_5"), "Qi was not told")
	check(KnowledgeFilter.knows(GameState.data, "NPC_LING", "RESCUE_5"), "Ling was")
	check(await bot.use_npc("NPC_LING"), "talk again")
	eq(_trust(), 46, "no repeat")
	eq(_ledger("LING:PROMISE_KEPT"), 1, "once")
	await _stop()


func test_telling_without_the_promise_is_smaller() -> void:
	await _town("TOWN_NOTICE_BOARD", ["RESCUE_5", "S04_INVITED", "S04_DECLINED"], false)
	check(await bot.use_npc("NPC_LING"), "talk to Ling")
	eq(_trust(), 43, "+3 for the news alone")
	check(GameState.has_flag("LING_TOLD_CHE_ALIVE") and not GameState.has_flag("LING_PROMISE_KEPT"), "no promise to keep")
	await _stop()


## Attending the reunion counts once inside the reunion's own event; skipping
## costs nothing. Willingness then follows from the earned total.
func test_reunion_attended_grows_trust_once_and_willingness_is_earned() -> void:
	await _resolved("STABILIZE", "TOWN_SQUARE", 49, ["PENDANT_8", "CHE_ARRIVED_TOWN", "CHE_RESTED_1", "CHE_RESTED_2", "LING_LIBRARY_NIGHT", "S04_RESPONSE_A"])
	GameState.commit("T:CHE", [{"op": "npc_location", "npc": "NPC_CHE", "location": "TOWN_SQUARE"}], "story", false)
	GameState.data["player"]["area"] = "town"
	GameState.data["player"]["spawn_tag"] = "x:1300"
	bot.choices = [0]
	await bot.start_world()
	await _await_reunion()
	eq(_trust(), 55, "49 + 6 for standing with them")
	check(GameState.npc("NPC_LING")["memory_event_ids"].has("C28:LIAN_THERE"), "she remembers Lian was there")
	check(W.ling_willing(), "willing: 55 with the rainy night")
	await _go("town", "x:1300")
	eq(_trust(), 55, "nothing repeats")
	await _stop()
	await _resolved("STABILIZE", "TOWN_SQUARE", 49, ["PENDANT_8", "CHE_ARRIVED_TOWN", "CHE_RESTED_1", "CHE_RESTED_2", "LING_LIBRARY_NIGHT"])
	GameState.commit("T:CHE", [{"op": "npc_location", "npc": "NPC_CHE", "location": "TOWN_SQUARE"}], "story", false)
	GameState.data["player"]["area"] = "town"
	GameState.data["player"]["spawn_tag"] = "x:1300"
	bot.choices = [1]
	await bot.start_world()
	await _await_reunion()
	eq(_trust(), 49, "skipping costs nothing")
	check(not W.ling_willing(), "not willing on less")
	await _stop()


func test_thresholds_need_context_not_only_numbers() -> void:
	GameState.new_game()
	GameState.data["npcs"]["NPC_LING"]["trust_hidden"] = 55
	check(not W.ling_willing(), "55 without the rainy night is not enough")
	GameState.commit("T", [{"op": "set_flag", "key": "LING_LIBRARY_NIGHT"}], "story", false)
	check(W.ling_willing(), "55 with the night")
	GameState.commit("T2", [{"op": "set_flag", "key": "LING_RECORDS_HANDED"}, {"op": "set_flag", "key": "CHE_TAKES_WATCH"}], "story", false)
	check(not W.ling_proposes(), "she does not propose without having seen Lian stand by them")
	GameState.commit("T3", [{"op": "set_flag", "key": "C28_ATTENDED"}], "story", false)
	check(W.ling_proposes(), "with the reunion attended she may propose")
	check(not W.tender_context(), "tenderness needs the night answered honestly or by staying")
	GameState.commit("T4", [{"op": "set_flag", "key": "S04_RESPONSE_C"}], "story", false)
	check(not W.tender_context(), "a practical answer is not shared feeling")
	GameState.commit("T5", [{"op": "set_flag", "key": "S04_RESPONSE_B"}], "story", false)
	check(W.tender_context(), "staying with her is")
