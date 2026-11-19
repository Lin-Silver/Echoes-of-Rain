extends TestCase
## Round 20: free talk with every main NPC (user decision 2026-11-19). Yan,
## Li, Gu and A-Che get the same free-talk option Ling and Qi have, in their
## repeat-talk menus; existing options keep their positions and the smithy
## door still opens the upgrade menu directly. AI disabled here: the free-talk
## path shows the "unavailable" line and changes nothing.

var bot: PlaythroughBot


func _seq(file: String, id: String) -> Dictionary:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/dialogue/%s.json" % file))
	return d["sequences"][id]


func _free_talk_npc(step: Dictionary) -> String:
	for o in step.get("choice", []):
		if o["label"] == "DIALOGUE_FREE_TALK":
			return String(o["steps"][0].get("free_talk", ""))
	return ""


func test_every_main_npc_offers_free_talk() -> void:
	var cases := [["s00_s04_archive", "GU_IDLE", "NPC_GU"], ["s00_s04_archive", "GU_REVISIT", "NPC_GU"], ["s00_s04_archive", "GU_AFTER", "NPC_GU"],
		["c22_c24_tower", "CHE_TALK", "NPC_CHE"], ["c05_f00_f04_forest", "LI_TALK", "NPC_LI"], ["m00_m04_mine", "YAN_TALK", "NPC_YAN"],
		["c01_c03_town_arrival", "LING_TALK", "NPC_LING"], ["c01_c03_town_arrival", "QI_TALK", "NPC_QI"],
		["c28_c32_epilogue", "LING_COMPANION_TALK", "NPC_LING"]]
	for c in cases:
		var steps: Array = _seq(c[0], c[1])["steps"]
		var last: Dictionary = steps[steps.size() - 1]
		eq(_free_talk_npc(last), c[2], "%s offers free talk with %s" % [c[1], c[2]])
		eq(String(last["choice"][last["choice"].size() - 1]["label"]), "DIALOGUE_LEAVE", c[1] + ": leave stays last")
	var rev: Array = _seq("s00_s04_archive", "GU_REVISIT")["steps"][0]["choice"]
	eq(String(rev[0]["label"]), "S02-X-OPT-ASK-AGAIN", "Gu: asking again keeps the first position")
	var yan: Array = _seq("m00_m04_mine", "YAN_TALK")["steps"][0]["choice"]
	eq(String(yan[0]["steps"][0].get("call", "")), "open_smith", "Yan: upgrades stay the first (default) option")
	check(tr("YAN_OPT_SMITH") != "YAN_OPT_SMITH", "the new label is localised")


func _town(flags: Array) -> void:
	SaveManager.delete_all()
	GameState.new_game()
	Settings.values["ai_enabled"] = false
	Settings.values["gateway_url"] = "http://127.0.0.1:9"
	var ops: Array = [{"op": "set_flag", "key": "CLASS_2"}, {"op": "set_player", "key": "class_id", "value": "WARRIOR"},
		{"op": "set_flag", "key": "MEET_LING"}, {"op": "meet_npc", "npc": "NPC_LING"}, {"op": "set_flag", "key": "ARRIVAL_NOTICE_SEEN"},
		{"op": "set_flag", "key": "C01_STALL_SEEN"}, {"op": "set_flag", "key": "QUEST_INVESTIGATIONS_OPEN"}]
	for f in flags:
		ops.append({"op": "set_flag", "key": f})
	check(GameState.commit("SETUP", ops, "story", false), "rule setup: town")
	GameState.data["player"]["area"] = "town"
	bot = PlaythroughBot.new()
	bot.auto_answer = false
	add_child(bot)
	await bot.start_world()
	await bot.wait_idle()


func _end() -> void:
	bot.world.queue_free()
	bot.queue_free()
	SaveManager.delete_all()
	Settings.values["ai_enabled"] = true
	await get_tree().process_frame


func _labels() -> Array:
	var out: Array = []
	for b in bot.world.dialogue._choices.get_children():
		out.append(String(b.text))
	return out


func _wait_choice() -> bool:
	for i in 600:
		var box: DialogueBox = bot.world.dialogue
		if box.active and box._mode == "line":
			box._advance.emit()
		if box.active and box._mode == "choice" and box.awaiting_choice:
			return true
		await get_tree().physics_frame
	return false


func test_yan_in_person_free_talk_and_door_menu() -> void:
	await _town(["M00_YAN_TALKED"])
	var w: Node = bot.world
	w._on_npc_interact(null, w.player, "NPC_YAN")
	check(await _wait_choice(), "Yan: a talk menu")
	eq(_labels(), [tr("YAN_OPT_SMITH"), tr("DIALOGUE_FREE_TALK"), tr("DIALOGUE_LEAVE")], "Yan: upgrades, free talk, leave")
	var rev := GameState.story_revision()
	w.dialogue._choice_made.emit(1)  # free talk with AI disabled: told so, nothing changes
	for i in 300:
		if not w.dialogue.active:
			break
		if w.dialogue._mode == "line":
			w.dialogue._advance.emit()
		await get_tree().physics_frame
	eq(GameState.story_revision(), rev, "free talk with AI off commits nothing")
	check(not (is_instance_valid(w._menu) and w._menu.visible), "free talk does not open the smithy menu")
	w._on_npc_interact(null, w.player, "NPC_YAN")
	check(await _wait_choice(), "Yan: the menu again")
	w.dialogue._choice_made.emit(0)
	for i in 120:
		if is_instance_valid(w._menu) and w._menu.visible:
			break
		await get_tree().physics_frame
	check(is_instance_valid(w._menu) and w._menu.visible, "upgrades opens the smithy menu after the talk closes")
	w._menu.close()
	await _end()


func test_yan_story_steps_come_first() -> void:
	await _town([])
	var w: Node = bot.world
	check(w._yan_story_pending(), "M00 pending: Yan's story first")
	GameState.commit("T:M00", [{"op": "set_flag", "key": "M00_YAN_TALKED"}], "story", false)
	check(not w._yan_story_pending(), "after M00: free talk is offered")
	GameState.commit("T:EM", [{"op": "set_flag", "key": "E_M_VERIFIED"}], "story", false)
	check(w._yan_story_pending(), "E_M verified, M04 not done: M04 first")
	await _end()


func test_gu_idle_free_talk() -> void:
	await _town([])
	var w: Node = bot.world
	w._on_npc_interact(null, w.player, "NPC_GU")
	check(await _wait_choice(), "Gu: his line, then a menu")
	eq(_labels(), [tr("DIALOGUE_FREE_TALK"), tr("DIALOGUE_LEAVE")], "Gu (no evidence yet): free talk, leave")
	w.dialogue._choice_made.emit(1)
	await _end()
