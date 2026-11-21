extends TestCase
## Round 21: optional character events N01-N06 (Chapter_01_Full_Script.md,
## user request 2026-11-19). Data checks against the script, then each event
## played in the real World with the scripted bot (rule setup by labelled
## commits; every step after that is a real talk or interaction).

const W := preload("res://scenes/world/world.gd")
const FILE := "res://data/dialogue/n01_n06_optional.json"
const SPEAKERS := {"铃": "NPC_LING", "璃安": "PC_LIAN", "祈": "NPC_QI", "岩": "NPC_YAN", "黎": "NPC_LI", "顾": "NPC_GU", "阿澈": "NPC_CHE"}

var bot: PlaythroughBot


func _data() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(FILE))


## Every fixed line [N0x-0y] is in the game word for word, with its speaker.
func test_fixed_lines_match_the_script() -> void:
	var path := ProjectSettings.globalize_path("res://").path_join("../docs/story/Chapter_01_Full_Script.md")
	var text := FileAccess.get_file_as_string(path)
	check(text != "", "script readable at " + path)
	var lines: Dictionary = _data()["lines"]
	var re := RegEx.create_from_string("`\\[(N0[1-6]-0[1-9])\\]` ([^（：]+)(?:（[^）]*）)?：(.+)")
	var n := 0
	for m in re.search_all(text):
		n += 1
		var id := m.get_string(1)
		check(lines.has(id), id + " present")
		if lines.has(id):
			eq(String(lines[id]["zh_CN"]), m.get_string(3).strip_edges(), id + " text")
			eq(String(lines[id]["speaker"]), String(SPEAKERS.get(m.get_string(2).strip_edges(), "?")), id + " speaker")
	eq(n, 16, "all 16 fixed N lines found in the script")


func test_data_is_complete_in_both_languages() -> void:
	var d := _data()
	var lines: Dictionary = d["lines"]
	for id in lines.keys():
		for loc in ["zh_CN", "en"]:
			check(String(lines[id].get(loc, "")) != "", "%s has %s" % [id, loc])
	var ids: Array = []
	var walk := func(steps: Array, self_ref: Callable) -> void:
		for s in steps:
			if s.has("say"):
				ids.append(s["say"])
			if s.has("choice"):
				for o in s["choice"]:
					ids.append(o["label"])
					self_ref.call(o.get("steps", []), self_ref)
			if s.has("play"):
				check(Loc.sequences.has(s["play"]), "played sequence %s exists" % s["play"])
	for seq in d["sequences"].keys():
		walk.call(d["sequences"][seq]["steps"], walk)
	for id in ids:
		check(Loc.has_line(id), "line %s loaded" % id)
	for k in ["HINT_N01_BOOK", "NOTE_N01", "NOTE_N02", "HINT_N03_KIT", "NOTE_N03", "HINT_N04_LETTER", "NOTE_N04",
			"HINT_N05_FORM", "NOTE_N05", "HINT_N06", "NOTE_N06"]:
		for loc in ["en", "zh_CN"]:
			TranslationServer.set_locale(loc)
			check(tr(k) != k, "%s translated in %s" % [k, loc])
	TranslationServer.set_locale("en")


## None of them is ever needed: with no trigger met nobody offers one, and the
## chapter's own conditions never read an N flag.
func test_nothing_offered_without_its_trigger() -> void:
	GameState.new_game()
	for npc in ["NPC_LING", "NPC_QI", "NPC_YAN", "NPC_GU", "NPC_CHE", "NPC_LI"]:
		eq(W.optional_event(npc), "", npc + " offers nothing on a new game")
	for f in ["res://core/convergence_rules.gd", "res://core/proposal_validator.gd"]:
		check(not FileAccess.get_file_as_string(f).contains("\"N0"), f + " never depends on an N event")


