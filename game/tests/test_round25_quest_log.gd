extends TestCase
## Round 25 (user request 2026-11-22): a quest log page (O) lists the quests
## Lian has taken on; clicking one shows its brief; tracking one makes the
## guide follow it. The trail, the NPC marker, the map star and the HUD line
## switch at once, follow the tracked quest's own next step as it advances,
## and fall back to the main quest when it is finished.

const OPEN := ["MEET_LING", "QUEST_INVESTIGATIONS_OPEN", "CLASS_2", "FIRST_BELL_ANOMALY"]


func _state(flags: Array = [], area := "town", x := 0) -> Dictionary:
	GameState.new_game()
	var s := GameState.data
	for f in flags:
		s["world"]["flags"][f] = true
	s["player"]["area"] = area
	s["player"]["position"] = [x, 448]
	return s


func _ids(s: Dictionary, done: bool) -> Array:
	return QuestRules.quests(s).filter(func(q: Dictionary) -> bool: return q["done"] == done).map(func(q: Dictionary) -> String: return q["id"])


## --- Rules (pure) -------------------------------------------------------------

func test_the_list_holds_what_she_has_taken_on() -> void:
	var s := _state()
	eq(_ids(s, false), ["main"], "a new game: only the main story")
	eq(QuestRules.find(s, "main")["title"], "QL_MAIN_ARRIVAL_T", "the arrival part")
	s = _state(OPEN)
	eq(_ids(s, false), ["main", "site_forest", "site_mine", "site_archive"], "investigations open: the three sites")
	eq(_ids(s, true), ["main_arrival"], "the arrival part is finished")
	eq(QuestRules.find(s, "main")["title"], "QUEST_FIND_CHE", "the main quest is now A-Che")
	s["world"]["flags"]["E_F_VERIFIED"] = true
	eq(_ids(s, true), ["main_arrival", "site_forest"], "a verified site is finished")
	check(not QuestRules.find(s, "site_mine")["optional"], "before two kinds: every site counts")
	s["world"]["flags"]["N04_LETTER"] = true
	s["world"]["flags"]["S04_INVITED"] = true
	eq(_ids(s, false), ["main", "site_mine", "site_archive", "side_s04", "side_n04"], "errands taken on are listed")
	eq(QuestRules.find(s, "side_n04")["objective"], {"area": "town", "npc": "NPC_GU"}, "the letter leads to Gu, where he is")
	s["npcs"]["NPC_GU"]["location_id"] = "FOREST_ENTRANCE"
	eq(QuestRules.find(s, "side_n04")["objective"], {"area": "forest", "npc": "NPC_GU"}, "and follows him when he moves")
	s["world"]["flags"]["S04_DECLINED"] = true
	check(QuestRules.find(s, "side_s04").is_empty(), "the library night turned down: dropped, not finished")
	s["world"]["flags"]["GATHER_3"] = true
	s["world"]["flags"]["E_M_VERIFIED"] = true
	check(QuestRules.find(s, "site_archive")["optional"], "two kinds in hand: the third site is optional")
	s["world"]["flags"]["N04_DELIVERED"] = true
	check(QuestRules.find(s, "side_n04")["done"], "the letter delivered: finished")
	for q in QuestRules.quests(s):
		for k in ["title", "desc", "step"]:
			for loc in ["en", "zh_CN"]:
				TranslationServer.set_locale(loc)
				check(tr(q[k]) != q[k], "%s %s translated (%s)" % [q["id"], k, loc])
	TranslationServer.set_locale("en")


func test_every_errand_and_main_part_has_text() -> void:
	var all: Array = ["QL_MAIN_ARRIVAL_T", "QL_MAIN_ARRIVAL_D", "QUEST_FIND_CHE", "QL_MAIN_CHE_D", "QL_MAIN_CORE_T", "QL_MAIN_CORE_D",
		"QL_MAIN_EPILOGUE_T", "QL_MAIN_EPILOGUE_D", "QL_SITE_EXTRA", "QL_TRACKER_OFF", "QL_HINT", "TOAST_QL_TRACK", "TOAST_QL_DONE",
		"TOAST_QL_DONE_FREE", "HUD_BTN_QUESTS", "HUD_TIP_QUESTS"]
	for site in QuestRules.SITE_ORDER:
		for suf in ["T", "D", "GO"]:
			all.append("QL_SITE_%s_%s" % [site.to_upper(), suf])
	for d in QuestRules.SIDE:
		for suf in ["T", "D", "S"]:
			all.append("QL_%s_%s" % [String(d["id"]).to_upper().trim_prefix("SIDE_"), suf])
	for loc in ["en", "zh_CN"]:
		TranslationServer.set_locale(loc)
		for k in all:
			check(tr(k) != k, "%s in %s" % [k, loc])
	TranslationServer.set_locale("en")


