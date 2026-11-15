extends Node2D
## Runtime world: loads the current area, player, camera, HUD, dialogue and
## pause menu; routes interactions/triggers to story sequences; keeps NPC
## bodies in sync with GameState NPC locations.

const TITLE := "res://scenes/main/boot.tscn"
const LOOK_AHEAD := 56.0

var area: GameArea
var player: Player
var camera: Camera2D
var hud: Hud
var dialogue: DialogueBox
var _pause_layer: CanvasLayer
var _pause_box: VBoxContainer
var _pause_status: Label
var _settings: SettingsMenu
var _busy := false


func _ready() -> void:
	area = GameArea.new()
	area.name = "Area"
	add_child(area)
	area.load_area(String(GameState.data["player"]["area"]))
	area.spawn_npcs()
	area.trigger_entered.connect(_on_trigger)
	for id in area.interactables.keys():
		area.interactables[id].handler = _on_interactable
	for npc_id in area.npcs.keys():
		area.npcs[npc_id].interactable.handler = _on_npc_interact.bind(npc_id)

	player = Player.new()
	player.name = "Player"
	area.add_child(player)
	var saved: Array = GameState.data["player"].get("position", [])
	player.position = Vector2(saved[0], saved[1]) if saved.size() == 2 else area.spawn_point()
	player.interact_target_changed.connect(_on_target_changed)
	player.combat.died.connect(_on_player_died)
	player.combat.parried.connect(func(_a: Node) -> void: hud.show_toast(tr("TOAST_PARRY")))
	area.spawn_enemies()
	for en in area.enemies:
		_hook_enemy(en)

	camera = Camera2D.new()
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = int(area.size_px.x)
	camera.limit_bottom = int(area.size_px.y)
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 6.0
	camera.offset = Vector2(0, -60)
	player.add_child(camera)

	hud = Hud.new()
	hud.area_name_key = area.def["name_key"]
	add_child(hud)
	hud.bind_combat(player.combat)
	dialogue = DialogueBox.new()
	add_child(dialogue)
	dialogue.finished.connect(func() -> void: player.control_enabled = true)
	_build_pause_menu()

	NpcDirector.reset()
	NpcDirector.present_npcs = {}
	for npc_id in area.npcs.keys():
		NpcDirector.present_npcs[npc_id] = true
	NpcDirector.npc_move_requested.connect(_on_npc_move_requested)
	NpcDirector.active = true
	GameState.state_changed.connect(func(_e: String) -> void: _sync_npcs())
	AiClient.check_status()
	SaveManager.request_autosave("enter_area")


func _exit_tree() -> void:
	NpcDirector.active = false
	if NpcDirector.npc_move_requested.is_connected(_on_npc_move_requested):
		NpcDirector.npc_move_requested.disconnect(_on_npc_move_requested)


func _physics_process(_delta: float) -> void:
	GameState.data["player"]["position"] = [roundi(player.position.x), roundi(player.position.y)]
	GameState.data["player"]["location_id"] = _nearest_location(player.position.x)
	camera.offset.x = move_toward(camera.offset.x, LOOK_AHEAD * player.facing, 4.0)
	area.follow_camera(camera.get_screen_center_position())


func _unhandled_input(event: InputEvent) -> void:
	if dialogue.active:
		return
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		if hud.journal_open():
			hud.toggle_journal()
		else:
			_set_paused(not get_tree().paused)
	elif event.is_action_pressed("journal") and not get_tree().paused:
		hud.toggle_journal()


## --- Story routing -------------------------------------------------------

func play_sequence(seq_id: String) -> void:
	if _busy:
		return
	_busy = true
	hud.set_prompt("")
	player.control_enabled = false
	await dialogue.play(seq_id)
	_busy = false
	player.control_enabled = true
	player.refresh_interactions()
	_on_target_changed(player.interact_target)


func _show(keys: Array) -> void:
	if _busy:
		return
	_busy = true
	hud.set_prompt("")
	player.control_enabled = false
	await dialogue.show_lines(keys)
	_busy = false
	player.control_enabled = true