func test_knowledge_sources() -> void:
	var s := make_state(["N02_DONE", "N02_NOTICE_POSTED", "N05_PUBLIC", "N06_DONE", "N01_DONE"])
	check(KnowledgeFilter.knows(s, "NPC_YAN", "N02_NOTICE_POSTED"), "the posted notice is public")
	check(not KnowledgeFilter.knows(s, "NPC_YAN", "N02_DONE"), "only Qi was there when it was written")
	check(KnowledgeFilter.knows(s, "NPC_QI", "N02_DONE"), "Qi wrote it")
	check(KnowledgeFilter.knows(s, "NPC_LI", "N05_PUBLIC"), "Gu's form on the archive door is public")
	check(KnowledgeFilter.knows(s, "NPC_YAN", "N06_DONE") and KnowledgeFilter.knows(s, "NPC_CHE", "N06_DONE"), "A-Che and Yan were both there")
	check(not KnowledgeFilter.knows(s, "NPC_LING", "N06_DONE"), "Ling was not at the smithy")
	check(not KnowledgeFilter.knows(s, "NPC_QI", "N01_DONE"), "Ling's book stays with Ling")


## --- Played in the real World ---------------------------------------------------

func _town(ops: Array, evidence: Array = [], x_tile: float = 30.0, area_id: String = "town") -> void:
	SaveManager.delete_all()
	GameState.new_game()
	Settings.values["gateway_url"] = "http://127.0.0.1:9"
	Settings.values["ai_enabled"] = false
	var base: Array = [{"op": "set_flag", "key": "CLASS_2"}, {"op": "set_player", "key": "class_id", "value": "WARRIOR"},
		{"op": "set_flag", "key": "MEET_LING"}, {"op": "meet_npc", "npc": "NPC_LING"}, {"op": "set_flag", "key": "ARRIVAL_NOTICE_SEEN"},
		{"op": "set_flag", "key": "C01_STALL_SEEN"}, {"op": "set_flag", "key": "QUEST_INVESTIGATIONS_OPEN"}, {"op": "set_flag", "key": "M00_YAN_TALKED"},
		{"op": "set_flag", "key": "FIRST_BELL_ANOMALY"}, {"op": "set_flag", "key": "S04_INVITED"}, {"op": "set_flag", "key": "S04_FALLBACK_OFFERED"},
		{"op": "set_flag", "key": "C20_LINKED"}]
	check(GameState.commit("SETUP", base + ops, "story", false), "setup")
	for e in evidence:
		GameState.commit("TEST:" + e, [{"op": "add_evidence", "id": e, "source": "test setup"}], "story", false)
	GameState.data["player"]["area"] = area_id
	GameState.data["player"]["position"] = []
	GameState.data["player"]["spawn_tag"] = "x:%d" % int(x_tile * 32.0 + 16.0)
	bot = PlaythroughBot.new()
	add_child(bot)
	await bot.start_world()
	await bot.wait_idle()


func _stop() -> void:
	if bot != null and is_instance_valid(bot.world):
		bot.world.queue_free()
	if bot != null:
		bot.queue_free()
	SaveManager.delete_all()
	Settings.values["ai_enabled"] = true
	await get_tree().process_frame


func _hints() -> Array:
	return GameState.data["world"]["journal_hints"]


func _trust(npc: String) -> int:
	return int(GameState.npc(npc)["trust_hidden"])


func _remembers(npc: String, ev: String) -> bool:
	return GameState.npc(npc)["memory_event_ids"].has(ev)


