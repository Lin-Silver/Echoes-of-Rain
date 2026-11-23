extends TestCase
## Round 21 (user requests 2026-11-19): explored-area map (M), action bar with
## the key under each icon, pointer hidden in play and shown with Alt, and the
## difficulty fixed at Standard.


func _alt(on: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = KEY_ALT
	e.physical_keycode = KEY_ALT
	e.pressed = on
	Input.parse_input_event(e)
	Input.flush_buffered_events()


## --- Exploration record -----------------------------------------------------------

func test_record_view_marks_only_what_the_camera_shows() -> void:
	GameState.new_game()
	check(MapScreen.visited_areas().is_empty(), "nothing seen on a new game")
	check(MapScreen.record_view("town", Rect2(0, 0, 960, 540)), "first view recorded")
	check(not MapScreen.record_view("town", Rect2(0, 0, 960, 540)), "the same view adds nothing")
	var def := MapScreen.area_def("town")
	var seen := MapScreen.explored_set("town")
	check(MapScreen.is_seen(seen, def, Vector2i(0, 0)) and MapScreen.is_seen(seen, def, Vector2i(29, 16)), "the first screen is seen")
	check(not MapScreen.is_seen(seen, def, Vector2i(60, 13)), "the far end of town is not")
	check(not MapScreen.record_view("dream", Rect2(0, 0, 960, 540)), "the dream is not a place on the map")
	eq(MapScreen.visited_areas(), ["town"], "visited areas")


func test_markers_hide_until_seen() -> void:
	GameState.new_game()
	MapScreen.record_view("town", Rect2(0, 0, 960, 540))
	var def := MapScreen.area_def("town")
	var seen := MapScreen.explored_set("town")
	var shown: Array = []
	for m in MapScreen.markers("town"):
		if MapScreen.is_seen(seen, def, m["tile"]):
			shown.append(m["kind"] + ":" + str(m["tile"].x))
	check(not shown.has("exit:119") and not shown.has("exit:98") and not shown.has("exit:58"),
		"the east gate, the mine portal and the archive are not shown before they are seen")
	check(shown.has("checkpoint:4") and shown.has("travel:6"), "gate checkpoint and travel node")
	MapScreen.record_view("town", Rect2(3040, 0, 960, 736))  # the mine head and the east gate (R23)
	seen = MapScreen.explored_set("town")
	shown.clear()
	for m in MapScreen.markers("town"):
		if MapScreen.is_seen(seen, def, m["tile"]):
			shown.append(m["kind"] + ":" + str(m["tile"].x))
	check(shown.has("exit:119") and shown.has("exit:98"), "the east gate to the forest and the mine portal at the bottom of the dig")


## The map's walkable row equals what the game area uses (so markers sit on the ground).
func test_ground_rows_match_the_game_area() -> void:
	GameState.new_game()
	for id in ["town", "mine", "forest", "tower_inner"]:
		var a := GameArea.new()
		add_child(a)
		a.load_area(id)
		var def := MapScreen.area_def(id)
		var rows := MapScreen.area_rows(def)
		var bad := 0
		for c in range(0, rows[0].length(), 3):
			var gy := a.ground_y_at(c * 32.0 + 16.0)
			if gy < a.size_px.y and MapScreen.ground_row_at(def, rows, c) * 32 != int(gy):
				bad += 1
		eq(bad, 0, id + " ground rows")
		a.queue_free()
	await get_tree().process_frame


func test_explored_is_saved_and_checked() -> void:
	GameState.new_game()
	MapScreen.record_view("town", Rect2(0, 0, 960, 540))
	var text := SaveCodec.encode(GameState.data)
	var back := SaveCodec.decode(text)
	check(back["ok"], "save with explored data loads")
	eq(back["state"]["world"]["explored"]["town"], GameState.data["world"]["explored"]["town"], "explored survives a save")
	var old := GameState.data.duplicate(true)
	old["world"].erase("explored")
	var b2 := SaveCodec.decode(SaveCodec.encode(old))
	check(b2["ok"] and b2["state"]["world"]["explored"] == {}, "an older save without it loads with an empty map")
	var bad := GameState.data.duplicate(true)
	bad["world"]["explored"] = {"nowhere": [1]}
	eq(SaveCodec.decode(SaveCodec.encode(bad)).get("error", ""), "bad_explored", "unknown area rejected")
	bad["world"]["explored"] = {"town": [-1]}
	eq(SaveCodec.decode(SaveCodec.encode(bad)).get("error", ""), "bad_explored", "negative chunk rejected")


## --- In the World -------------------------------------------------------------------

func _world(area_id: String = "town", x: int = 300) -> Node:
	SaveManager.delete_all()
	GameState.new_game()
	Settings.values["gateway_url"] = "http://127.0.0.1:9"
	Settings.values["ai_enabled"] = false
	GameState.commit("SETUP", [{"op": "set_flag", "key": "CLASS_2"}, {"op": "set_player", "key": "class_id", "value": "WARRIOR"},
		{"op": "learn_skill", "skill": "W_A01"}, {"op": "learn_skill", "skill": "W_A02"}, {"op": "init_loadout", "actives": ["W_A01", "W_A02"]},
		{"op": "set_flag", "key": "ARRIVAL_NOTICE_SEEN"}, {"op": "set_flag", "key": "C01_STALL_SEEN"},
		{"op": "set_flag", "key": "MEET_LING"}, {"op": "meet_npc", "npc": "NPC_LING"}, {"op": "set_flag", "key": "QUEST_INVESTIGATIONS_OPEN"},
		{"op": "set_flag", "key": "M00_YAN_TALKED"}, {"op": "set_flag", "key": "FIRST_BELL_ANOMALY"}], "story", false)
	GameState.data["player"]["area"] = area_id
	GameState.data["player"]["position"] = []
	GameState.data["player"]["spawn_tag"] = "x:%d" % x
	var w: Node = load("res://scenes/world/world.tscn").instantiate()
	get_tree().root.add_child(w)
	for i in 12:
		await get_tree().physics_frame
	return w


func _stop(w: Node) -> void:
	_alt(false)
	get_tree().paused = false
	w.queue_free()
	await get_tree().process_frame
	SaveManager.delete_all()
	Settings.values["ai_enabled"] = true


func _key(code: Key) -> void:
	for pressed in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = pressed
		Input.parse_input_event(e)
		await get_tree().process_frame
	await get_tree().process_frame


func test_m_opens_the_map_and_pauses() -> void:
	var w := await _world()
	check(not GameState.data["world"]["explored"].get("town", []).is_empty(), "playing records what is seen")
	await _key(KEY_M)
	check(is_instance_valid(w._map) and get_tree().paused, "M opens the map and pauses")
	var m: MapScreen = w._map
	eq(m.area_id, "town", "the map opens on the current area")
	check(m.find_child("Tab_town", true, false) != null, "a tab for each visited area")
	var r: Rect2 = (m.find_child("MapPanel", true, false) as Control).get_global_rect()
	check(r.position.x >= 0 and r.end.x <= 960 and r.position.y >= 0 and r.end.y <= 540, "panel inside 960x540")
	await _key(KEY_M)
	check(not is_instance_valid(w._map) and not get_tree().paused, "M closes it and resumes")
	await _key(KEY_M)
	await _key(KEY_ESCAPE)
	check(not is_instance_valid(w._map) and not get_tree().paused, "Esc closes the map (not the pause menu)")
	await _stop(w)


func test_map_switches_between_visited_areas() -> void:
	var w := await _world()
	MapScreen.record_view("forest", Rect2(0, 0, 960, 540))
	w.open_map()
	await get_tree().process_frame
	var m: MapScreen = w._map
	eq(m.area_id, "town", "starts on the current area")
	await _key(KEY_D)
	eq(m.area_id, "mine" if MapScreen.visited_areas().has("mine") else "forest", "right: next visited area")
	await _key(KEY_A)
	eq(m.area_id, "town", "left: back")
	for loc in ["en", "zh_CN"]:
		TranslationServer.set_locale(loc)
		for k in ["MAP_LEGEND", "MAP_HINT", "MAP_YOU_ARE_HERE", "MAP_NOTHING_YET"]:
			check(tr(k) != k, "%s in %s" % [k, loc])
	TranslationServer.set_locale("en")
	w.close_map()
	await _stop(w)


func test_quest_hint_after_first_evidence_depends_on_area() -> void:
	var town := await _world()
	eq(town.hud._quest.text, "QUEST_INVESTIGATE", "initial town guide offers all three routes")
	check(GameState.commit("TEST:E_F", [{"op": "add_evidence", "id": "E_F", "source": "test"}], "story", false),
		"record the first evidence")
	eq(town.hud._quest.text, "QUEST_CONTINUE_INVESTIGATION", "already in town: direct the player to a second investigation")
	check(GameState.commit("TEST:E_M", [{"op": "add_evidence", "id": "E_M", "source": "test"}], "story", false),
		"record the second evidence")
	eq(town.hud._quest.text, "QUEST_LINK_EVIDENCE", "two evidence categories: direct the player to the convergence")
	await _stop(town)

	var forest := await _world("forest")
	check(GameState.commit("TEST:E_F", [{"op": "add_evidence", "id": "E_F", "source": "test"}], "story", false),
		"record the forest evidence")
	eq(forest.hud._quest.text, "QUEST_RETURN_TOWN", "away from town: keep the option to return")
	await _stop(forest)


func test_hud_toast_uses_the_bundled_cjk_font() -> void:
	var w := await _world()
	var hud: Hud = w.hud
	hud.show_toast("铃往图书馆去了。")
	var toast := hud._toasts.get_child(-1) as Label
	check(UiTheme.font != null and toast.get_theme_font("font") == UiTheme.font, "HUD toast uses the font shipped in the Web export")
	await _stop(w)


func test_action_bar_shows_keys_under_icons() -> void:
	var w := await _world()
	var hud: Hud = w.hud
	var keys: Array = []
	for s in hud._slots:
		keys.append((s["key"] as Label).text)
	eq(keys, ["1", "2", "3", "4"], "skill keys under the slots")
	check((hud._slots[0]["icon"] as TextureRect).texture != null, "the first skill shows its icon")
	var menu_keys: Array = []
	for c in hud._menu_bar.get_children():
		if c is Label:
			menu_keys.append((c as Label).text)
	eq(menu_keys, ["Tab", "O", "L", "M", "Esc"], "menu keys under the buttons (R25: O, the quest log)")
	for b in hud._menu_buttons:  # R21 art (ui/icons/hud) delivered: icons, no text
		check((b as Button).icon != null and (b as Button).text == "", "%s shows its icon" % b.name)
	for c in hud._skill_bar.get_children() + hud._menu_bar.get_children():
		var r := (c as Control).get_global_rect()
		var top := hud._controls.get_global_rect().position.y
		check(r.position.x >= 0 and r.end.x <= 960 and r.end.y <= top, "%s %s inside the screen, above the controls hint (top %d)" % [c.name, str(r), top])
	await _stop(w)


func test_pointer_hidden_in_play_shown_with_alt() -> void:
	var w := await _world()
	var hud: Hud = w.hud
	w.update_pointer()
	check(not w.pointer_visible(), "free play: pointer hidden")
	check((hud._menu_buttons[0] as Button).mouse_filter == Control.MOUSE_FILTER_IGNORE, "bar lets clicks through")
	_alt(true)
	w.update_pointer()
	check(w.pointer_visible() and hud.pointer_mode, "Alt held: pointer shown, bar clickable")
	check((hud._menu_buttons[0] as Button).mouse_filter == Control.MOUSE_FILTER_STOP, "buttons take clicks")
	# An Alt+click is for the HUD, never an attack.
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	w.player._input(click)
	check(not w.player._consume("attack"), "Alt + click does not attack")
	_alt(false)
	w.player._input(click)
	check(w.player._consume("attack"), "a plain click still attacks")
	w.update_pointer()
	check(not hud.pointer_mode, "Alt released: bar ignores the mouse again")
	hud.toggle_journal()
	check(w.pointer_visible(), "journal open: pointer shown")
	hud.toggle_journal()
	await _stop(w)


func test_bar_buttons_open_their_screens() -> void:
	var w := await _world()
	w._on_hud_action("journal")
	check(w.hud.journal_open(), "journal button")
	w.hud.toggle_journal()
	w._on_hud_action("map")
	check(is_instance_valid(w._map), "map button")
	w.close_map()
	w._on_hud_action("pause")
	check(get_tree().paused and w._pause_layer.visible, "menu button pauses")
	w._set_paused(false)
	w._on_hud_action("inventory")
	await get_tree().process_frame
	check(is_instance_valid(w._menu), "bag button")
	w._menu.queue_free()
	await _stop(w)


func test_difficulty_fixed_at_standard() -> void:
	var keep: Dictionary = Settings.values.duplicate()
	var cfg := ConfigFile.new()
	cfg.set_value("settings", "difficulty", "story")
	cfg.save(Settings.path)
	Settings.values["difficulty"] = "standard"
	Settings.load_settings()
	eq(Settings.get_value("difficulty"), "standard", "a stored difficulty is ignored")
	Settings.save_settings()
	var back := ConfigFile.new()
	back.load(Settings.path)
	check(not back.has_section_key("settings", "difficulty"), "difficulty is not written")
	var menu := SettingsMenu.new()
	add_child(menu)
	await get_tree().process_frame
	for l in menu.find_children("*", "Label", true, false):
		check(not String((l as Label).text).contains("DIFFICULTY"), "no difficulty row")
	menu.queue_free()
	Settings.values = keep
	Settings.save_settings()
	await get_tree().process_frame


## R21 fix: a journal holding only notes or evidence no longer says it is empty.
func test_journal_not_empty_with_only_notes() -> void:
	GameState.new_game()
	GameState.commit("TEST:NOTE", [{"op": "journal_hint", "id": "NOTE_N01"}], "story", false)
	var hud := Hud.new()
	add_child(hud)
	await get_tree().process_frame
	var t := hud.journal_text()
	check(not t.contains(tr("JOURNAL_EMPTY")), "no 'nothing recorded' line when a note is there")
	check(t.contains(tr("NOTE_N01")), "the note is listed")
	GameState.new_game()
	check(hud.journal_text().contains(tr("JOURNAL_EMPTY") + "\n\n"), "an empty journal still says so, on its own line")
	hud.queue_free()
	await get_tree().process_frame


## R21 fix (found in the browser): Alt released while the game had no focus
## left the pointer out. Losing focus now forgets every held key.
func test_focus_loss_forgets_a_held_alt() -> void:
	var w := await _world()
	_alt(true)
	w.update_pointer()
	check(w.pointer_visible(), "Alt held: pointer out")
	InputConfig.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	w.update_pointer()
	check(not Player.pointer_shown() and not w.pointer_visible(), "after losing focus Alt is no longer held")
	check(not w.hud.pointer_mode, "the bar lets clicks through again")
	await _stop(w)