func test_tracking_moves_the_objective() -> void:
	var s := _state(OPEN, "town", 100 * 32)
	eq(QuestRules.tracked(s), "main", "nothing chosen: the main quest")
	eq(GuideRules.objective(s), {"area": "mine"}, "main: the nearest open site (by the mine head)")
	s["world"]["tracked_quest"] = "site_archive"
	eq(QuestRules.tracked(s), "site_archive", "the archive tracked")
	eq(GuideRules.objective(s), {"area": "archive"}, "the guide leads to the archive instead")
	eq(QuestRules.tracked_step_key(s), "QL_SITE_ARCHIVE_GO", "HUD: go down to the archive")
	s["player"]["area"] = "mine"
	eq(GuideRules.objective(s), {"area": "archive"}, "even from inside the mine (no pull to the mine's own step)")
	s["player"]["area"] = "archive"
	eq(GuideRules.objective(s), {"area": "archive", "id": "public_ledger"}, "inside: the archive's next step")
	eq(QuestRules.tracked_step_key(s), "QUEST_ARCHIVE", "HUD: the archive's own line")
	s["world"]["flags"]["S_ARCHIVE_MISSING_PAGE_FOUND"] = true
	eq(GuideRules.objective(s), {"area": "archive", "id": "collation_desk"}, "the step advances with the quest")
	s["world"]["flags"]["E_S_VERIFIED"] = true
	eq(QuestRules.tracked(s), "main", "finished: back to the main quest")
	s["world"]["flags"]["N03_KIT"] = true
	s["world"]["tracked_quest"] = "side_n03"
	eq(GuideRules.objective(s), {"area": "town", "npc": "NPC_YAN"}, "an errand leads to its person")
	s["world"]["tracked_quest"] = "no_such_quest"
	eq(QuestRules.tracked(s), "main", "an unknown id falls back to the main quest")
	s["world"]["tracked_quest"] = "main_arrival"
	eq(QuestRules.tracked(s), "main", "a finished part cannot be tracked")
	check(not QuestRules.can_track(s, "main_arrival"), "and is refused")
	s["world"]["flags"]["RESOLUTION_7"] = true
	s["world"]["flags"]["FREE_EXPLORE_10"] = true
	s["world"]["tracked_quest"] = ""
	eq(QuestRules.tracked(s), "", "chapter over, nothing chosen: nothing tracked")
	eq(GuideRules.objective(s), {}, "and nothing to point at")
	s["world"]["tracked_quest"] = "side_n03"
	eq(GuideRules.objective(s), {"area": "town", "npc": "NPC_YAN"}, "an errand can still be tracked after the chapter")
	s["player"]["area"] = "dream"
	eq(GuideRules.objective(s), GuideRules.main_objective(s), "the dream: only the dream's own line")


func test_the_choice_is_saved() -> void:
	var s := _state(OPEN + ["N03_KIT"])
	s["world"]["tracked_quest"] = "side_n03"
	var r := SaveCodec.decode(SaveCodec.encode(s))
	check(r["ok"], "save and load")
	eq(String(r["state"]["world"]["tracked_quest"]), "side_n03", "the tracked quest survives a reload")
	var old := s.duplicate(true)
	old["world"].erase("tracked_quest")
	r = SaveCodec.decode(SaveCodec.encode(old))
	check(r["ok"], "an older save without the field loads")
	eq(String(r["state"]["world"]["tracked_quest"]), "", "and tracks the main quest")
	var bad := s.duplicate(true)
	bad["world"]["tracked_quest"] = 7
	r = SaveCodec.decode(SaveCodec.encode(bad))
	check(not r["ok"] and r["error"] == "bad_tracked_quest", "a bad value is refused")


## --- The page and the world -------------------------------------------------------