func test_n01_testimony_book_with_ling() -> void:
	await _town([{"op": "set_flag", "key": "LING_LIBRARY_NIGHT"}])
	check(bot.world.area.interactables.has("testimony_book"), "the blank book is on the square after the library night")
	eq(W.optional_event("NPC_LING"), "", "nothing to offer before the book is found")
	check(await bot.use_id("testimony_book"), "picked up")
	check(GameState.has_flag("N01_BOOK_FOUND") and _hints().has("HINT_N01_BOOK"), "book found, journal request")
	check(not bot.world.area.interactables.has("testimony_book"), "the book is gone from the table")
	eq(W.optional_event("NPC_LING"), "N01", "Ling now has an offer")
	check(await bot.use_npc("NPC_LING", [2, 2]), "later -> her ordinary talk -> leave")
	check(not GameState.has_flag("N01_DONE"), "'later' changes nothing")
	var before := _trust("NPC_LING")
	check(await bot.use_npc("NPC_LING", [0, 0]), "help her sort, first-hand = the fishmonger")
	check(GameState.has_flag("N01_DONE") and GameState.has_flag("N01_HELPED") and GameState.has_flag("N01_SORTED_RIGHT"), "sorted correctly")
	eq(_trust("NPC_LING"), before + 3, "she appreciated the help")
	check(_remembers("NPC_LING", "N01:DONE"), "she remembers it")
	check(_hints().has("NOTE_N01") and not _hints().has("HINT_N01_BOOK"), "journal: request replaced by a note")
	eq(W.optional_event("NPC_LING"), "", "offered once only")
	await _stop()
	# The book only appears after the library night; a new world without it has none.
	await _town([])
	check(not bot.world.area.interactables.has("testimony_book"), "no book before the library night")
	await _stop()


func test_n02_notice_and_correction() -> void:
	await _town([], ["E_S"], 50.0)
	eq(W.optional_event("NPC_QI"), "N02", "Qi asks for help with the notice after E_S")
	check(await bot.use_id("library_door", [2]), "the library door with Qi beside it offers it too ('another time')")
	check(not GameState.has_flag("N02_DONE"), "'another time' changes nothing")
	var before := _trust("NPC_QI")
	check(await bot.use_npc("NPC_QI", [1]), "suggest the frightening headline")
	check(GameState.has_flag("N02_DONE") and GameState.has_flag("N02_HEADLINE_CORRECTED") and GameState.has_flag("N02_NOTICE_POSTED"), "Qi corrected it and posted the notice from the evidence")
	eq(_trust("NPC_QI"), before + 1, "a smaller trust change than the annotated heading")
	check(_hints().has("NOTE_N02"), "journal note")
	var seen: Array = []
	bot.shot_cb = func(n: String) -> void: seen.append(n)
	bot.shot_lines = {"N02-X-BOARD": "board", "N02-X-TOWNSFOLK": "townsfolk"}
	check(await bot.use_id("notice_board"), "read the board")
	eq(seen, ["board", "townsfolk"], "the board shows Qi's notice and a resident reacts")
	bot.shot_cb = Callable()
	eq(W.optional_event("NPC_QI"), "", "done")
	await _stop()


func test_n03_tool_roll_for_yan() -> void:
	await _town([{"op": "set_flag", "key": "M04_DONE"}], [], 70.0)
	check(await bot.use_id("che_cabinet"), "cabinet before the trigger")
	check(not GameState.has_flag("N03_KIT"), "A-Che's cabinet stays shut before E_M or the rescue")
	await _stop()
	await _town([{"op": "set_flag", "key": "M04_DONE"}], ["E_M"], 70.0)
	check(await bot.use_id("che_cabinet"), "open the cabinet")
	check(GameState.has_flag("N03_KIT") and _hints().has("HINT_N03_KIT"), "the tool roll is found")
	eq(bot.world.area.prop_state(bot.world.area.def["interactables"].filter(func(i: Dictionary) -> bool: return i["id"] == "che_cabinet")[0]), "open", "the cabinet art shows it open")
	var ore := int(GameState.data["player"]["inventory"].get("MAT_ORE_COMMON", 0))
	check(await bot.use_npc("NPC_YAN", [1]), "ask Yan to keep it for emergencies")
	check(GameState.has_flag("N03_DONE") and GameState.has_flag("N03_KEPT"), "kept")
	eq(int(GameState.data["player"]["inventory"].get("MAT_ORE_COMMON", 0)), ore + 3, "Yan's preset reward: 3 ore")
	check(_remembers("NPC_YAN", "N03:DONE") and not _hints().has("HINT_N03_KIT"), "remembered; request cleared")
	check(await bot.use_npc("NPC_YAN", [0]), "next talk is the ordinary one (forge)")
	await bot.wait_idle()
	if is_instance_valid(bot.world._menu):
		bot.world._menu.queue_free()
	eq(int(GameState.data["player"]["inventory"].get("MAT_ORE_COMMON", 0)), ore + 3, "the reward is given once")
	await _stop()