func _on_trigger(t: Dictionary) -> void:
	if t.has("unless_flag") and GameState.has_flag(t["unless_flag"]):
		return
	if t.has("sequence"):
		play_sequence(t["sequence"])


func _on_interactable(it: Interactable, _p: Node) -> void:
	var def: Dictionary = it.get_meta("def")
	match String(def["handler"]):
		"examine":
			_show([def["arg"]])
		"notice_board":
			if not GameState.has_flag("ARRIVAL_NOTICE_SEEN"):
				play_sequence("C01_NOTICE")
			else:
				_show(["C01-04"])
		"library_door":
			_library()
		"supply_crate":
			if GameState.has_flag("CLASS_2"):
				_show(["EXAMINE_CRATE_EMPTY"])
			else:
				_choose_class()


func _on_npc_interact(_it: Interactable, _p: Node, npc_id: String) -> void:
	match npc_id:
		"NPC_LING":
			if GameState.has_flag("MEET_LING"):
				play_sequence("LING_TALK")
			else:
				_meet_ling()
		"NPC_QI":
			_library()
		"NPC_YAN":
			if GameState.has_flag("CLASS_2"):
				_show(["C04-04"])
			else:
				_choose_class()


func _meet_ling() -> void:
	if _busy:
		return
	if not GameState.has_flag("ARRIVAL_NOTICE_SEEN"):
		await play_sequence("C01_NOTICE")
	play_sequence("C02")


func _choose_class() -> void:
	await play_sequence("C04")
	if GameState.has_flag("CLASS_2") and player.combat.class_id == "UNCHOSEN":
		player.refresh_class()
		play_sequence("TUTORIAL_" + String(GameState.data["player"]["class_id"]))


func _hook_enemy(en: Enemy) -> void:
	en.target = player
	en.damaged.connect(func(amount: int, reaction: String) -> void:
		_float_text(en.global_position + Vector2(0, -en.body_size.y - 12), str(amount) if reaction == "" else "%s %d" % [tr("REACTION_" + reaction), amount]))


func _float_text(pos: Vector2, text: String) -> void:
	var l := Label.new()
	l.text = text
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	l.position = pos - Vector2(20, 0)
	l.z_index = 20
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 3)
	area.add_child(l)
	var tw := l.create_tween()
	tw.tween_property(l, "position:y", pos.y - 28, 0.6)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.6)
	tw.tween_callback(l.queue_free)


func _on_player_died() -> void:
	# Checkpoint respawn. Currency drop/recovery is task T08 (not yet built).
	hud.show_toast(tr("TOAST_DEFEATED"))
	player.velocity = Vector2.ZERO
	player.position = area.spawn_point()
	player.combat.heal_full()


func _library() -> void:
	if GameState.has_flag("QUEST_INVESTIGATIONS_OPEN"):
		play_sequence("QI_TALK")
	elif GameState.has_flag("MEET_LING"):
		play_sequence("C03")
	else:
		_show(["EXAMINE_LIBRARY_DOOR", "C03-01"])


func _on_target_changed(target: Node) -> void:
	hud.set_prompt(target.prompt_text() if target is Interactable and not _busy else "")


## --- NPC bodies follow authoritative state --------------------------------

func _on_npc_move_requested(npc_id: String, location_id: String) -> void:
	var n: Npc = area.npcs.get(npc_id)
	if n and area.has_location(location_id):
		n.walk_to(location_id, area.location_x(npc_id, location_id))


func _sync_npcs() -> void:
	for npc_id in area.npcs.keys():
		var n: Npc = area.npcs[npc_id]
		if n.is_walking():
			continue
		var loc := String(GameState.npc(npc_id)["location_id"])
		if area.has_location(loc):
			var x := area.location_x(npc_id, loc)
			if absf(n.position.x - x) > 2.0:
				n.walk_to(loc, x)
	_refresh_notes()