func _world(flags: Array, x: int) -> Node:
	SaveManager.delete_all()
	GameState.new_game()
	Settings.values["gateway_url"] = "http://127.0.0.1:9"
	Settings.values["ai_enabled"] = false
	Settings.values["quest_tracker"] = true
	var ops: Array = [{"op": "set_player", "key": "class_id", "value": "WARRIOR"}, {"op": "meet_npc", "npc": "NPC_LING"},
		{"op": "set_flag", "key": "ARRIVAL_NOTICE_SEEN"}, {"op": "set_flag", "key": "C01_STALL_SEEN"}, {"op": "set_flag", "key": "M00_YAN_TALKED"}]
	for f in flags:
		ops.append({"op": "set_flag", "key": f})
	GameState.commit("SETUP", ops, "story", false)
	GameState.data["player"]["area"] = "town"
	GameState.data["player"]["position"] = []
	GameState.data["player"]["spawn_tag"] = "x:%d" % x
	var w: Node = load("res://scenes/world/world.tscn").instantiate()
	get_tree().root.add_child(w)
	for i in 12:
		await get_tree().physics_frame
	return w


func _stop(w: Node) -> void:
	get_tree().paused = false
	w.queue_free()
	await get_tree().process_frame
	SaveManager.delete_all()
	Settings.values["ai_enabled"] = true
	TranslationServer.set_locale("en")


func _key(code: Key) -> void:
	for pressed in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = pressed
		Input.parse_input_event(e)
		await get_tree().process_frame
	await get_tree().process_frame


func _entry_ids(ql: QuestLog) -> Array:
	return ql._entries.map(func(e: Dictionary) -> String: return e["id"])


## The guide's world target in town, the archive door, the mine head.
func _door_x(w: Node, handler_area: String) -> float:
	var l := NpcRoutes.direct("town", handler_area)
	return w.area.tile_x_pos(float(l["tile_x"]))


func test_o_opens_the_log_and_tracking_moves_every_guide() -> void:
	var w := await _world(OPEN, 100 * 32)  # by the mine head
	var mine_x := _door_x(w, "mine")
	var archive_x := _door_x(w, "archive")
	check(absf(w.guide.target.x - mine_x) < 64.0, "main quest: the trail leads to the mine head (%s vs %s)" % [w.guide.target, mine_x])
	await _key(KEY_O)
	check(is_instance_valid(w._quests), "O opens the quest log")
	check(get_tree().paused, "the game is paused under it")
	var ql: QuestLog = w._quests
	eq(_entry_ids(ql), ["main", "site_forest", "site_mine", "site_archive", "main_arrival"], "in progress first, then completed")
	eq(ql.selected, "main", "opens on the tracked quest")
	eq(ql._title.text, tr("QUEST_FIND_CHE"), "its brief")
	check(ql._track.disabled and ql._track.text == tr("QL_TRACKING"), "already tracked")
	await _key(KEY_DOWN)
	eq(ql.selected, "site_forest", "down: the next quest")
	await _key(KEY_DOWN)
	await _key(KEY_DOWN)
	eq(ql.selected, "site_archive", "down twice more: the archive")
	eq(ql._title.text, tr("QL_SITE_ARCHIVE_T"), "the archive's brief")
	check(ql._step.text.contains(tr("QL_SITE_ARCHIVE_GO")), "its next step")
	check(ql._where.text.contains(tr("AREA_ARCHIVE")), "where it leads")
	check(not ql._track.disabled, "it can be tracked")
	eq(QuestRules.tracked(GameState.data), "main", "selecting alone does not track")
	await _key(KEY_ENTER)
	eq(String(GameState.data["world"]["tracked_quest"]), "site_archive", "Enter tracks it")
	check(ql._track.disabled, "the button now says tracking")
	check((ql._entries[3]["button"] as Button).text.begins_with("◆"), "the list marks it")
	check(absf(w.guide.target.x - archive_x) < 64.0, "the trail turns to the archive door at once (%s vs %s)" % [w.guide.target, archive_x])
	eq(w.hud._quest.text, "%s · %s" % [tr("QL_KIND_SITE"), tr("QL_SITE_ARCHIVE_GO")], "the HUD line follows")
	await _key(KEY_O)
	check(not is_instance_valid(w._quests) and not get_tree().paused, "O closes it and the game goes on")
	w.open_map()
	await get_tree().process_frame
	eq(w._map.objective_area, "archive", "the map star is on the archive")
	check(absf(w._map.objective_pos.x - archive_x) < 64.0, "and its marker on the archive door")
	w.close_map()
	# Mouse: click a quest to read it, click Track to follow it.
	GameState.commit("TEST:N03", [{"op": "set_flag", "key": "N03_KIT"}], "story", false)
	w.open_quests()
	await get_tree().process_frame
	ql = w._quests
	var b: Button = ql._entries[_entry_ids(ql).find("side_n03")]["button"]
	b.pressed.emit()
	eq(ql.selected, "side_n03", "a click shows the errand")
	eq(ql._desc.text, tr("QL_N03_D"), "with its brief")
	eq(QuestRules.tracked(GameState.data), "site_archive", "a click alone does not track")
	ql._track.pressed.emit()
	eq(QuestRules.tracked(GameState.data), "side_n03", "the Track button does")
	w.close_quests()
	await get_tree().physics_frame
	await get_tree().physics_frame
	var yan: Npc = w.area.npcs["NPC_YAN"]
	check(yan._objective, "Yan carries the objective marker")
	check(absf(w.guide.target.x - yan.position.x) < 1.0, "the trail leads to Yan")
	var live := func() -> Array:
		return w.hud._toasts.get_children().filter(func(l: Node) -> bool: return not l.is_queued_for_deletion()).map(func(l: Label) -> String: return l.text) + w.hud._held_toasts
	var tracking: Array = live.call().filter(func(t: String) -> bool: return t.begins_with(w._tracking_prefix()))
	eq(tracking, [tr("TOAST_QL_TRACK") % tr("QL_N03_T")], "only the latest tracking notice is shown")
	# The errand is done: the guide goes back to the main quest by itself.
	GameState.commit("TEST:N03_DONE", [{"op": "set_flag", "key": "N03_DONE"}, {"op": "clear_hint", "id": "HINT_N03_KIT"}], "story", false)
	await get_tree().physics_frame
	await get_tree().physics_frame
	eq(String(GameState.data["world"]["tracked_quest"]), "", "the finished errand is no longer tracked")
	check(not yan._objective, "Yan's marker is gone")
	check(absf(w.guide.target.x - mine_x) < 64.0, "the trail is back on the main quest")
	eq(w.hud._quest.text, "QUEST_INVESTIGATE", "and so is the HUD line")
	var toasts: Array = live.call()
	check(toasts.has(tr("TOAST_QL_DONE") % tr("QL_N03_T")), "the player is told (%s)" % [toasts])
	check(not toasts.any(func(t: String) -> bool: return t.begins_with(w._tracking_prefix())), "and the stale tracking notice is gone (%s)" % [toasts])
	await _stop(w)