func test_n03_return_choice_starts_a_new_dialogue() -> void:
	await _town([{"op": "set_flag", "key": "RESCUE_5"}, {"op": "set_flag", "key": "CHE_ARRIVED_TOWN"}], [], 70.0)
	check(await bot.use_id("che_cabinet"), "read the cabinet before talking to Yan")
	var box: DialogueBox = bot.world.dialogue
	var observed: Array = []
	bot.shot_choices = ["choice"]
	bot.shot_lines = {"N03-X-RETURN": "return"}
	bot.shot_cb = func(at: String) -> void:
		observed.append(at)
		if at == "choice":
			eq(box._text.text, "", "no cabinet text belongs above the new choices")
			eq(box.current_line, "", "no prior line remains active")
		else:
			eq(box.current_speaker, "NPC_YAN", "Yan delivers the return line")
	check(await bot.use_npc("NPC_YAN", [0]), "return the tools after A-Che is back")
	eq(observed, ["choice", "return"], "the new choice and return line were shown")
	check(GameState.has_flag("N03_RETURNED"), "the return branch committed")
	await _stop()


func test_n04_li_letter_checked_by_qi_then_gu() -> void:
	await _town([{"op": "set_flag", "key": "MEET_LI"}, {"op": "meet_npc", "npc": "NPC_LI"}, {"op": "set_flag", "key": "F_ENTERED"},
		{"op": "set_flag", "key": "S02_DONE"}], ["E_F"], 6.0, "forest")
	eq(W.optional_event("NPC_LI"), "N04_LI", "Li asks after E_F")
	check(await bot.use_npc("NPC_LI", [0]), "take the letter")
	check(GameState.has_flag("N04_LETTER") and _hints().has("HINT_N04_LETTER"), "letter taken")
	check(_remembers("NPC_LI", "N04:LETTER"), "Li remembers giving it")
	bot.world.change_area("town", "x:%d" % int(48 * 32))
	check(await bot.wait_area("town"), "back in town")
	eq(W.optional_event("NPC_QI"), "N04_QI", "Qi can check it first")
	check(await bot.use_npc("NPC_QI", [0]), "Qi checks the letter")
	check(GameState.has_flag("N04_QI_CHECKED") and _remembers("NPC_QI", "N04:QI_CHECKED"), "checked and remembered")
	eq(W.optional_event("NPC_GU"), "N04_GU", "Gu receives it")
	check(await bot.use_npc("NPC_GU", [0]), "give Gu the letter")
	check(GameState.has_flag("N04_DELIVERED") and GameState.has_flag("N04_DONE"), "delivered")
	check(_hints().has("NOTE_N04") and not _hints().has("HINT_N04_LETTER"), "request replaced by a note")
	check(not GameState.has_flag("GU_CONFESSION"), "the letter never forces Gu's confession")
	await _stop()


func test_n05_after_the_battle_gu_posts_it_himself() -> void:
	await _town([{"op": "set_flag", "key": "S02_DONE"}, {"op": "milestone", "id": "WARDEN_6"}], ["E_S"], 44.0)
	eq(W.optional_event("NPC_GU"), "N05", "after the battle Gu volunteers")
	check(await bot.use_npc("NPC_GU", [2]), "refuse to hide it for him")
	check(GameState.has_flag("GU_CONFESSION") and _remembers("NPC_GU", "N05:GU_VOLUNTEERS"), "he said it of his own accord")
	check(GameState.has_flag("N05_DONE") and GameState.has_flag("N05_PUBLIC"), "signed and pinned up by himself")
	check(KnowledgeFilter.knows(GameState.data, "NPC_YAN", "N05_PUBLIC"), "public record now")
	await _stop()