func _refresh_notes() -> void:
	for note in GameState.data["world"]["notes"]:
		var node_name := "Note_" + String(note["id"]).replace(":", "_")
		if area.has_node(node_name) or not area.has_location(note["location"]):
			continue
		var it := Interactable.new()
		it.name = node_name
		it.action_key = "ACT_READ_NOTE"
		var x := area.location_x("", note["location"]) - 20
		it.position = Vector2(x, area.ground_y_at(x))
		it.setup(32, 40)
		var s := Sprite2D.new()
		s.texture = load("res://assets/placeholder/placeholder_prop_note.png")
		s.position = Vector2(0, -24)
		it.add_child(s)
		var npc_id := String(note["npc"])
		var loc := String(note["location"])
		it.handler = func(_i: Interactable, _p: Node) -> void:
			_show_note(npc_id, loc)
		area.add_child(it)


func _show_note(npc_id: String, loc: String) -> void:
	if _busy:
		return
	_busy = true
	player.control_enabled = false
	var text := tr("NOTE_FROM") % [tr(WorldRegistry.npc(npc_id)["name_key"]), tr(WorldRegistry.location(loc)["name_key"])]
	await dialogue.show_lines([text])
	_busy = false
	player.control_enabled = true


func _nearest_location(x: float) -> String:
	var best := "TOWN_GATE"
	var best_d := INF
	for loc_id in WorldRegistry.data()["locations"].keys():
		if not area.has_location(loc_id):
			continue
		var d := absf(area.anchor_x(WorldRegistry.location(loc_id)["anchor"]) - x)
		if d < best_d:
			best_d = d
			best = loc_id
	return best


## --- Pause menu ----------------------------------------------------------

func _build_pause_menu() -> void:
	_pause_layer = CanvasLayer.new()
	_pause_layer.layer = 30
	_pause_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	_pause_layer.visible = false
	add_child(_pause_layer)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_layer.add_child(dim)
	_pause_box = VBoxContainer.new()
	_pause_box.theme = UiTheme.theme
	_pause_box.set_anchors_preset(Control.PRESET_CENTER)
	_pause_box.position = Vector2(-120, -140)
	_pause_box.custom_minimum_size = Vector2(240, 0)
	_pause_box.add_theme_constant_override("separation", 8)
	_pause_layer.add_child(_pause_box)
	var title := Label.new()
	title.text = "PAUSED"
	title.add_theme_font_size_override("font_size", 24)
	_pause_box.add_child(title)
	for entry in [["MENU_RESUME", func() -> void: _set_paused(false)],
			["MENU_SAVE", func() -> void: _pause_status.text = tr("SAVE_OK") if SaveManager.save_game("manual") else tr("SAVE_FAILED")],
			["MENU_EXPORT", func() -> void: _pause_status.text = SaveIO.export_save()],
			["MENU_IMPORT", _on_import],
			["MENU_SETTINGS", _open_settings],
			["MENU_TITLE_SCREEN", _to_title]]:
		var b := Button.new()
		b.text = entry[0]
		b.add_theme_font_size_override("font_size", 24)
		b.pressed.connect(entry[1])
		_pause_box.add_child(b)
	_pause_status = Label.new()
	_pause_status.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_pause_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_pause_status.custom_minimum_size = Vector2(240, 0)
	_pause_box.add_child(_pause_status)


func _set_paused(p: bool) -> void:
	get_tree().paused = p
	_pause_layer.visible = p
	_pause_status.text = ""
	if p:
		(_pause_box.get_child(1) as Button).grab_focus()
	elif _settings:
		_settings.queue_free()
		_settings = null
		_pause_box.visible = true


func _open_settings() -> void:
	_pause_box.visible = false
	_settings = SettingsMenu.new()
	_pause_layer.add_child(_settings)
	_settings.closed.connect(func() -> void:
		_settings.queue_free()
		_settings = null
		_pause_box.visible = true
		(_pause_box.get_child(1) as Button).grab_focus())


func _on_import() -> void:
	SaveIO.import_save(self, func(msg: String, ok: bool) -> void:
		_pause_status.text = msg
		if ok:
			get_tree().paused = false
			get_tree().reload_current_scene())


func _to_title() -> void:
	SaveManager.save_game("to_title")
	get_tree().paused = false
	get_tree().change_scene_to_file(TITLE)