func test_the_page_fits_the_screen_in_both_languages() -> void:
	var w := await _world(OPEN + ["N03_KIT", "N04_LETTER", "S04_INVITED", "E_F_VERIFIED"], 60 * 32)
	for loc in ["en", "zh_CN"]:
		TranslationServer.set_locale(loc)
		w.open_quests()
		await get_tree().process_frame
		await get_tree().process_frame
		var ql: QuestLog = w._quests
		for id in _entry_ids(ql):
			ql.select(id)
			await get_tree().process_frame
			for c in [ql._title, ql._tags, ql._desc, ql._step, ql._where, ql._track]:
				if not (c as Control).visible:
					continue
				var r := (c as Control).get_global_rect()
				check(r.position.x >= 60 and r.end.x <= 900 and r.end.y <= 508, "%s %s %s inside the panel: %s" % [loc, id, c.name, r])
		w.close_quests()
		await get_tree().process_frame
	await _stop(w)


func test_the_action_bar_has_the_quest_button() -> void:
	var w := await _world(OPEN, 300)
	var hud: Hud = w.hud
	var b: Button = hud._menu_bar.get_node("Btn_quests")
	check(b.icon != null, "the quest button shows its icon")
	b.pressed.emit()
	await get_tree().process_frame
	check(is_instance_valid(w._quests), "clicking it opens the quest log")
	w.close_quests()
	await _stop(w)


## --- E at the smithy: Yan, not the door (found in the browser check) ---------------

var bot: PlaythroughBot