func test_n05_signed_form_filed_by_qi() -> void:
	await _town([{"op": "set_flag", "key": "S02_DONE"}, {"op": "set_flag", "key": "GU_CONFESSION"}], ["E_S", "E_F"], 44.0)
	GameState.commit("TEST:N02", [{"op": "set_flag", "key": "N02_DONE"}], "story", false)  # Qi's own offer done
	eq(W.optional_event("NPC_GU"), "N05", "after the confession")
	check(await bot.use_npc("NPC_GU", [0]), "give it to Qi for the record")
	check(GameState.has_flag("N05_FOR_QI") and _hints().has("HINT_N05_FORM"), "carrying the signed form")
	check(not npc_claim("NPC_QI"), "Qi does not know before she receives it")
	eq(W.optional_event("NPC_QI"), "N05_QI", "Qi receives it")
	check(await bot.use_npc("NPC_QI", [0]), "hand it over")
	check(GameState.has_flag("N05_RECORDED") and npc_claim("NPC_QI"), "filed; Qi holds Gu's own signed statement")
	check(not _hints().has("HINT_N05_FORM"), "request cleared")
	await _stop()


func npc_claim(npc: String) -> bool:
	for rc in GameState.npc(npc)["received_claims"]:
		if rc["claim"] == "CLAIM_GU_SIMPLIFIED_CIRCUIT" and rc["origin"] == "NPC_GU":
			return true
	return false


func test_n06_che_walks_to_the_smithy_and_shows_yan() -> void:
	await _town([{"op": "milestone", "id": "RESCUE_5"}, {"op": "boss_victory"}, {"op": "milestone", "id": "WARDEN_6"},
		{"op": "milestone", "id": "RESOLUTION_7"}, {"op": "set_flag", "key": "RESOLUTION_ISOLATE"}, {"op": "set_flag", "key": "CHE_ARRIVED_TOWN"},
		{"op": "set_flag", "key": "EV_CHE_REUNION"}, {"op": "set_flag", "key": "CHE_TAKES_WATCH"}, {"op": "set_flag", "key": "C28_ATTENDED"},
		{"op": "set_flag", "key": "M04_DONE"}, {"op": "set_flag", "key": "S04_DECLINED"},
		{"op": "set_flag", "key": "END_HEARD_NPC_CHE"}, {"op": "set_flag", "key": "END_HEARD_NPC_YAN"},  # their ending reactions come first
		{"op": "npc_location", "npc": "NPC_CHE", "location": "TOWN_SQUARE"}, {"op": "npc_location", "npc": "NPC_LING", "location": "TOWN_SQUARE"}],
		["E_F", "E_S"], 44.0)
	eq(W.optional_event("NPC_CHE"), "N06_CHE", "A-Che has his plan after the resolution")
	eq(W.optional_event("NPC_YAN"), "", "Yan has nothing before A-Che comes")
	check(await bot.use_npc("NPC_CHE", [0]), "go to the smithy with him")
	check(GameState.has_flag("N06_PLAN") and String(GameState.npc("NPC_CHE")["location_id"]) == "TOWN_SMITHY", "he sets out for the smithy")
	var arrived := false
	for i in 2400:
		await bot._frames(1)
		if W._che_with_yan():
			arrived = true
			break
	check(arrived, "he really walks there (no teleport)")
	eq(W.optional_event("NPC_YAN"), "N06", "with A-Che standing there, Yan reads the plan")
	check(await bot.use_npc("NPC_YAN", [1]), "suggest a latest time to be back")
	check(GameState.has_flag("N06_DONE") and _remembers("NPC_CHE", "N06:DONE") and _remembers("NPC_YAN", "N06:DONE"), "both remember")
	check(_hints().has("NOTE_N06") and not _hints().has("HINT_N06"), "journal note")
	await _stop()