func _smithy(flags: Array) -> void:
	SaveManager.delete_all()
	GameState.new_game()
	Settings.values["gateway_url"] = "http://127.0.0.1:9"
	Settings.values["ai_enabled"] = false
	var ops: Array = [{"op": "set_player", "key": "class_id", "value": "WARRIOR"}, {"op": "meet_npc", "npc": "NPC_LING"},
		{"op": "set_flag", "key": "ARRIVAL_NOTICE_SEEN"}, {"op": "set_flag", "key": "C01_STALL_SEEN"}, {"op": "set_flag", "key": "M00_YAN_TALKED"},
		{"op": "set_flag", "key": "M04_DONE"}, {"op": "set_flag", "key": "S04_INVITED"}, {"op": "set_flag", "key": "S04_DECLINED"}]
	for f in OPEN + flags:
		ops.append({"op": "set_flag", "key": f})
	check(GameState.commit("SETUP", ops, "story", false), "setup")
	GameState.data["player"]["area"] = "town"
	GameState.data["player"]["position"] = []
	GameState.data["player"]["spawn_tag"] = "x:%d" % (64 * 32)
	bot = PlaythroughBot.new()
	add_child(bot)
	await bot.start_world()
	await bot.wait_idle()


func _smithy_stop() -> void:
	if is_instance_valid(bot.world):
		if is_instance_valid(bot.world._menu):
			bot.world._menu.queue_free()
		bot.world.queue_free()
	bot.queue_free()
	await get_tree().process_frame
	SaveManager.delete_all()
	Settings.values["ai_enabled"] = true


## The smithy door stands a step from Yan, so E there often reaches the door.
## What Yan has to say comes first; the forge is what is left afterwards.
func test_the_smithy_door_lets_yan_speak_first() -> void:
	await _smithy(["N03_KIT"])
	check(await bot.use_id("smithy_door", [1]), "E at the smithy door (the door is the nearer target)")
	check(GameState.has_flag("N03_DONE") and GameState.has_flag("N03_KEPT"), "Yan took the tool roll (N03), not the forge")
	check(not is_instance_valid(bot.world._menu), "no forge menu over the errand")
	check(await bot.use_id("smithy_door"), "the door again, nothing pending")
	check(is_instance_valid(bot.world._menu) and bot.world._menu.mode == "smith", "now it opens the forge as before")
	await _smithy_stop()
	# C30: Yan's line about the last record, also through the door.
	await _smithy(["C30_DONE"])
	check(await bot.use_id("smithy_door"), "the door after C30")
	check(GameState.has_flag("C30_HEARD_NPC_YAN"), "Yan's C30 line came first")
	check(not is_instance_valid(bot.world._menu), "and no forge menu over it")
	await _smithy_stop()


## The person a chosen quest leads to wins E over a door or sign beside them;
## the main story keeps its authored order (Ling at the notice board).
func test_the_tracked_person_is_the_one_e_reaches() -> void:
	await _smithy(["N03_KIT"])
	var w: Node = bot.world
	var yan: Npc = w.area.npcs["NPC_YAN"]
	var door: Interactable = w.area.interactables["smithy_door"]
	var x := door.global_position.x + 6.0  # a step short of Yan, nearer the door
	check(absf(x - door.global_position.x) < absf(x - yan.global_position.x), "the spot is nearer the door")
	check(await bot.walk_to(x, 4.0), "stand there")
	await bot._frames(4)
	check(w.player.interact_target == door, "main quest tracked: the nearer thing, the door")
	GameState.data["world"]["tracked_quest"] = "side_n03"
	await bot._frames(4)
	check(yan._objective and yan.chosen_objective, "tracking the tool roll marks Yan")
	check(w.player.interact_target == yan.interactable, "and E now reaches Yan")
	GameState.data["world"]["tracked_quest"] = ""
	await bot._frames(4)
	check(w.player.interact_target == door, "untracked: back to the nearer thing")
	await _smithy_stop()
	# The opening: Ling is the main objective beside the notice board, and the
	# board (read first in the story) stays what E reaches there.
	SaveManager.delete_all()
	GameState.new_game()
	Settings.values["ai_enabled"] = false
	GameState.commit("SETUP", [{"op": "set_flag", "key": "ARRIVAL_NOTICE_SEEN"}, {"op": "set_flag", "key": "C01_STALL_SEEN"}], "story", false)
	GameState.data["player"]["spawn_tag"] = "x:%d" % (20 * 32)
	bot = PlaythroughBot.new()
	add_child(bot)
	await bot.start_world()
	await bot.wait_idle()
	var ling: Npc = bot.world.area.npcs["NPC_LING"]
	var board: Interactable = bot.world.area.interactables["notice_board"]
	check(await bot.walk_to(board.global_position.x, 4.0), "at the notice board")
	await bot._frames(4)
	check(ling._objective and not ling.chosen_objective, "Ling is the main objective, not a chosen one")
	check(bot.world.player.interact_target == board, "E at the board still reads the board")
	await _smithy_stop()
