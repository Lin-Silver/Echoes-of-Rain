extends Node2D
## Runtime world: loads the current area, player, camera, HUD, dialogue and
## pause menu; routes interactions/triggers to story sequences; keeps NPC
## bodies in sync with GameState NPC locations.

signal title_requested
signal area_change_requested(area_id: String)

const TITLE := "res://scenes/main/boot.tscn"
const LOOK_AHEAD := 56.0
## The view centre sits this far above Lian's feet, putting the walking line
## about two thirds down the 540 px screen: the characters stand above the
## action bar and above the dialogue box (top at 370 px), and the painted
## background keeps the upper part of the frame.
const CAMERA_LIFT := -88.0
## Smoothing 6 let a long drop carry Lian's feet to about 80% of the screen
## before the view caught up (R24 play): the camera follows faster while she
## falls faster than an ordinary jump ever does.
const CAMERA_SMOOTHING := 6.0
const CAMERA_FALL_SMOOTHING := 14.0
const FAST_FALL := 700.0
const DREAM_SILHOUETTE := Color(2.6, 2.3, 1.8)

var area: GameArea
var _travelled := false
var player: Player
var camera: Camera2D
var hud: Hud
var dialogue: DialogueBox
var _pause_layer: CanvasLayer
var _pause_box: VBoxContainer
var _pause_status: Label
var _settings: SettingsMenu
var _busy := false
var _menu: GameMenus
var _coins_marker: Area2D
var _map: MapScreen = null
var _quests: QuestLog = null
var feel: CombatFeel
var _shake_applied := Vector2.ZERO
var _boss_stage_seen := ""


func _ready() -> void:
	area = GameArea.new()
	area.name = "Area"
	add_child(area)
	area.load_area(String(GameState.data["player"]["area"]))
	area.spawn_npcs()
	area.trigger_entered.connect(_on_trigger)
	for id in area.interactables.keys():
		_wire(area.interactables[id])
	for npc_id in area.npcs.keys():
		area.npcs[npc_id].interactable.handler = _on_npc_interact.bind(npc_id)
	_attach_lift_ride()

	player = Player.new()
	player.name = "Player"
	area.add_child(player)
	var saved: Array = GameState.data["player"].get("position", [])
	var spawn_tag := String(GameState.data["player"].get("spawn_tag", ""))
	_travelled = spawn_tag != ""  # an area change or travel, not a save being loaded
	GameState.data["player"].erase("spawn_tag")
	if spawn_tag.begins_with("x:"):
		var sx := float(spawn_tag.trim_prefix("x:"))
		player.position = Vector2(sx, area.ground_y_at(sx))
	elif spawn_tag != "":
		player.position = area.spawn_point(spawn_tag)
	else:
		player.position = Vector2(saved[0], saved[1]) if saved.size() == 2 else area.spawn_point()
		# Fight reload policy: an unfinished Warden fight is never resumed from a
		# save; loading into the chamber before the victory starts at the final
		# checkpoint (manual mid-fight saves included). Victory saves keep their spot.
		if area.def["id"] == "tower_core" and not GameState.has_flag("BOSS_DEFEATED"):
			var cp: Dictionary = WorldRegistry.data()["checkpoints"]["CP_TOWER_CORE"]
			var cx := area.tile_x_pos(float(cp["tile_x"]))
			player.position = Vector2(cx, area.ground_y_at(cx))
	player.interact_target_changed.connect(_on_target_changed)
	player.combat.died.connect(_on_player_died)
	player.combat.parried.connect(func(_a: Node) -> void: hud.show_toast(tr("TOAST_PARRY")))
	feel = CombatFeel.new()
	feel.name = "CombatFeel"
	add_child(feel)
	player.combat.parried.connect(func(_a: Node) -> void: feel.parried())
	player.combat.hurt.connect(feel.player_hurt)
	area.spawn_enemies()
	for en in area.enemies:
		_hook_enemy(en)

	camera = Camera2D.new()
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = int(area.size_px.x)
	camera.limit_bottom = int(area.view_bottom())
	camera.limit_smoothed = true
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = CAMERA_SMOOTHING
	camera.offset = Vector2(0, CAMERA_LIFT)
	player.add_child(camera)

	guide = GuideTrail.new()
	guide.name = "GuideTrail"
	guide.area = area
	guide.player = player
	area.add_child(guide)

	hud = Hud.new()
	hud.area_name_key = area.def["name_key"]
	add_child(hud)
	hud.bind_combat(player.combat)
	hud.action_requested.connect(_on_hud_action)
	dialogue = DialogueBox.new()
	dialogue.host = self
	add_child(dialogue)
	Enemy.talk_box = dialogue  # enemies hold while it is open
	dialogue.finished.connect(func() -> void: player.control_enabled = true)
	_build_pause_menu()
	var pause_input := preload("res://scenes/world/pause_input.gd").new()
	pause_input.name = "PauseInput"
	pause_input.world = self
	add_child(pause_input)

	var touch_controls: CanvasLayer = preload("res://scenes/ui/touch_controls.gd").new()
	touch_controls.name = "TouchControls"
	touch_controls.world = self
	if OS.has_feature("web"):
		touch_controls.touch_device_hint = DisplayServer.is_touchscreen_available()
	add_child(touch_controls)

	NpcDirector.reset()
	NpcDirector.present_npcs = {}
	for npc_id in area.npcs.keys():
		NpcDirector.present_npcs[npc_id] = true
	NpcDirector.area = area
	NpcDirector.npc_move_requested.connect(_on_npc_move_requested)
	NpcDirector.npc_enter_requested.connect(_on_npc_enter_requested)
	NpcDirector.plan_updated.connect(_on_plan_updated)
	NpcDirector.arrived.connect(_on_npc_arrived)
	NpcDirector.active = true
	GameState.state_changed.connect(_on_state_changed)
	SaveManager.persist_changed.connect(_on_persist_changed)
	Audio.enter_area(self)
	_refresh_coins_marker()
	_refresh_notes()  # notes left earlier are there when a save is loaded
	if area.def["id"] == "forest":
		GameState.commit("F:ENTERED", [{"op": "set_flag", "key": "F_ENTERED"}], "story")
	elif area.def["id"] == "dream":
		# C00: Lian as a child silhouette in the memory fragment (the art set
		# young_lian already is one; the placeholder is shrunk and tinted).
		if player.art_dir != Player.DREAM_ART:
			player.scale = Vector2(0.75, 0.75)
			player.modulate = Color(0.72, 0.8, 1.0)
		else:
			# The grey-blue silhouette times the dream's dark blue tint came out
			# the colour of the background (R24 browser play): lift it to a pale glow.
			player.modulate = DREAM_SILHOUETTE
	AiClient.check_status()
	SaveManager.request_autosave("enter_area")
	if area.def["id"] == "town":
		_town_arrival.call_deferred()
	elif area.def["id"] == "tower_core":
		_setup_boss()
	_epilogue_on_load.call_deferred(_travelled)


func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE  # menus outside the world use the pointer
	Enemy.talk_box = null
	NpcDirector.active = false
	if NpcDirector.npc_move_requested.is_connected(_on_npc_move_requested):
		NpcDirector.npc_move_requested.disconnect(_on_npc_move_requested)
	if NpcDirector.arrived.is_connected(_on_npc_arrived):
		NpcDirector.arrived.disconnect(_on_npc_arrived)
	if NpcDirector.npc_enter_requested.is_connected(_on_npc_enter_requested):
		NpcDirector.npc_enter_requested.disconnect(_on_npc_enter_requested)
	if NpcDirector.plan_updated.is_connected(_on_plan_updated):
		NpcDirector.plan_updated.disconnect(_on_plan_updated)
	if NpcDirector.area == area:
		NpcDirector.area = null
	if GameState.state_changed.is_connected(_on_state_changed):
		GameState.state_changed.disconnect(_on_state_changed)
	if SaveManager.persist_changed.is_connected(_on_persist_changed):
		SaveManager.persist_changed.disconnect(_on_persist_changed)


## --- R23 guidance: the trail and the objective marker ---------------------------

var guide: GuideTrail
## Doors that lead on but are neither exits nor NpcRoutes links.
const GUIDE_DOORS := {"tower_inner": {"tower_core": "core_door"}}


## Where the guide points in this area: the objective itself when it is here,
## else the door or road of the first step toward its area.
func guide_point() -> Dictionary:
	var o := GuideRules.objective(GameState.data)
	if o.is_empty():
		return {}
	var here := String(area.def["id"])
	if o["area"] == here:
		var at := _objective_point(o)
		return {} if at == Vector2.INF else {"at": at, "via_exit": false, "npc": String(o.get("npc", ""))}
	var door: String = GUIDE_DOORS.get(here, {}).get(String(o["area"]), "")
	if door != "" and area.interactables.has(door):
		return {"at": (area.interactables[door] as Node2D).position, "via_exit": true, "npc": ""}
	var path := NpcRoutes.path(here, String(o["area"]))
	if path.is_empty():
		return {}
	var l := NpcRoutes.direct(here, String(path[0]))
	for it in area.interactables.values():
		var d: Dictionary = it.get_meta("def", {})
		if int(d.get("tile_x", -1)) == int(l["tile_x"]) and String(d.get("handler", "")) in ["exit", "tower_road", "tower_hatch"]:
			return {"at": (it as Node2D).position, "via_exit": true, "npc": ""}
	var x := area.tile_x_pos(float(l["tile_x"]))
	return {"at": Vector2(x, area.ground_y_at(x)), "via_exit": true, "npc": ""}


func _objective_point(o: Dictionary) -> Vector2:
	if o.has("npc"):
		var n: Npc = area.npcs.get(String(o["npc"]))
		return n.position if n != null else Vector2.INF
	if o.has("id"):
		var it: Node2D = area.interactables.get(String(o["id"]))
		return it.position if it != null else Vector2.INF
	if o.has("anchor"):
		var x := area.anchor_x(String(o["anchor"]))
		return Vector2(x, area.ground_y_at(x))
	if o.has("tile"):
		var x := area.tile_x_pos(float(o["tile"]))
		return Vector2(x, area.ground_y_at(x))
	return Vector2.INF


var _guide_npc := ""
var _guide_chosen := false


func _update_guide() -> void:
	if guide == null:
		return
	var g := guide_point()
	guide.target = g.get("at", Vector2.INF)
	guide.via_exit = bool(g.get("via_exit", false))
	var npc := String(g.get("npc", ""))
	var chosen := npc != "" and not QuestRules.tracked(GameState.data) in ["", "main"]
	if npc != _guide_npc or chosen != _guide_chosen or Engine.get_physics_frames() % 30 == 0:  # bodies walk in later too
		for id in area.npcs.keys():
			(area.npcs[id] as Npc).set_objective(id == npc)
			(area.npcs[id] as Npc).chosen_objective = chosen and id == npc
		_guide_npc = npc
		_guide_chosen = chosen


func _physics_process(delta: float) -> void:
	area.update_banners(player.position, delta)
	area.update_near_fade(player.position.y, delta)
	_update_guide()
	GameState.data["player"]["position"] = [roundi(player.position.x), roundi(player.position.y)]
	GameState.data["player"]["location_id"] = _nearest_location(player.position.x)
	# Shake rides on top of the offset; whatever else set it (look-ahead,
	# staging) stays underneath.
	var base := camera.offset - _shake_applied
	base.x = move_toward(base.x, LOOK_AHEAD * player.facing, 4.0)
	# The offset is not held by the camera limits: keep the look-ahead from
	# carrying the view past the map's ends (a one-screen arena gets none).
	var half := get_viewport_rect().size.x * 0.5
	var right := maxf(half, area.size_px.x - half)
	var cx := clampf(player.global_position.x, half, right)
	base.x = clampf(base.x, half - cx, right - cx)
	var follow := CAMERA_FALL_SMOOTHING if player.velocity.y > FAST_FALL else CAMERA_SMOOTHING
	camera.position_smoothing_speed = move_toward(camera.position_smoothing_speed, follow, delta * 40.0)
	_boss_feel()
	_shake_applied = feel.shake_offset
	camera.offset = base + _shake_applied
	area.follow_camera(camera.get_screen_center_position())
	_companion_follow()
	if Engine.get_physics_frames() % 10 == 0:
		_record_view()
	if _qa_observe and Engine.get_physics_frames() % 2 == 0:
		_publish_qa()


## --- Read-only QA observation (Web, opt-in) -----------------------------------
## Only when the page URL carries exactly ?qa_observe=1 (scripted browser checks). It
## publishes what a player can SEE (positions, visible warnings, enemies) to
## window.__eor_qa. It accepts no input and changes nothing; off by default.

var _qa_observe := OS.has_feature("web") and int(JavaScriptBridge.eval("new URLSearchParams(location.search).get('qa_observe') === '1' ? 1 : 0", true)) == 1


func _publish_qa() -> void:
	var o := {"area": area.def["id"], "x": player.position.x, "y": player.position.y, "floor": player.is_on_floor(),
		"hp": player.combat.hp, "busy": _busy or dialogue.active, "mode": dialogue._mode, "line": dialogue.current_line if dialogue._mode == "line" else "",
		"enemies": []}
	for en in area.enemies:
		if is_instance_valid(en) and en.state != "dead" and not en is WardenBoss and not en.immortal:
			# [x, y, kind, warning state, what the warning shows]: the shell's
			# armoured side, the thorn zones on the ground, the elite's warned attack.
			var shown: Variant = null
			if en is EnemyTypes.MossShell:
				shown = en.shell_dir
			elif en is EnemyTypes.ThornVine:
				shown = (en.zones.map(func(z: float) -> float: return en.position.x + z)) if en.state in ["telegraph", "attack"] else []
			elif en is EnemyTypes.ForestRootbinder:
				shown = en.mode if en.state in ["telegraph", "attack"] else ""
			o["enemies"].append([en.position.x, en.position.y, en.enemy_id, en.state, shown, en.hp])
	var bodies := {}
	for id in area.npcs.keys():
		if is_instance_valid(area.npcs[id]):
			bodies[id] = area.npcs[id].position.x
	o["npcs"] = bodies
	o["target"] = String(player.interact_target.get_parent().name) + "/" + String(player.interact_target.name) if is_instance_valid(player.interact_target) else ""
	o["control"] = player.control_enabled
	o["interact"] = player.last_interact
	o["pframe"] = Engine.get_physics_frames()
	o["persist"] = SaveManager.persist_state
	o["paused"] = get_tree().paused
	o["pause_status"] = _pause_status.text if _pause_status != null else ""
	o["fps"] = Engine.get_frames_per_second()
	var on: Array = []
	for k in GameState.data["world"]["flags"].keys():
		if GameState.data["world"]["flags"][k]:
			on.append(k)
	o["flags"] = on
	if boss != null and is_instance_valid(boss):
		var rip: Array = []
		for r in boss.ripples:
			if is_instance_valid(r):
				rip.append([r.position.x, r.speed])
		o["boss"] = {"x": boss.position.x, "stage": boss.stage, "attack": boss.attack, "phase": boss.phase, "exposed": boss.exposed,
			"t": boss.stage_time, "len": boss.stage_len, "wave": boss._wave, "zones": boss.zones, "ripples": rip,
			"left": boss.arena_left, "right": boss.arena_right, "idx": boss._idx}
	o["audio"] = Audio.snapshot()
	o["tracked"] = QuestRules.tracked(GameState.data)
	o["guide"] = [guide.target.x, guide.target.y] if guide != null and guide.target != Vector2.INF else []
	o["hud_quest"] = tr(hud._quest.text)
	o["quest_log"] = is_instance_valid(_quests)
	JavaScriptBridge.eval("window.__eor_qa = " + JSON.stringify(o) + ";", true)


## Called by PauseInput (runs even while paused). Precedence for Esc:
## open modal menu (handles itself) > journal > settings > pause toggle.
## Each press does exactly one thing; key repeat is ignored.
func handle_global_input(event: InputEvent) -> void:
	if event is InputEventKey and event.is_echo():
		return
	if dialogue.active or is_instance_valid(_menu) or _page_open():
		return
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		if hud.journal_open():
			hud.toggle_journal()
		elif _settings != null:
			_close_settings()
		else:
			_set_paused(not get_tree().paused)
	elif event.is_action_pressed("journal") and not get_tree().paused:
		get_viewport().set_input_as_handled()
		hud.toggle_journal()
	elif event.is_action_pressed("inventory") and not get_tree().paused and not _busy and not hud.journal_open():
		get_viewport().set_input_as_handled()
		open_menu("inventory")
	elif event.is_action_pressed("map") and not get_tree().paused and not _busy:
		get_viewport().set_input_as_handled()
		open_map()
	elif event.is_action_pressed("quests") and not get_tree().paused and not _busy:
		get_viewport().set_input_as_handled()
		open_quests()


## --- Pointer and action bar (R21) --------------------------------------------
## The pointer is hidden during free play and shown while Alt is held, or while
## any menu, dialogue, scene or pause screen is up. Runs every frame from
## PauseInput, so it also updates while the game is paused.

func update_pointer() -> void:
	if not is_instance_valid(player) or not is_instance_valid(hud):
		return
	var mode := Input.MOUSE_MODE_VISIBLE if pointer_visible() else Input.MOUSE_MODE_HIDDEN
	if Input.mouse_mode != mode:
		Input.mouse_mode = mode
	var bar := Player.pointer_shown() and not ui_modal()
	if hud.pointer_mode != bar:
		hud.set_pointer_mode(bar)


## A menu, dialogue, scene or pause screen is up (the pointer is needed).
func ui_modal() -> bool:
	return get_tree().paused or _busy or dialogue.active or is_instance_valid(_menu) or _page_open() \
		or hud.journal_open() or not player.control_enabled


func pointer_visible() -> bool:
	return Player.pointer_shown() or ui_modal()


## A menu button on the action bar (clickable only with the pointer shown).
func _on_hud_action(action: String) -> void:
	if dialogue.active or is_instance_valid(_menu) or _page_open() or get_tree().paused or _busy:
		return
	match action:
		"inventory":
			open_menu("inventory")
		"quests":
			open_quests()
		"journal":
			hud.toggle_journal()
		"map":
			open_map()
		"pause":
			_set_paused(true)


## --- Explored map (M) -------------------------------------------------------

## What the camera shows now counts as seen (MapScreen keeps it per area).
func _record_view() -> void:
	var view := get_viewport().get_visible_rect().size
	MapScreen.record_view(String(area.def["id"]), Rect2(camera.get_screen_center_position() - view / 2.0, view))


func open_map() -> void:
	if _page_open() or _busy or dialogue.active or is_instance_valid(_menu):
		return
	if hud.journal_open():
		hud.toggle_journal()
	_record_view()
	_map = MapScreen.new()
	_map.current_area = String(area.def["id"])
	_map.player_pos = player.position
	_map.player_facing = player.facing
	var g := guide_point()
	_map.objective_pos = g.get("at", Vector2.INF)
	_map.objective_area = String(GuideRules.objective(GameState.data).get("area", ""))
	for npc_id in area.npcs.keys():
		_map.npc_pos[npc_id] = (area.npcs[npc_id] as Node2D).position
	_map.closed.connect(close_map)
	Audio.play("ui_open")
	get_tree().paused = true
	add_child(_map)


func close_map() -> void:
	if not is_instance_valid(_map):
		return
	Audio.play("ui_close")
	_map.queue_free()
	_map = null
	get_tree().paused = false


## A full-screen page (map or quest log) is up; it pauses the game.
func _page_open() -> bool:
	return is_instance_valid(_map) or is_instance_valid(_quests)


## --- Quest log (O, R25) ---------------------------------------------------------

func open_quests() -> void:
	if _page_open() or _busy or dialogue.active or is_instance_valid(_menu):
		return
	if hud.journal_open():
		hud.toggle_journal()
	_quests = QuestLog.new()
	_quests.closed.connect(close_quests)
	_quests.track_changed.connect(_on_track_changed)
	Audio.play("ui_open")
	get_tree().paused = true
	add_child(_quests)


func close_quests() -> void:
	if not is_instance_valid(_quests):
		return
	Audio.play("ui_close")
	_quests.queue_free()
	_quests = null
	get_tree().paused = false


## The player tracks another quest: the trail, the NPC marker and the HUD
## line switch at once (the map star reads the same objective when opened).
func _on_track_changed(id: String) -> void:
	_update_guide()
	hud.refresh()
	hud.drop_toasts(_tracking_prefix())  # only the latest choice is worth reading
	hud.show_toast(tr("TOAST_QL_TRACK") % tr(QuestRules.find(GameState.data, id)["title"]))


## "正在跟踪：" / "Tracking: " (the start of every tracking notice).
func _tracking_prefix() -> String:
	return tr("TOAST_QL_TRACK").split("%s")[0]


## A tracked quest that is finished (or was given up in a scene) is no longer
## followed: the guide goes back to the main quest, and the player is told.
func _check_tracked() -> void:
	var want := String(GameState.data["world"].get("tracked_quest", ""))
	if want == "" or QuestRules.can_track(GameState.data, want):
		return
	GameState.data["world"]["tracked_quest"] = ""
	SaveManager.request_autosave("track:done")
	var q := QuestRules.find(GameState.data, want)
	hud.drop_toasts(_tracking_prefix())
	if not q.is_empty() and q["done"]:
		var main := QuestRules.tracked(GameState.data) == "main"
		hud.show_toast(tr("TOAST_QL_DONE" if main else "TOAST_QL_DONE_FREE") % tr(q["title"]))
	hud.refresh()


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
	if t.has("if_flag") and not GameState.has_flag(t["if_flag"]):
		return
	if t.has("sequence"):
		play_sequence(t["sequence"])
	elif t.has("handler"):
		call("_h_" + String(t["handler"]), t)


func _on_interactable(it: Interactable, _p: Node) -> void:
	var def: Dictionary = it.get_meta("def")
	Audio.interact(def)
	match String(def["handler"]):
		"examine":
			_show([def["arg"]])
		"notice_board":
			if not GameState.has_flag("ARRIVAL_NOTICE_SEEN"):
				play_sequence("C01_NOTICE")
			elif GameState.has_flag("N02_NOTICE_POSTED"):  # N02: Qi's annotated notice
				_show(["N02-X-BOARD", "N02-X-TOWNSFOLK"])
			else:
				_show(["C01-04"])
		"library_door":
			_library()
		"supply_crate":
			if GameState.has_flag("CLASS_2"):
				_show(["EXAMINE_CRATE_EMPTY"])
			else:
				_choose_class()
		_:
			call("_h_" + String(def["handler"]), def)


func _on_npc_interact(_it: Interactable, _p: Node, npc_id: String) -> void:
	if _busy:
		return
	if npc_id == "NPC_LING" and _ling_told_pending():  # the news she waited for comes first
		play_sequence("C24_LING_TOLD_IN_TOWN")
		return
	if await _ending_reaction(npc_id):
		return
	if await _c30_line(npc_id):
		return
	var optional := optional_event(npc_id)
	if is_companion(npc_id):
		play_sequence(optional if optional != "" else "LING_COMPANION_TALK")  # R20: her line, then free talk
		return
	match npc_id:
		"NPC_LING":
			if _ling_receives_pending():
				play_sequence("C24_LING_RECEIVES")
			elif _s04_pending() and String(GameState.npc("NPC_LING")["location_id"]) == "TOWN_LIBRARY":
				_s04_offer("S04-X-OFFER", "S04:DECLINED")
			elif GameState.has_flag("MEET_LING"):
				play_sequence(optional if optional != "" else "LING_TALK")
			else:
				_meet_ling()
		"NPC_QI":
			_library(false)
		"NPC_YAN":
			if _yan_story_pending():
				yan_talk()
			else:  # R20: in person, Yan also talks freely (the smithy door still opens the menu)
				_open_smith_after = false
				await play_sequence(optional if optional != "" else "YAN_TALK")
				if _open_smith_after:
					open_menu("smith")
		"NPC_GU":
			_gu_talk()
		"NPC_CHE":
			if GameState.has_flag("BOSS_DEFEATED") and resolution() == "" and not GameState.has_flag("CALIBRATION_SUPPORT"):
				await play_sequence("CHE_CARD")
				if GameState.has_flag("CALIBRATION_SUPPORT"):
					hud.show_toast(tr("TOAST_CARD"))
			else:
				play_sequence(optional if optional != "" else "CHE_TALK")
		"NPC_LI":
			if GameState.has_flag("MEET_LI"):
				play_sequence(optional if optional != "" else "LI_TALK")  # R20: her repeat line, then free talk
			else:
				_h_f00({})


## --- Optional character events N01-N06 (Chapter_01_Full_Script.md) ----------
## None is ever needed to finish the chapter. Each is offered when Lian talks to
## the person it belongs to and its trigger holds; the offer always has a "later"
## answer that falls through to the ordinary talk. Returns the sequence to play,
## or "" for the ordinary talk.
static func optional_event(npc_id: String) -> String:
	var f := func(k: String) -> bool: return GameState.has_flag(k)
	match npc_id:
		"NPC_LING":
			if f.call("LING_LIBRARY_NIGHT") and f.call("N01_BOOK_FOUND") and not f.call("N01_DONE"):
				return "N01"
		"NPC_QI":
			if f.call("N05_FOR_QI") and not f.call("N05_RECORDED"):
				return "N05_QI"
			if f.call("N04_LETTER") and not f.call("N04_QI_CHECKED") and not f.call("N04_DELIVERED"):
				return "N04_QI"
			if f.call("E_S_VERIFIED") and not f.call("N02_DONE"):
				return "N02"
		"NPC_YAN":
			if f.call("N06_PLAN") and not f.call("N06_DONE") and _che_with_yan():
				return "N06"
			if f.call("N03_KIT") and not f.call("N03_DONE"):
				return "N03"
		"NPC_GU":  # only once S02 has been played (it always comes first)
			if not f.call("S02_DONE"):
				return ""
			if f.call("N04_LETTER") and not f.call("N04_DELIVERED"):
				return "N04_GU"
			if (f.call("GU_CONFESSION") or f.call("WARDEN_6")) and not f.call("N05_DONE"):
				return "N05"
		"NPC_CHE":
			if f.call("RESOLUTION_7") and f.call("EV_CHE_REUNION") and not f.call("N06_PLAN") \
					and _in_town(_npc_loc("NPC_CHE")) and _in_town(_npc_loc("NPC_YAN")):
				return "N06_CHE"
		"NPC_LI":
			if f.call("E_F_VERIFIED") and not f.call("N04_LETTER"):
				return "N04_LI"
	return ""


## N06 needs A-Che really standing at the smithy with Yan (no summoning).
static func _che_with_yan() -> bool:
	return _npc_loc("NPC_CHE") == "TOWN_SMITHY" and _npc_loc("NPC_YAN") == "TOWN_SMITHY" \
		and not ProposalValidator.moving(GameState.data, "NPC_CHE")


## N06: A-Che walks to the smithy for real (an authored walk, visible in town).
func _n06_walk() -> void:
	if GameState.commit("N06:PLAN", _move_ops("NPC_CHE", "TOWN_SMITHY") + [{"op": "set_flag", "key": "N06_PLAN"},
			{"op": "journal_hint", "id": "HINT_N06"}], "story"):
		_arrive("NPC_CHE")


## N01: the blank public testimony book on the square (after the library night).
func _h_n01_book(def: Dictionary) -> void:
	await play_sequence("N01_BOOK")
	if GameState.has_flag("N01_BOOK_FOUND"):
		var it: Node = area.interactables.get(def["id"])
		if it:
			area.interactables.erase(def["id"])
			it.queue_free()
			player.refresh_interactions.call_deferred()


## N03: A-Che's old tool cabinet by the smithy; the roll inside is for Yan.
func _h_n03_cabinet(_def: Dictionary) -> void:
	if GameState.has_flag("N03_KIT"):
		_show(["N03-X-EMPTY"])
	elif GameState.has_flag("E_M_VERIFIED") or GameState.has_flag("RESCUE_5"):
		play_sequence("N03_FIND")
	else:
		_show(["N03-X-LOCKED"])


func _meet_ling() -> void:
	if _busy:
		return
	if not GameState.has_flag("ARRIVAL_NOTICE_SEEN"):
		await play_sequence("C01_NOTICE")
	play_sequence("C02")


func _choose_class() -> void:
	var cards := _class_cards()
	await play_sequence("C04")
	if is_instance_valid(cards):
		cards.queue_free()
	if GameState.has_flag("CLASS_2") and player.combat.class_id == "UNCHOSEN":
		player.refresh_class()
		play_sequence("TUTORIAL_" + String(GameState.data["player"]["class_id"]))


## The two class cards (ui/class_*.png) shown above the C04 choice.
func _class_cards() -> CanvasLayer:
	var tex_w := ArtSprites.half_texture(ArtSprites.ROOT + "/ui/class_warrior.png")
	var tex_m := ArtSprites.half_texture(ArtSprites.ROOT + "/ui/class_mage.png")
	if tex_w == null or tex_m == null:
		return null
	var layer := CanvasLayer.new()
	layer.layer = 15
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 24)
	# At 70% the cards end at y 240, above the box once it grows for the choice
	# (at full size the box covered their lower part, R24 play).
	var card := Vector2(tex_w.get_size()) * 0.7
	row.position = Vector2(480 - card.x - 12, 16)
	for t in [tex_w, tex_m]:
		var r := TextureRect.new()
		r.texture = t
		r.custom_minimum_size = card
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		row.add_child(r)
	layer.add_child(row)
	add_child(layer)
	return layer


func _hook_enemy(en: Enemy) -> void:
	en.target = player
	en.defeated.connect(_on_enemy_defeated)
	en.damaged.connect(func(amount: int, reaction: String) -> void:
		feel.enemy_hit(amount, en.hp == 0 and not en.immortal)
		_float_text(en.global_position + Vector2(0, -en.body_size.y - 12), str(amount) if reaction == "" else "%s %d" % [tr("REACTION_" + reaction), amount]))


## The Warden's heavy strikes and its phase changes shake the view once each.
const BOSS_SHAKE := {"SLAM": 4.0, "ECHO": 3.0, "CRYSTALS": 2.5}


func _boss_feel() -> void:
	if not is_instance_valid(boss):
		return
	var seen := "%s:%s:%d" % [boss.stage, boss.attack, boss.phase]
	if seen == _boss_stage_seen:
		return
	_boss_stage_seen = seen
	if boss.stage == "act" and BOSS_SHAKE.has(boss.attack):
		feel.shake(float(BOSS_SHAKE[boss.attack]), 0.25)
	elif boss.stage == "transition":
		feel.shake(6.0, 0.6)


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
	# Death rule (decision 28): drop a small, recoverable share of coins at
	# the spot of death; keep gear, skills, evidence and relationships.
	hud.show_toast(tr("TOAST_DEFEATED"))
	var coins := int(GameState.data["player"]["currency"])
	var drop := int(floor(coins * float(ItemRules.data()["death_drop_ratio"])))
	if drop > 0:
		GameState.commit("DEATH:%d" % GameState.story_revision(), [{"op": "drop_currency", "amount": drop,
			"area": area.def["id"], "x": roundi(player.position.x), "y": roundi(player.position.y)}], "system")
		hud.show_toast(tr("TOAST_COINS_DROPPED") % drop)
	player.velocity = Vector2.ZERO
	player.combat.heal_full()
	if boss_fighting():
		boss.stage = "dormant"  # stops the fight at once; the reload resets it
		hud.hide_boss()
		change_area(area.def["id"], "from_bay")
		return
	var cp_id := String(GameState.data["world"].get("last_respawn", ""))
	var cp: Dictionary = WorldRegistry.data().get("checkpoints", {}).get(cp_id, {})
	if not cp.is_empty() and cp["area"] != area.def["id"]:
		change_area(cp["area"], "x:%d" % int(area.tile_x_pos(float(cp["tile_x"]))))
		return
	var tx: float = float(cp.get("tile_x", area.def["player_spawn_tile"][0]))
	player.position = Vector2(area.tile_x_pos(tx), area.ground_y_at(area.tile_x_pos(tx)))
	_refresh_coins_marker()


## --- Areas, checkpoints, loot ------------------------------------------------

## Moves to another area. spawn_tag is an area spawn name or "x:<px>".
func change_area(area_id: String, spawn_tag: String) -> void:
	GameState.data["player"]["area"] = area_id
	GameState.data["player"]["spawn_tag"] = spawn_tag
	GameState.data["player"]["position"] = []
	SaveManager.save_game("area_change")
	if get_tree().current_scene == self:
		get_tree().reload_current_scene.call_deferred()
	else:
		area_change_requested.emit(area_id)  # embedded (test harness) world


func _h_exit(def: Dictionary) -> void:
	if def.get("lock_in_boss", false) and boss_fighting():
		hud.show_caption(_caption_line("C25-X-NO-RETREAT"))
		return
	for req in def.get("requires", []):
		if not GameState.has_flag(req[0]):
			_show([req[1]])
			return
	if def.has("before_sequence") and not GameState.has_flag(def.get("before_unless", "")):
		await play_sequence(def["before_sequence"])
	if def.has("call"):
		var go: Variant = await call("_x_" + String(def["call"]))
		if typeof(go) == TYPE_BOOL and not go:
			return  # the hook kept Lian here (e.g. she stayed for the library night)
	change_area(def["target_area"], def["target_spawn"])


func _h_checkpoint(t: Dictionary) -> void:
	var id := String(t["arg"])
	if GameState.data["world"].get("last_respawn", "") == id:
		return
	# A respawn checkpoint is NOT a travel node (GDD §5): travel nodes are
	# registered only by reaching their pillar (_h_node_reach / _h_travel_node).
	if GameState.commit("CP:%s:%d" % [id, GameState.story_revision()], [
			{"op": "activate_node", "id": id, "kind": "respawn"}], "system"):
		player.combat.heal_full()
		hud.show_toast(tr("TOAST_CHECKPOINT"))


func _h_pickup(def: Dictionary) -> void:
	var ev := "PICK:%s:%s" % [area.def["id"], def["id"]]
	if GameState.commit(ev, [{"op": "material", "id": def["material"], "amount": int(def["amount"])}], "system"):
		hud.show_toast(tr("TOAST_PICKUP") % [tr(def["material"]), int(def["amount"])])
		var it: Node = area.interactables.get(def["id"])
		if it:
			area.interactables.erase(def["id"])
			it.queue_free()
			player.refresh_interactions.call_deferred()


## Exploration guarantee: fixed contents, granted exactly once.
func _h_chest(def: Dictionary) -> void:
	var ev := "CHEST:%s:%s" % [area.def["id"], def["id"]]
	if GameState.has_event(ev):
		_show(["EXAMINE_CRATE_EMPTY"])
		return
	for req in def.get("requires", []):  # e.g. a class record waits until a class is chosen
		if not GameState.has_flag(req[0]):
			_show([req[1]])
			return
	var c: Dictionary = def["contents"]
	var cls := String(GameState.data["player"]["class_id"])
	var ops: Array = [{"op": "currency", "amount": int(c.get("coins", 0))}]
	for m in c.get("materials", {}).keys():
		ops.append({"op": "material", "id": m, "amount": int(c["materials"][m])})
	var by: Dictionary = c.get("by_class", {}).get(cls, {})
	if by.has("record"):
		ops.append({"op": "material", "id": by["record"], "amount": 1})
	if by.has("equipment"):
		ops.append({"op": "grant_generated", "base": by["equipment"][0], "quality": by["equipment"][1], "seed": ev})
	if GameState.commit(ev, ops, "system"):
		_on_target_changed(player.interact_target)  # the prompt now says examine, not open
		hud.show_toast(tr("TOAST_COINS") % int(c.get("coins", 0)))
		if by.has("record"):
			hud.show_toast(tr("TOAST_PICKUP") % [tr(by["record"]), 1])
			hud.show_toast(tr("SKILL_RECORD_HINT"))
		if by.has("equipment"):
			hud.show_toast(tr("TOAST_ITEM") % [tr(by["equipment"][0]), tr("Q_" + by["equipment"][1])])


func _on_enemy_defeated(en: Enemy) -> void:
	if en is WardenBoss:
		_boss_victory(en)
		return
	if en.enemy_id == "BREAKABLE_ROCK":
		if GameState.commit("BREAK:%s:%s" % [area.def["id"], en.spawn_id], [{"op": "set_flag", "key": "BROKEN_" + en.spawn_id.to_upper()}], "story"):
			hud.show_toast(tr("TOAST_ROCK_BROKEN"))
		return
	if en.enemy_id == "MINE_HEAVY_GUARD":
		GameState.commit("M03:GUARD_DEFEATED", [{"op": "set_flag", "key": "M03_GUARD_CLEARED"}], "story")
	if en.enemy_id == "FOREST_ROOTBINDER":  # optional elite: it stays defeated
		GameState.commit("F:ROOTBINDER_DEFEATED", [{"op": "set_flag", "key": "F_ROOTBINDER_CLEARED"}], "story")
	if en.loot_table == "":
		return
	var key := "%s:%s" % [area.def["id"], en.spawn_id]
	var n := int(GameState.data["world"]["kills"].get(key, 0)) + 1
	var ev := "LOOT:%s:%d" % [key, n]
	var loot := ItemRules.roll_loot(en.loot_table, ev)
	var ops: Array = [{"op": "count_kill", "key": key}, {"op": "currency", "amount": int(loot["coins"])}]
	for m in loot["materials"].keys():
		ops.append({"op": "material", "id": m, "amount": int(loot["materials"][m])})
	for it in loot["equipment"]:
		ops.append({"op": "grant_item", "item": it})
	if GameState.commit(ev, ops, "system"):
		hud.show_toast(tr("TOAST_COINS") % int(loot["coins"]))
		for it in loot["equipment"]:
			hud.show_toast(tr("TOAST_ITEM") % [tr(it["base"]), tr("Q_" + it["quality"])])


func _refresh_coins_marker() -> void:
	if is_instance_valid(_coins_marker):
		_coins_marker.queue_free()
	var d: Variant = GameState.data["world"].get("dropped_currency")
	if typeof(d) != TYPE_DICTIONARY or d["area"] != area.def["id"]:
		return
	_coins_marker = Area2D.new()
	_coins_marker.collision_layer = 0
	_coins_marker.collision_mask = 1
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(28, 40)
	shape.shape = rect
	shape.position = Vector2(0, -20)
	_coins_marker.add_child(shape)
	var s := Sprite2D.new()
	s.texture = load("res://assets/placeholder/placeholder_prop_coins.png")
	s.position = Vector2(0, -6)
	_coins_marker.add_child(s)
	_coins_marker.position = Vector2(d["x"], d["y"])
	_coins_marker.body_entered.connect(_on_coins_touched.bind(int(d["amount"])))
	area.add_child.call_deferred(_coins_marker)


func _on_coins_touched(body: Node, amount: int) -> void:
	if body is Player and GameState.commit("RECOVER:%d" % GameState.story_revision(), [{"op": "recover_currency"}], "system"):
		hud.show_toast(tr("TOAST_COINS_RECOVERED") % amount)
		_coins_marker.queue_free.call_deferred()


## --- Menus ---------------------------------------------------------------------

func open_menu(mode: String) -> void:
	if is_instance_valid(_menu):
		return
	_menu = GameMenus.new()
	add_child(_menu)
	player.control_enabled = false
	_menu.closed.connect(func() -> void:
		player.control_enabled = true
		player.combat.refresh_stats())
	_menu.open(mode, String(GameState.data["player"]["location_id"]))


func _h_skill_desk(_def: Dictionary) -> void:
	open_menu("skills")


func _h_smith(_def: Dictionary) -> void:
	open_menu("smith")


func _h_sequence(def: Dictionary) -> void:
	play_sequence(String(def["arg"]))


## --- Forest (F00-F04) ------------------------------------------------------------

## "In the scene": the NPC's body is in this area and close to Lian.
func npc_here(npc_id: String) -> bool:
	var n: Npc = area.npcs.get(npc_id)
	return n != null and absf(n.position.x - player.position.x) < 480.0


func dialogue_call(name: String) -> void:
	match name:
		"respect_li":
			GameState.commit("F00:LI_RESPONSE", [{"op": "trust", "npc": "NPC_LI", "delta": 5},
				{"op": "remember", "npc": "NPC_LI", "event_id": "F00:LI_RESPECTED", "summary": "Lian agreed to keep to the patrol paths.", "kind": "promise"}], "story")
			# Li only goes ahead to watch the collector if she trusts Lian enough.
			if int(GameState.npc("NPC_LI")["trust_hidden"]) >= 30:
				await dialogue._say("F00-X-RESPECT.b")
				GameState.commit("F00:LI_TO_COLLECTOR", [{"op": "npc_location", "npc": "NPC_LI", "location": "FOREST_COLLECTOR"}], "story")
			else:
				await dialogue._say("F00-X-RESPECT.c")
		"li_trust_3", "li_trust_1", "li_trust_m2":
			var d: int = {"li_trust_3": 3, "li_trust_1": 1, "li_trust_m2": -2}[name]
			if GameState.npc("NPC_LI")["met"]:
				GameState.commit("F04:LI_TRUST", [{"op": "trust", "npc": "NPC_LI", "delta": d}], "story")
		"s01_witness":
			# Qi saw the three records compared: she now knows the purpose as fact.
			if npc_here("NPC_QI"):
				GameState.commit("S01:QI_WITNESS", [{"op": "learn_claim", "npc": "NPC_QI", "claim": "CLAIM_TOWER_PROTECTIVE_PURPOSE", "claim_type": "fact"},
					{"op": "remember", "npc": "NPC_QI", "event_id": "S01:QI_WITNESS", "summary": "Watched Lian cross-check the rubbing, duty log and maintenance summary: the tower was built to isolate.", "kind": "event"}], "story")
		"gu_disclosure":
			await _gu_disclosure()
		"open_smith":
			_open_smith_after = true  # opened once the talk has closed
		"ling_promise_kept":
			_ling_promise_kept()
		"s04_own_words":
			await _s04_own_words()
		"s03_confession":
			if npc_has_claim("NPC_QI", "CLAIM_GU_SIMPLIFIED_CIRCUIT"):
				await dialogue._say("S03-X-CONFESSED")
		"n06_walk":
			_n06_walk()
		"n05_volunteer":
			# N05 after the battle without S02's confession: Gu chooses to say
			# it himself (the script's "战后顾自愿公开"); never forced earlier.
			if not GameState.has_flag("GU_CONFESSION"):
				await dialogue._say("S02-A1")
				await dialogue._say("S02-A2")
				GameState.commit("N05:GU_VOLUNTEERS", [{"op": "set_flag", "key": "GU_CONFESSION"},
					{"op": "journal_hint", "id": "CLAIM:NPC_GU:CLAIM_GU_SIMPLIFIED_CIRCUIT"},
					{"op": "remember", "npc": "NPC_GU", "event_id": "N05:GU_VOLUNTEERS", "summary": "After the tower was settled, I told Lian of my own accord that I helped simplify the reverse-isolation checks long ago.", "kind": "confession"}], "story")


func _h_f00(_t: Dictionary) -> void:
	if GameState.has_flag("MEET_LI"):
		return
	if npc_here("NPC_LI"):
		play_sequence("F00")
	else:
		play_sequence("F00_SIGN")


func _h_high_route(_t: Dictionary) -> void:
	if GameState.commit("F01:HIGH_ROUTE", [{"op": "set_flag", "key": "F_HIGH_ROUTE_OPEN"}], "story"):
		hud.show_toast(tr("TOAST_HIGH_ROUTE"))


func _h_broken_bridge(_def: Dictionary) -> void:
	if GameState.has_flag("F_BRIDGE_FIXED"):
		_show(["F01-X-REPAIRED"])
		return
	if _busy:
		return
	_busy = true
	hud.set_prompt("")
	player.control_enabled = false
	await dialogue._open()
	await dialogue._say("F01-01")
	await dialogue._say("F01-02")
	if npc_here("NPC_LI"):
		await dialogue._say("F01-03")
	if int(GameState.data["player"]["inventory"].get("MAT_FIBER", 0)) >= 2:
		var pick: int = await dialogue._ask_choice([tr("F01-X-OPT-REPAIR"), tr("F01-X-OPT-LEAVE")])
		if pick == 0 and GameState.commit("F01:BRIDGE_FIXED", [{"op": "material", "id": "MAT_FIBER", "amount": -2},
				{"op": "set_flag", "key": "F_BRIDGE_FIXED"}], "story"):
			area.apply_conditional("F_BRIDGE_FIXED")
			await dialogue._say("F01-X-REPAIRED")
	else:
		await dialogue._say("F01-X-NEED-FIBER")
	dialogue._close()
	_busy = false
	player.control_enabled = true


func _h_contact(def: Dictionary) -> void:
	var n := String(def["arg"])
	GameState.commit("F03:CONTACT_" + n, [{"op": "set_flag", "key": "F03_CONTACT_" + n}], "story")
	_show(["F03-X-CONTACT-" + n])


func _h_collector_panel(_def: Dictionary) -> void:
	if GameState.has_flag("E_F_VERIFIED"):
		_show(["F03-X-AFTER"])
		return
	for n in ["1", "2", "3"]:
		if not GameState.has_flag("F03_CONTACT_" + n):
			_show(["F03-X-NEED-CONTACTS"])
			return
	var li_present := npc_here("NPC_LI")
	await play_sequence("F03")
	if li_present:
		GameState.commit("F03:LI_SAW", [{"op": "learn_claim", "npc": "NPC_LI", "claim": "CLAIM_FOREST_REVERSE_LOAD", "claim_type": "fact"},
			{"op": "remember", "npc": "NPC_LI", "event_id": "F03:LI_SAW", "summary": "Watched Lian compare the collector readings: the load runs toward town.", "kind": "event"}], "story")


func _h_f04(_t: Dictionary) -> void:
	play_sequence("F04")


## --- Old Mine (M00-M04) -----------------------------------------------------

## Yan at the smithy: C04 before a class is chosen, M00 when the mine is
## being investigated, M04 after E_M, otherwise the forge (upgrades).
func _h_yan(_def: Dictionary) -> void:
	if not GameState.has_flag("CLASS_2"):
		_choose_class()
	elif String(GameState.npc("NPC_YAN")["location_id"]) != "TOWN_SMITHY":
		play_sequence("YAN_OUT")
	elif not _yan_story_pending() and npc_here("NPC_YAN") and _yan_has_word():
		# R25: Yan stands a step from his door and E often picks the door; what
		# he has to say (an errand handed over, his reaction to the ending, C30)
		# comes first, as at the library door with Qi. The forge stays a talk away.
		_on_npc_interact(null, player, "NPC_YAN")
	else:
		yan_talk()


## Yan has something to say beyond the forge (talking to him plays it).
func _yan_has_word() -> bool:
	if optional_event("NPC_YAN") != "":
		return true
	var res := resolution()
	if res != "" and Loc.sequences.has("END_NPC_YAN_" + res) and not GameState.has_flag("END_HEARD_NPC_YAN"):
		return true
	return GameState.has_flag("C30_DONE") and not GameState.has_flag("C30_HEARD_NPC_YAN")


## Yan's story steps (class, M00, M04) come before free talk with him.
func _yan_story_pending() -> bool:
	return not GameState.has_flag("CLASS_2") 		or (GameState.has_flag("QUEST_INVESTIGATIONS_OPEN") and not GameState.has_flag("M00_YAN_TALKED")) 		or (GameState.has_flag("E_M_VERIFIED") and not GameState.has_flag("M04_DONE"))


var _open_smith_after := false


func yan_talk() -> void:
	if not GameState.has_flag("CLASS_2"):
		_choose_class()
	elif GameState.has_flag("QUEST_INVESTIGATIONS_OPEN") and not GameState.has_flag("M00_YAN_TALKED"):
		await play_sequence("M00")
		open_menu("smith")  # basic upgrade tutorial
	elif GameState.has_flag("E_M_VERIFIED") and not GameState.has_flag("M04_DONE"):
		play_sequence("M04")
	else:
		open_menu("smith")


## Public maintenance cabinet: tools never depend on Yan (M00 fallback).
func _h_tool_cabinet(_def: Dictionary) -> void:
	if GameState.has_flag("M_TOOL_ACCESS"):
		_show(["M00-X-CABINET-EMPTY"])
	else:
		play_sequence("M00_CABINET")


func _h_sequence_once(def: Dictionary) -> void:
	play_sequence(String(def["arg"]))


func _lift_missing() -> PackedStringArray:
	var missing: PackedStringArray = []
	var inv: Dictionary = GameState.data["player"]["inventory"]
	if not GameState.has_flag("M_TOOL_ACCESS"):
		missing.append(tr("MISSING_TOOLS"))
	if int(inv.get("MAT_GEAR", 0)) < 1:
		missing.append(tr("MISSING_GEAR"))
	if int(inv.get("MAT_FUSE", 0)) < 1:
		missing.append(tr("MISSING_FUSE"))
	return missing


## M01: repair (tools + gear + fuse plate) or, once repaired, call the lift.
func _h_lift_control(_def: Dictionary) -> void:
	if _busy or area.lift == null:
		return
	if GameState.has_flag("M_LIFT_FIXED"):
		_ride_lift()
		return
	_busy = true
	hud.set_prompt("")
	player.control_enabled = false
	await dialogue._open()
	await dialogue._say("M01-01")
	if npc_here("NPC_YAN"):
		await dialogue._say("M01-02")
	var missing := _lift_missing()
	if missing.is_empty():
		var pick: int = await dialogue._ask_choice([tr("M01-X-OPT-REPAIR"), tr("M01-X-OPT-LEAVE")])
		if pick == 0 and GameState.commit("M01:LIFT_FIXED", [{"op": "material", "id": "MAT_GEAR", "amount": -1},
				{"op": "material", "id": "MAT_FUSE", "amount": -1}, {"op": "set_flag", "key": "M_LIFT_FIXED"}], "story"):
			await dialogue._say("M01-03")
			dialogue._close()
			hud.show_toast(tr("TOAST_LIFT_REPAIRED"))
			await area.move_lift_to("top")
			_busy = false
			player.control_enabled = true
			return
	else:
		await dialogue._show_text("", tr("M01-X-NEED") % ", ".join(missing), "")
	dialogue._close()
	_busy = false
	player.control_enabled = true


func _ride_lift() -> void:
	if area.lift_moving:
		return
	hud.show_toast(tr("M01-X-RIDE"))
	await area.ride_lift()
	var down: bool = absf(area.lift.position.y - area.lift_y("bottom")) < 2.0
	GameState.commit("LIFT:%d" % GameState.story_revision(), [{"op": "set_flag" if down else "clear_flag", "key": "MINE_LIFT_DOWN"}], "system")


func _attach_lift_ride() -> void:
	if area.lift == null:
		return
	var it := Interactable.new()
	it.name = "I_lift_ride"
	it.action_key = "ACT_RIDE"
	it.position = Vector2(0, 0)
	it.setup(80, 48)
	it.enabled = GameState.has_flag("M_LIFT_FIXED")
	it.handler = _on_lift_ride_used
	area.lift.add_child(it)
	_lift_ride = it


## The world owns this reference; _on_state_changed updates it while the
## world exists, and the connection is removed in _exit_tree.
var _lift_ride: Interactable


func _on_lift_ride_used(_i: Interactable, _p: Node) -> void:
	if GameState.has_flag("M_LIFT_FIXED"):
		_ride_lift()


func _on_state_changed(_event_id: String) -> void:
	_event_fx(_event_id)
	_check_tracked()
	_sync_npcs()
	if is_instance_valid(area):
		for it in area.refresh_interactables(true):  # e.g. N01's book after the library night
			_wire(it)
	if is_instance_valid(_lift_ride):
		_lift_ride.enabled = GameState.has_flag("M_LIFT_FIXED")


## Interaction effects for committed events (they really happened): chest
## opened, item picked up, checkpoint or travel pillar lit, evidence secured.
func _event_fx(event_id: String) -> void:
	if not is_instance_valid(area) or not is_instance_valid(player):
		return
	var parts := event_id.split(":")
	var at := Vector2.INF
	var anim := ""
	if event_id.begins_with("CHEST:") and parts.size() >= 3:
		anim = "chest_open"
		at = _interactable_pos(parts[2])
	elif event_id.begins_with("PICK:") and parts.size() >= 3:
		anim = "pickup"
		at = _interactable_pos(parts[2])
	elif event_id.begins_with("CP:") and parts.size() >= 2:
		anim = "checkpoint_active"
		var cp: Node = area._checkpoint_art.get(parts[1])
		at = (cp as Node2D).position + Vector2(0, -24) if cp != null else player.position + Vector2(0, -24)
	elif event_id.begins_with("FT:") or event_id == "C21:ANCHOR":
		anim = "anchor_active"
		at = player.position + Vector2(0, -32)
	if anim == "":
		var entries: Array = GameState.data["event_ledger"]["event_log"]
		if not entries.is_empty() and entries[-1]["event_id"] == event_id and entries[-1]["ops"].has("add_evidence"):
			anim = "memory_resonance"
			at = player.position + Vector2(0, -40)
	if anim != "":
		ArtSprites.burst(area, "interaction", anim, at if at != Vector2.INF else player.position + Vector2(0, -32))


func _interactable_pos(id: String) -> Vector2:
	var it: Node = area.interactables.get(id)
	return (it as Node2D).position + Vector2(0, -20) if is_instance_valid(it) else Vector2.INF


func _h_side_shaft(_t: Dictionary) -> void:
	if GameState.commit("M01:SIDE_SHAFT", [{"op": "set_flag", "key": "M_SIDE_SHAFT_OPEN"}], "story"):
		hud.show_toast(tr("TOAST_SIDE_SHAFT"))


## M03 gate: defeat the heavy guard, or power it down at the console with tools.
func _h_guard_console(_def: Dictionary) -> void:
	if GameState.has_flag("M03_GUARD_CLEARED"):
		_show(["TOAST_GUARD_DOWN"])
		return
	if not GameState.has_flag("M_TOOL_ACCESS"):
		_show(["M03-X-LEVER-NEED-TOOLS"])
		return
	if GameState.commit("M03:GUARD_CONSOLE", [{"op": "set_flag", "key": "M03_GUARD_CLEARED"}], "story"):
		for en in area.enemies:
			if is_instance_valid(en) and en.enemy_id == "MINE_HEAVY_GUARD":
				en.set_physics_process(false)
				en.remove_from_group("enemies")
				var tw := en.create_tween()
				tw.tween_property(en, "modulate", Color(0.3, 0.3, 0.3, 0.0), 1.0)
				tw.tween_callback(en.queue_free)
		_show(["M03-X-LEVER"])


func _m03_gate() -> String:
	if not GameState.has_flag("M03_GUARD_CLEARED"):
		return "M03-X-GUARD"
	return ""


func _h_m03_params(_def: Dictionary) -> void:
	var gate := _m03_gate()
	if gate != "":
		_show([gate])
		return
	GameState.commit("M03:PARAMS", [{"op": "set_flag", "key": "M03_PARAMS_COMPARED"}], "story")
	_show(["M03-X-PARAMS"])


func _h_m03_switch(_def: Dictionary) -> void:
	var gate := _m03_gate()
	if gate == "" and not GameState.has_flag("M03_PARAMS_COMPARED"):
		gate = "M03-X-NEED-PARAMS"
	if gate == "" and not GameState.has_flag("M_TOOL_ACCESS"):
		gate = "M03-X-NEED-TOOLS"
	if gate != "":
		_show([gate])
		return
	GameState.commit("M03:CIRCUIT_OFF", [{"op": "set_flag", "key": "M03_CIRCUIT_OFF"}], "story")
	_show(["M03-X-DISCONNECT"])


## Step 3: only with the guard cleared, readings compared and the inspection
## circuit disconnected does observing the prism grant E_M (once).
func _h_m03_prism(_def: Dictionary) -> void:
	if GameState.has_flag("E_M_VERIFIED"):
		_show(["M03-X-AFTER"])
		return
	var gate := _m03_gate()
	if gate == "" and not GameState.has_flag("M03_PARAMS_COMPARED"):
		gate = "M03-X-NEED-PARAMS"
	if gate == "" and not GameState.has_flag("M03_CIRCUIT_OFF"):
		gate = "M03-X-NEED-DISCONNECT"
	if gate != "":
		_show([gate])
		return
	play_sequence("M03")


func _library(from_door: bool = true) -> void:
	if _c30_ready():
		await _c30()
		return
	if from_door and ProposalValidator.c30_due(GameState.data):
		_show(["C30-X-QI-AWAY"])  # not standing at her desk yet (no invented scene)
		return
	if _s04_pending() and String(GameState.npc("NPC_LING")["location_id"]) == "TOWN_LIBRARY":
		_s04_offer("S04-X-OFFER", "S04:DECLINED")
	elif (not from_door or npc_here("NPC_QI")) and optional_event("NPC_QI") != "":
		# Qi herself, or the library door with Qi standing beside it (E often
		# picks the door: they are a step apart).
		play_sequence(optional_event("NPC_QI"))
	elif GameState.has_flag("QUEST_INVESTIGATIONS_OPEN"):
		play_sequence("QI_TALK")
	elif GameState.has_flag("MEET_LING"):
		play_sequence("C03")
	else:
		_show(["EXAMINE_LIBRARY_DOOR", "C03-01"])


## --- Scripted-scene helpers --------------------------------------------------

func _begin_scene() -> bool:
	if _busy:
		return false
	_busy = true
	hud.set_prompt("")
	player.control_enabled = false
	await dialogue._open()
	return true


func _end_scene() -> void:
	dialogue._close()
	_busy = false
	player.control_enabled = true
	player.refresh_interactions()
	_on_target_changed(player.interact_target)


## True if the NPC holds the claim as fact or as a received report.
func npc_has_claim(npc_id: String, claim_id: String) -> bool:
	var st := GameState.npc(npc_id)
	if st["known_claims"].has(claim_id):
		return true
	for rc in st["received_claims"]:
		if rc["claim"] == claim_id:
			return true
	return false


## --- Archive (S00-S01) -------------------------------------------------------

## Qi only comes down if she is actually at the library next to the door and
## is willing (trust); otherwise the public archive is open without her.
func _x_enter_archive() -> void:
	var qi := GameState.npc("NPC_QI")
	if String(qi["location_id"]) == "TOWN_LIBRARY" and npc_here("NPC_QI") and int(qi["trust_hidden"]) >= 30:
		GameState.commit("S:QI_TO_ARCHIVE:%d" % GameState.story_revision(), [{"op": "npc_location", "npc": "NPC_QI", "location": "ARCHIVE_READING_ROOM"}], "story", false)
		await _show(["S-X-QI-OPENS"])
	else:
		await _show(["S-X-PUBLIC-HOURS"])


func _x_leave_archive() -> void:
	if String(GameState.npc("NPC_QI")["location_id"]) == "ARCHIVE_READING_ROOM":
		GameState.commit("S:QI_BACK:%d" % GameState.story_revision(), [{"op": "npc_location", "npc": "NPC_QI", "location": "TOWN_LIBRARY"}], "story", false)


## S00: the public ledger (missing leaf) and the loan register (taken out
## decades ago). Both read -> the missing-page finding; never E_S by itself.
func _h_s00_item(def: Dictionary) -> void:
	var which := String(def["arg"])
	GameState.commit("S00:READ_" + which, [{"op": "set_flag", "key": "S00_%s_READ" % which}], "story")
	await _show(["S00-X-" + which])
	if GameState.has_flag("S_ARCHIVE_MISSING_PAGE_FOUND"):
		return
	if GameState.has_flag("S00_LEDGER_READ") and GameState.has_flag("S00_REGISTER_READ"):
		await play_sequence("S00")
	else:
		await _show(["S00-X-NEED-OTHER"])


const S01_MATERIALS := {"RUBBING": ["S01-01", "MISSING_RUBBING"], "DUTY_LOG": ["S01-X-DUTY-LOG", "MISSING_DUTY_LOG"],
	"SUMMARY": ["S01-X-SUMMARY", "MISSING_SUMMARY"]}


func _h_s01_material(def: Dictionary) -> void:
	var which := String(def["arg"])
	GameState.commit("S01:READ_" + which, [{"op": "set_flag", "key": "S01_%s_READ" % which}], "story")
	_show([S01_MATERIALS[which][0]])


## S01: the player must actually compare the three public records and pick the
## conclusion they support; only then is E_S verified (once).
func _h_s01_collate(_def: Dictionary) -> void:
	if GameState.has_flag("E_S_VERIFIED"):
		_show(["S01-X-AFTER"])
		return
	var missing: PackedStringArray = []
	for k in S01_MATERIALS.keys():
		if not GameState.has_flag("S01_%s_READ" % k):
			missing.append(tr(S01_MATERIALS[k][1]))
	if not await _begin_scene():
		return
	if not missing.is_empty():
		await dialogue._show_text("", tr("S01-X-DESK-NEED") % ", ".join(missing), "")
		_end_scene()
		return
	await dialogue._say("S01-X-DESK-ASK")
	var pick: int = await dialogue._ask_choice([tr("S01-X-OPT-THEFT"), tr("S01-X-OPT-ISOLATE"), tr("S01-X-OPT-RAIN"), tr("S01-X-OPT-LATER")])
	match pick:
		0:
			await dialogue._say("S01-X-WRONG-THEFT")
		1:
			await dialogue._run_steps(Loc.sequences["S01"]["steps"])
		2:
			await dialogue._say("S01-X-WRONG-RAIN")
	_end_scene()


func _h_s_ladder(_def: Dictionary) -> void:
	if GameState.commit("S:LADDER", [{"op": "set_flag", "key": "S_LADDER_SET"}], "story"):
		area.apply_conditional("S_LADDER_SET")
		hud.show_toast(tr("TOAST_LADDER_SET"))
		_show(["S-X-LADDER"])
	else:
		_show(["S-X-LADDER-DONE"])


## Records cage: the call number comes from the public loan register (S00).
func _h_s_cage_lock(_def: Dictionary) -> void:
	if GameState.has_flag("S_CAGE_OPEN"):
		_show(["S-X-CAGE-OPENED"])
		return
	if not GameState.has_flag("S00_REGISTER_READ"):
		_show(["S-X-CAGE-NEED"])
		return
	if not await _begin_scene():
		return
	await dialogue._say("S-X-CAGE-PROMPT")
	var pick: int = await dialogue._ask_choice([tr("S-X-OPT-T71"), tr("S-X-OPT-T17"), tr("S-X-OPT-B17"), tr("S-X-OPT-LEAVE")])
	if pick == 1:
		if GameState.commit("S:CAGE_OPEN", [{"op": "set_flag", "key": "S_CAGE_OPEN"}], "story"):
			area.apply_conditional("S_CAGE_OPEN")
			hud.show_toast(tr("TOAST_CAGE_OPEN"))
		await dialogue._say("S-X-CAGE-OPEN")
	elif pick != 3:
		await dialogue._say("S-X-CAGE-WRONG")
	_end_scene()


## --- Gu (S02) and the Qi-Gu argument (S03) ------------------------------------

func _gu_talk() -> void:
	if GameState.data["world"]["evidence_ids"].is_empty():
		play_sequence("GU_IDLE")
	elif not GameState.has_flag("S02_DONE"):
		play_sequence("S02")
	elif optional_event("NPC_GU") != "":
		play_sequence(optional_event("NPC_GU"))
	elif not GameState.has_flag("GU_CONFESSION"):
		play_sequence("GU_REVISIT")
	else:
		play_sequence("GU_AFTER")


## Gu confesses only if he knows it, the share policy (trust) allows it and a
## story condition (some verified evidence) holds. Never forced by the player.
func _gu_disclosure() -> void:
	if GameState.has_flag("GU_CONFESSION"):
		return
	if not ProposalValidator.can_disclose(GameState.data, "NPC_GU", "CLAIM_GU_SIMPLIFIED_CIRCUIT"):
		await dialogue._say("S02-B1")
		await dialogue._say("S02-B2")
		return
	await dialogue._say("S02-A1")
	await dialogue._say("S02-A2")
	var ops: Array = [{"op": "set_flag", "key": "GU_CONFESSION"},
		{"op": "journal_hint", "id": "CLAIM:NPC_GU:CLAIM_GU_SIMPLIFIED_CIRCUIT"},
		{"op": "remember", "npc": "NPC_GU", "event_id": "S02:GU_CONFESSION", "summary": "Told Lian he helped simplify the reverse-isolation checks long ago, to spare the townsfolk.", "kind": "confession"}]
	if npc_here("NPC_QI"):  # Qi heard it herself: a sourced report, not a promoted fact.
		ops.append({"op": "learn_claim", "npc": "NPC_QI", "claim": "CLAIM_GU_SIMPLIFIED_CIRCUIT", "claim_type": "reported_claim",
			"origin": "NPC_GU", "sender": "NPC_GU", "scope": "witnessed"})
	GameState.commit("S02:GU_CONFESSION", ops, "story")


## S03 needs both of them actually here (no teleporting for the drama).
func _h_s03(_t: Dictionary) -> void:
	if GameState.has_flag("S03_DONE") or _busy:
		return
	if not (GameState.has_flag("E_S_VERIFIED") or npc_has_claim("NPC_QI", "CLAIM_TOWER_PROTECTIVE_PURPOSE")):
		return
	if npc_here("NPC_QI") and npc_here("NPC_GU"):
		play_sequence("S03")


## --- Ling's rainy night at the library (S04) ------------------------------------

func _ling_in_town() -> bool:
	var loc := WorldRegistry.location(String(GameState.npc("NPC_LING")["location_id"]))
	return GameState.has_flag("MEET_LING") and loc.get("area", "") == "town"


func _s04_pending() -> bool:
	return GameState.has_flag("S04_INVITED") and not GameState.has_flag("LING_LIBRARY_NIGHT") and not GameState.has_flag("S04_DECLINED")


## First return to town after ANY verified route evidence: Ling invites Lian
## and walks to the library (a real move, visible in town).
func _town_arrival() -> void:
	await get_tree().physics_frame
	if not is_inside_tree():
		return
	if not GameState.has_flag("S04_INVITED") and not GameState.has_flag("LING_LIBRARY_NIGHT") and not GameState.has_flag("S04_LING_AWAY") \
			and not ConvergenceRules.verified_routes(GameState.data).is_empty() and GameState.has_flag("MEET_LING") and not _ling_in_town():
		# Truthful: she is simply not here. The invitation waits for her return.
		if GameState.commit("S04:LING_AWAY", [{"op": "set_flag", "key": "S04_LING_AWAY"}, {"op": "journal_hint", "id": "NOTE_S04_LING_AWAY"}], "story"):
			hud.show_caption(tr("S04-X-AWAY"), 5.0)
	if not GameState.has_flag("S04_INVITED") and not GameState.has_flag("LING_LIBRARY_NIGHT") \
			and not ConvergenceRules.verified_routes(GameState.data).is_empty() and _ling_in_town():
		var here := npc_here("NPC_LING")
		if GameState.commit("S04:INVITE", [{"op": "set_flag", "key": "S04_INVITED"},
				{"op": "npc_location", "npc": "NPC_LING", "location": "TOWN_LIBRARY"}, {"op": "journal_hint", "id": "HINT_LING_LIBRARY"}], "story"):
			if here:
				await _show(["S04-X-INVITE"])
			hud.show_toast(tr("TOAST_LING_TO_LIBRARY"))
	if GameState.has_flag("GATHER_3") and not GameState.has_flag("C20_LINKED"):
		await _c20()


## Offer the scene (stay / not tonight). decline_event records the refusal once.
func _s04_offer(prompt_line: String, decline_event: String) -> void:
	if not await _begin_scene():
		return
	await dialogue._say(prompt_line)
	var pick: int = await dialogue._ask_choice([tr("S04-X-OPT-STAY"), tr("S04-X-OPT-LATER")])
	if pick == 0:
		if String(GameState.npc("NPC_LING")["location_id"]) != "TOWN_LIBRARY":
			GameState.commit("S04:LING_TO_LIBRARY", [{"op": "npc_location", "npc": "NPC_LING", "location": "TOWN_LIBRARY"}], "story")
		if not npc_here("NPC_LING"):  # scene cut: Lian walks back to the library
			await dialogue._say("S04-X-WALK")
			var x := area.anchor_x("library")
			player.position = Vector2(x, area.ground_y_at(x))
		await dialogue._run_steps(Loc.sequences["S04"]["steps"])
	else:
		if npc_here("NPC_LING"):
			await dialogue._say("S04-X-LATER")
		var key := "S04_DECLINED" if decline_event == "S04:DECLINED" else "S04_FALLBACK_DECLINED"
		GameState.commit(decline_event, [{"op": "set_flag", "key": key}], "story")
	_end_scene()


## S04 "answer in your own words": a local, deterministic matcher maps the text
## to one of the four authored attitudes; the player confirms, then the authored
## branch plays (same lines, same single S04:RESPONSE commit). No AI is involved
## and nothing claims otherwise; Esc / no match returns to the four choices.
const S04_INTENTS := {
	"A": ["afraid", "scared", "fear", "frighten", "worried", "i am too", "yes", "害怕", "怕", "恐惧", "担心", "会的", "我也会"],
	"B": ["stay", "with you", "here with", "lamp", "keep you company", "sit with", "陪", "留下", "留到", "在这里", "一起待"],
	"C": ["write", "record", "note", "source", "plan", "list", "time and", "记录", "记下", "写下", "来源", "计划", "线索", "时间"],
	"D": ["can't promise", "cannot promise", "not my problem", "don't want", "leave it", "whatever", "no.", "不能保证", "不想", "别问", "与我无关", "算了", "无所谓"],
}
const S04_NEGATED_FEAR := ["not afraid", "not scared", "never afraid", "不怕", "不害怕", "没什么好怕"]


static func s04_intent(text: String) -> String:
	var t := text.to_lower().strip_edges()
	if t == "":
		return ""
	for n in S04_NEGATED_FEAR:
		if t.contains(n):
			return "D"
	var best := ""
	var best_n := 0
	var tie := false
	for k in ["A", "B", "C", "D"]:
		var n := 0
		for w in S04_INTENTS[k]:
			if t.contains(w):
				n += 1
		if n > best_n:
			best = k
			best_n = n
			tie = false
		elif n == best_n and n > 0:
			tie = true
	return "" if tie else best


func _s04_own_words() -> void:
	var opts: Array = []
	for st in Loc.sequences["S04"]["steps"]:
		if st.has("choice"):
			opts = st["choice"]
	await dialogue._say("S04-X-OWN-PROMPT")
	var said: String = await dialogue._ask_text(tr("S04_OWN_PLACEHOLDER"))
	var k := s04_intent(said)
	var idx := -1
	if k != "":
		idx = "ABCD".find(k)
		await dialogue._show_text("", tr("S04-X-OWN-MATCH") % tr(String(opts[idx]["label"])), tr("S04_LOCAL_MATCH_TAG"))
		if await dialogue._ask_choice([tr("S04-X-OWN-YES"), tr("S04-X-OWN-NO")]) != 0:
			idx = -1
	elif said.strip_edges() != "":
		await dialogue._say("S04-X-OWN-NOMATCH")
	if idx < 0:
		var labels: Array = []
		for i in 4:
			labels.append(tr(String(opts[i]["label"])))
		idx = await dialogue._ask_choice(labels)
	else:
		GameState.commit("S04:OWN_WORDS", [{"op": "set_flag", "key": "S04_OWN_WORDS"}], "story")
	await dialogue._run_steps(opts[idx]["steps"])


## --- Convergence (C20) and the tower forecourt (C21) ------------------------------

## C20 linkage: the player pairs two verified evidence classes. Independent of
## the GATHER_3 commit (C20_LINKED flag), so the scene is never skipped because
## GATHER_3 already exists, and it grants no reward.
func _c20() -> void:
	var routes := ConvergenceRules.verified_routes(GameState.data)
	if routes.size() < 2 or GameState.has_flag("C20_LINKED"):
		return
	if not await _begin_scene():
		return
	await dialogue._say("C20-01")
	await dialogue._say("C20-X-LINK-ASK")
	var pairs: Array = []
	var labels: Array = []
	for i in routes.size():
		for j in range(i + 1, routes.size()):
			pairs.append([routes[i], routes[j]])
			labels.append(tr("C20-X-PAIR") % [tr(routes[i]), tr(routes[j])])
	labels.append(tr("C20-X-OPT-LATER"))
	var pick: int = await dialogue._ask_choice(labels)
	if pick < pairs.size():
		var steps: Array = [{"say": "C20-02", "if_npc_here": "NPC_QI"}, {"say": "C20-03", "if_npc_here": "NPC_LING"},
			{"say": "C20-04"}, {"say": "C20-05", "if_npc_here": "NPC_QI"}, {"say": "C20-X-PUBLIC-MAP", "unless_npc_here": "NPC_QI"},
			{"commit": {"event": "C20:LINKED", "ops": [{"op": "set_flag", "key": "C20_LINKED"}, {"op": "set_flag", "key": "TOWER_ACCESS_READY"},
				{"op": "set_flag", "key": "C20_PAIR_%s_%s" % pairs[pick]}, {"op": "journal_hint", "id": "NOTE_C20_ROUTE_MAP"}]}}]
		if routes.size() < 3:
			steps.append({"say": "C20-X-THIRD-OPTIONAL"})
		await dialogue._run_steps(steps)
	_end_scene()


## The tower road at the far end of the Sunken Forest. Two verified evidence
## classes and the C20 linkage are required (the fence is the town's seal).
func _h_tower_road(_def: Dictionary) -> void:
	if not GameState.has_flag("GATHER_3"):
		_show(["C20-X-NEED"])
		return
	if not GameState.has_flag("C20_LINKED"):
		await _c20()
		if not GameState.has_flag("C20_LINKED"):
			return
	change_area("tower", "from_forest")


## East village gate. Once the tower is open to her, Ling's library night is
## offered once here, before Lian sets out for the tower (S04 fallback): she is
## still in town, and so is Ling. Returns false when Lian stays.
func _x_east_gate() -> bool:
	if not GameState.has_flag("C20_LINKED") or GameState.has_flag("LING_LIBRARY_NIGHT") or GameState.has_flag("S04_FALLBACK_OFFERED"):
		return true
	if _ling_in_town():
		GameState.commit("S04:FALLBACK_OFFERED", [{"op": "set_flag", "key": "S04_FALLBACK_OFFERED"}], "story")
		await _s04_offer("S04-X-FALLBACK", "S04:FALLBACK_DECLINED")
		return not GameState.has_flag("LING_LIBRARY_NIGHT")
	if not GameState.has_flag("S04_FALLBACK_AWAY") and GameState.has_flag("MEET_LING"):
		# Ling is away: no offer (nobody to offer it); say so once and go on.
		GameState.commit("S04:FALLBACK_AWAY", [{"op": "set_flag", "key": "S04_FALLBACK_AWAY"}], "story")
		await _show(["S04-X-AWAY-FALLBACK"])
	return true


func _h_c21_enter(_t: Dictionary) -> void:
	if not GameState.has_flag("TOWER_FORECOURT_REACHED"):
		play_sequence("C21_ENTER")


## Fixed node: registered (respawn + travel record) but travel stays locked
## until the Boss is defeated (decision 29). No travel action exists here.
func _h_tower_anchor(_def: Dictionary) -> void:
	if GameState.commit("C21:ANCHOR", [{"op": "activate_node", "id": "CP_TOWER_FORECOURT", "kind": "respawn"},
			{"op": "activate_node", "id": "FT_TOWER_FORECOURT", "kind": "travel"},
			{"op": "set_flag", "key": "TOWER_ANCHOR_ACTIVATED"}], "story"):
		player.combat.heal_full()
		hud.show_toast(tr("TOAST_NODE_REGISTERED"))
		if bool(GameState.data["world"]["fast_travel_unlocked"]):
			# First touched after the Warden: C21-X-ANCHOR says travel is still
			# sealed, which is no longer true (R24 play). Offer travel at once.
			_use_travel_node("FT_TOWER_FORECOURT")
		else:
			_show(["C21-X-ANCHOR"])
	elif bool(GameState.data["world"]["fast_travel_unlocked"]):
		_use_travel_node("FT_TOWER_FORECOURT")
	else:
		_show(["C21-X-ANCHOR-DONE"])


func _h_tower_marks(_def: Dictionary) -> void:
	var keys: Array = ["C21-X-MARKS"]
	for e in ConvergenceRules.verified_routes(GameState.data):
		keys.append("C21-X-MARKS-" + String(e).trim_prefix("E_"))
	keys.append("C21-X-MARKS-AFTER")
	GameState.commit("C21:MARKS", [{"op": "set_flag", "key": "TOWER_MARKS_COMPARED"}], "story")
	_show(keys)


func _h_tower_gate(_def: Dictionary) -> void:
	_show(["C21-X-GATE"])


## The real way in: the maintenance hatch on top of the scaffold.
func _h_tower_hatch(_def: Dictionary) -> void:
	if GameState.commit("C21:HATCH", [{"op": "set_flag", "key": "TOWER_INNER_PATH_FOUND"}, {"op": "journal_hint", "id": "NOTE_C21_HATCH"}], "story"):
		await _show(["C21-X-HATCH"])
	change_area("tower_inner", "from_forecourt")


## --- Tower interior: C22 watch room, C23 maintenance bay, C24 rescue ----------

func _h_c22_enter(_t: Dictionary) -> void:
	if not GameState.has_flag("C22_ENTERED"):
		play_sequence("C22_ENTER")


const C22_RECORDS := {"A": ["C22-X-REC-A", "MISSING_TIMING_A"], "B": ["C22-X-REC-B", "MISSING_TIMING_B"]}
## Lamp schedules in REAL seconds, matching the timing records: the signal hits
## at 5/6/7/9/10 s and repeats every 20 s (record B, caption C22-X-PATTERN);
## the 12 s main beat; the 5 s setting has no repeating pattern.
const C22_SIGNAL := {"beats": [5.0, 6.0, 7.0, 9.0, 10.0], "period": 20.0, "cycles": 3}
const C22_MAIN_BEAT := {"beats": [0.0], "period": 12.0, "cycles": 3}
const C22_NOISE := {"beats": [0.4, 1.7, 2.1, 4.6], "period": 5.0, "cycles": 3}


func _h_c22_record(def: Dictionary) -> void:
	var which := String(def["arg"])
	GameState.commit("C22:READ_" + which, [{"op": "set_flag", "key": "C22_RECORD_%s_READ" % which}], "story")
	_show([C22_RECORDS[which][0]])


## C22: tune the receiver to the interval the two timing records imply (a 20 s
## second layer, not the 12 s main beat). The lamp and the caption carry the
## rhythm, so hearing is never required. E_T is verified once; it locates the
## signal's source but does NOT confirm that A-Che is alive now (NAR-04).
func _h_c22_receiver(_def: Dictionary) -> void:
	if GameState.has_flag("E_T_VERIFIED"):
		_blink_receiver(C22_SIGNAL)
		_show(["C22-X-AFTER"])
		return
	var missing: PackedStringArray = []
	for k in C22_RECORDS.keys():
		if not GameState.has_flag("C22_RECORD_%s_READ" % k):
			missing.append(tr(C22_RECORDS[k][1]))
	if not await _begin_scene():
		return
	if not missing.is_empty():
		await dialogue._show_text("", tr("C22-X-NEED") % ", ".join(missing), "")
		_end_scene()
		return
	await dialogue._say("C22-X-ASK")
	var pick: int = await dialogue._ask_choice([tr("C22-X-OPT-12"), tr("C22-X-OPT-20"), tr("C22-X-OPT-5"), tr("C22-X-OPT-LEAVE")])
	match pick:
		0:
			_blink_receiver(C22_MAIN_BEAT)
			await dialogue._say("C22-X-WRONG-12")
		1:
			_blink_receiver(C22_SIGNAL)
			await dialogue._run_steps(Loc.sequences["C22_DECODED"]["steps"])
		2:
			_blink_receiver(C22_NOISE)
			await dialogue._say("C22-X-WRONG-5")
	_end_scene()
	if pick == 1 and GameState.has_flag("C22_STAIR_OPEN"):
		area.apply_conditional("C22_STAIR_OPEN")
		hud.show_toast(tr("TOAST_E_T"))


## The receiver's indicator lamp flashes on the schedule's beats in real time
## (0.3 s each). A new demonstration replaces a running one.
func _blink_receiver(schedule: Dictionary) -> void:
	var it: Node = area.interactables.get("receiver")
	if it == null:
		return
	var lamp: ColorRect = it.get_node_or_null("Lamp")
	if lamp == null:
		lamp = ColorRect.new()
		lamp.name = "Lamp"
		lamp.size = Vector2(10, 10)
		lamp.position = Vector2(-5, -80)
		lamp.color = Color(1.0, 0.78, 0.35)
		it.add_child(lamp)
	if lamp.has_meta("tween"):
		var old: Tween = lamp.get_meta("tween")
		if old.is_valid():
			old.kill()
	lamp.modulate.a = 0.12
	var tw := lamp.create_tween()
	lamp.set_meta("tween", tw)
	var now := 0.0
	for cycle in int(schedule["cycles"]):
		for b in schedule["beats"]:
			var at: float = float(cycle) * float(schedule["period"]) + float(b)
			tw.tween_interval(maxf(at - now, 0.0))
			tw.tween_property(lamp, "modulate:a", 1.0, 0.0)
			tw.tween_interval(0.3)
			tw.tween_property(lamp, "modulate:a", 0.12, 0.0)
			now = at + 0.3


func _h_c22_grate(_def: Dictionary) -> void:
	_show(["C22-X-GRATE-OPEN" if GameState.has_flag("C22_STAIR_OPEN") else "C22-X-GRATE-LOCKED"])


func _h_c23_enter(_t: Dictionary) -> void:
	if GameState.has_flag("E_T_VERIFIED") and not GameState.has_flag("C23_STARTED"):
		play_sequence("C23_ENTER")


func _h_c23_breaker(_def: Dictionary) -> void:
	if GameState.commit("C23:AUX_OFF", [{"op": "set_flag", "key": "C23_AUX_OFF"}], "story"):
		_show(["C23-X-BREAKER"])
	else:
		_show(["C23-X-BREAKER-DONE"])


## C23 gates: pulled while the auxiliary load is still on, a gate trips the
## safety reset (both gates back, a warning from behind the door). Nobody is
## hurt and no evidence is lost; retry as often as needed.
func _h_c23_gate(def: Dictionary) -> void:
	if GameState.has_flag("RESCUE_DOOR_OPEN"):
		_show(["C23-X-DOOR-OPENED"])
		return
	var which := String(def["arg"])
	if GameState.has_flag("C23_GATE_" + which):
		_show(["C23-X-GATE-DONE"])
		return
	if not GameState.has_flag("C23_AUX_OFF"):
		GameState.commit("C23:RESET:%d" % GameState.story_revision(), [{"op": "clear_flag", "key": "C23_GATE_LOWER"},
			{"op": "clear_flag", "key": "C23_GATE_UPPER"}, {"op": "set_flag", "key": "C23_RESET_SEEN"}], "story")
		hud.show_toast(tr("TOAST_GATES_RESET"))
		_show(["C23-X-RESET", "C23-X-RESET-VOICE"])
		return
	GameState.commit("C23:GATE_" + which, [{"op": "set_flag", "key": "C23_GATE_" + which}], "story")
	if GameState.has_flag("C23_GATE_LOWER") and GameState.has_flag("C23_GATE_UPPER"):
		if GameState.commit("C23:DOOR_OPEN", [{"op": "set_flag", "key": "RESCUE_DOOR_OPEN"}], "story"):
			area.apply_conditional("RESCUE_DOOR_OPEN")
			hud.show_toast(tr("TOAST_DOOR_OPEN"))
		_show(["C23-X-GATE-" + which, "C23-X-DOOR-OPEN"])
	else:
		_show(["C23-X-GATE-" + which])


func _h_c23_door(_def: Dictionary) -> void:
	if GameState.has_flag("RESCUE_DOOR_OPEN"):
		_show(["C23-X-DOOR-OPENED"])
		return
	if not GameState.has_flag("C23_AUX_OFF"):
		_show(["C23-X-DOOR-PLATE"])
		return
	var left: PackedStringArray = []
	for g in ["LOWER", "UPPER"]:
		if not GameState.has_flag("C23_GATE_" + g):
			left.append(tr("GATE_" + g))
	if not await _begin_scene():
		return
	await dialogue._show_text("", tr("C23-X-DOOR-WAIT") % ", ".join(left), "")
	_end_scene()


## C24 only once the door has actually opened (NAR-04). A-Che's body appears
## at the bay, then walks (visibly, no teleport) up to the watch room.
func _h_c24_rescue(_t: Dictionary) -> void:
	if GameState.has_flag("RESCUE_5") or not GameState.has_flag("RESCUE_DOOR_OPEN"):
		return
	await play_sequence("C24")
	if not GameState.has_flag("RESCUE_5"):
		return
	hud.show_toast(tr("TOAST_CHE_RESCUED"))
	var n := area.spawn_npc("NPC_CHE")
	if n != null:
		n.interactable.handler = _on_npc_interact.bind("NPC_CHE")
		NpcDirector.present_npcs["NPC_CHE"] = true
	GameState.commit("C24:CHE_TO_WATCH_ROOM", [{"op": "npc_location", "npc": "NPC_CHE", "location": "TOWER_WATCH_ROOM"}], "story")


func _h_c24_core_door(_def: Dictionary) -> void:
	if not GameState.has_flag("BOSS_ENCOUNTER_STARTED"):
		await _show(["C24-X-CORE-DOOR"])
	change_area("tower_core", "from_bay")


## Ling, legitimately at the forecourt by her own plan (never moved there for
## the drama), hears the news when Lian comes back out. Replaces no later scene.
func _ling_receives_pending() -> bool:
	return GameState.has_flag("RESCUE_5") and not GameState.has_flag("LING_KNOWS_CHE_ALIVE") \
		and String(GameState.npc("NPC_LING")["location_id"]) == "TOWER_FORECOURT" and area.def["id"] == "tower"


## Back in town after the rescue, Lian can tell Ling herself (Ling really in
## town and in the scene). One telling, whichever place it happens.
func _ling_told_pending() -> bool:
	return GameState.has_flag("RESCUE_5") and not GameState.has_flag("LING_KNOWS_CHE_ALIVE") \
		and _ling_in_town() and npc_here("NPC_LING") and not GameState.has_flag("EV_CHE_REUNION")


## Relationship growth from a kept promise: Lian said she would look for A-Che
## (C02) and came back to tell Ling he is alive. Once per save (proposal: +6
## after the C02 promise, +3 for the news alone; GDD 7.2 values unconfirmed).
func _ling_promise_kept() -> void:
	var kept := GameState.has_flag("PROMISED_LING_HELP")
	GameState.commit("LING:PROMISE_KEPT", [{"op": "trust", "npc": "NPC_LING", "delta": 6 if kept else 3},
		{"op": "set_flag", "key": "LING_PROMISE_KEPT" if kept else "LING_TOLD_CHE_ALIVE"}], "story")


func _h_c24_ling(_t: Dictionary) -> void:
	if _ling_receives_pending() and npc_here("NPC_LING"):
		play_sequence("C24_LING_RECEIVES")


## --- Dream (C00) ---------------------------------------------------------------

func _h_c00_start(_t: Dictionary) -> void:
	if GameState.has_flag("C00_STARTED") or GameState.has_flag("DREAM_0"):
		return
	if not await _begin_scene():
		return
	await dialogue._say("C00-X-PROMPT")
	var pick: int = await dialogue._ask_choice([tr("C00-X-OPT-BEGIN"), tr("C00-X-OPT-SKIP")])
	if pick == 0:
		GameState.commit("C00:STARTED", [{"op": "set_flag", "key": "C00_STARTED"}], "story")
		await dialogue._say("C00-01")
		await dialogue._say("C00-X-LINE")
		_end_scene()
	else:
		_end_scene()
		_c00_finish(false)


func _h_c00_instrument(_def: Dictionary) -> void:
	if GameState.has_flag("DREAM_0"):
		return
	if not GameState.has_flag("C00_FIRST_TOUCH"):
		play_sequence("C00_TOUCH1")
		return
	await play_sequence("C00_TOUCH2")
	_c00_finish(true)


## DREAM_0 is committed exactly once (fixed event id), skipped or played.
func _c00_finish(play_wake: bool) -> void:
	if play_wake:
		await play_sequence("C00_WAKE")
	GameState.commit("C00:DREAM", [{"op": "milestone", "id": "DREAM_0"}, {"op": "set_flag", "key": "PENDANT_SEEN"}], "story")
	change_area("town", "")


func _on_target_changed(target: Node) -> void:
	hud.set_prompt(target.prompt_text() if target is Interactable and not _busy else "")


## --- NPC bodies follow authoritative state --------------------------------

## Walks toward another area end at that area's exit ("EXIT>" target).
const EXIT_PREFIX := "EXIT>"


func _on_npc_move_requested(npc_id: String, location_id: String) -> void:
	if is_companion(npc_id):
		return
	var n: Npc = area.npcs.get(npc_id)
	if n == null:
		return
	if area.has_location(location_id):
		n.walk_to(location_id, area.location_x(npc_id, location_id))
		return
	var l := NpcRoutes.exit_toward(String(area.def["id"]), location_id)
	if not l.is_empty():
		n.walk_to(EXIT_PREFIX + location_id, area.tile_x_pos(float(l["tile_x"])))


## A body walks in through the entry it really uses coming from `from_loc`.
func _on_npc_enter_requested(npc_id: String, location_id: String, from_loc: String) -> void:
	if is_companion(npc_id) or not area.has_location(location_id):
		return
	var n: Npc = area.npcs.get(npc_id)
	if n == null:
		var l := NpcRoutes.entry_from(String(area.def["id"]), from_loc)
		if l.is_empty():
			return
		n = area.spawn_npc_at(npc_id, area.spawn_point(String(l["spawn"])).x)
		n.interactable.handler = _on_npc_interact.bind(npc_id)
		NpcDirector.present_npcs[npc_id] = true
	n.walk_to(location_id, area.location_x(npc_id, location_id))


## A body that walked out through an exit leaves the area (no longer present;
## the rest of its journey is out of view).
func _leave_area(npc_id: String) -> void:
	var n: Npc = area.npcs.get(npc_id)
	if n != null:
		area.npcs.erase(npc_id)
		n.queue_free()
	NpcDirector.present_npcs.erase(npc_id)
	player.refresh_interactions()


func _on_plan_updated(_npc_id: String) -> void:
	if resolution() != "":
		_epilogue_progress()  # an NPC's own move may have ended: see who is where now


func _sync_npcs() -> void:
	for npc_id in area.npcs.keys():
		var n: Npc = area.npcs[npc_id]
		if is_companion(npc_id):
			continue
		var loc := String(GameState.npc(npc_id)["location_id"])
		if n.is_walking():
			# The story took over a body that was walking for a plan: it now
			# follows the authored walk, not the cancelled one.
			if en_route(npc_id) and n._target_location != loc and area.has_location(loc):
				n.walk_to(loc, area.location_x(npc_id, loc))
			continue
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

## "Game saved." only once the save is really kept: on the Web, after the
## browser's stored copy has been checked.
func _save_status_text(written: bool) -> String:
	if not written:
		return tr("SAVE_FAILED")
	match SaveManager.persist_state:
		"checking":
			return tr("SAVE_STORING")
		"failed":
			return tr("SAVE_NOT_STORED")
		"session":
			return tr("SAVE_SESSION_ONLY")
	return tr("SAVE_OK")


func _on_persist_changed(_state: String) -> void:
	if _pause_status != null and _pause_status.text != "":
		_pause_status.text = _save_status_text(true)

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
			["MENU_SAVE", func() -> void: _pause_status.text = _save_status_text(SaveManager.save_game("manual"))],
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
	Audio.play("ui_open" if p else "ui_close")
	get_tree().paused = p
	_pause_layer.visible = p
	_pause_status.text = ""
	_title_without_save = false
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
	_settings.closed.connect(_close_settings)


func _close_settings() -> void:
	if _settings != null:
		_settings.queue_free()
		_settings = null
	_pause_box.visible = true
	(_pause_box.get_child(1) as Button).grab_focus()


func _on_import() -> void:
	SaveIO.import_save(self, func(msg: String, ok: bool) -> void:
		_pause_status.text = msg
		if ok:
			get_tree().paused = false
			get_tree().reload_current_scene())


var _title_without_save := false


## Title Screen from the pause menu: leaves once the save is really kept. If the
## browser did not store it, the player is told and may export first; pressing
## Title Screen again leaves without it (nothing retried later).
func _to_title() -> void:
	if _title_without_save:
		SaveManager.abandon_unsaved()
	else:
		_pause_status.text = tr("SAVE_STORING")
		if not await SaveManager.save_and_confirm("to_title"):
			_pause_status.text = tr("SAVE_TITLE_NOT_STORED")
			_title_without_save = true
			return
	_title_without_save = false
	get_tree().paused = false
	get_tree().change_scene_to_file(TITLE)


## --- Core chamber: C25 entrance, C26 Warden fight, victory ------------------

var boss: WardenBoss = null


func _setup_boss() -> void:
	for en in area.enemies:
		if en is WardenBoss:
			boss = en
	if boss == null:
		return
	var a: Array = area.def.get("arena_px", [64, int(area.size_px.x) - 64])
	boss.arena_left = float(a[0])
	boss.arena_right = float(a[1])
	boss.caption.connect(func(key: String) -> void:
		hud.show_caption(_caption_line(key), 3.2))
	boss.phase_changed.connect(_on_boss_phase)


func _caption_line(key: String) -> String:
	var spk := DialogueBox.speaker_name(Loc.line_speaker(key))
	return ("%s：%s" if Loc.current_locale() == "zh_CN" else "%s: %s") % [spk, tr(key)] if spk != "" else tr(key)


## P2: a verified route can hint how the crystal waves alternate (never required).
func _on_boss_phase(p: int) -> void:
	if p != 1:
		return
	for e in ["E_S", "E_M", "E_F"]:
		if GameState.has_flag(e + "_VERIFIED"):
			get_tree().create_timer(3.6).timeout.connect(func() -> void:
				if is_instance_valid(hud):
					hud.show_caption(_caption_line("C26-X-P2-HINT-" + e.trim_prefix("E_")), 4.0))
			return


func boss_fighting() -> bool:
	return boss != null and is_instance_valid(boss) and boss.fighting()


## C25: the console offers the journal or the fight; dialogue can never
## cancel the Boss. A retry after a defeat skips the long entrance.
func _h_core_console(_def: Dictionary) -> void:
	if GameState.has_flag("BOSS_DEFEATED"):
		_c27_console()
		return
	if boss_fighting():
		hud.show_caption(_caption_line("C25-X-FIGHTING"))
		return
	if boss == null or not await _begin_scene():
		return
	await dialogue._say("C25-X-CONSOLE")
	var pick: int = await dialogue._ask_choice([tr("C25-X-OPT-START"), tr("C25-X-OPT-JOURNAL"), tr("C25-X-OPT-LEAVE")])
	if pick != 0:
		_end_scene()
		if pick == 1:
			hud.toggle_journal()
		return
	if GameState.has_flag("BOSS_ENCOUNTER_STARTED"):
		await dialogue._say("C25-X-RETRY")
	else:
		for k in ["C25-01", "C25-02", "C25-03", "C25-04", "C25-05." + String(GameState.data["player"]["class_id"])]:
			await dialogue._say(k)
		GameState.commit("C25:ENCOUNTER", [{"op": "set_flag", "key": "BOSS_ENCOUNTER_STARTED"}], "story")
	await dialogue._say("C25-06")
	_end_scene()
	hud.show_boss(boss)
	boss.activate()


## Victory: only when the Warden's HP really reached zero in phase 3. One
## commit sets BOSS_DEFEATED and FAST_TRAVEL_UNLOCKED together, then the save.
func _boss_victory(b: WardenBoss) -> void:
	if b.hp != 0 or b.phase != 2:
		return
	var ok := GameState.commit("C26:WARDEN_DEFEATED", [{"op": "boss_victory"}, {"op": "milestone", "id": "WARDEN_6"},
		{"op": "currency", "amount": VICTORY_COINS}, {"op": "material", "id": "MAT_ECHO_SHARD", "amount": VICTORY_SHARDS},
		{"op": "journal_hint", "id": "NOTE_C26"}], "story", false)
	hud.hide_boss()
	if not ok:
		return  # a repeated callback commits nothing
	if not await _persist_or_title():
		return
	for it in area.refresh_interactables():
		_wire(it)
	hud.show_toast(tr("TOAST_BOSS_DEFEATED"))
	hud.show_toast(tr("TOAST_TRAVEL_OPEN"))
	hud.show_toast(tr("TOAST_COINS") % VICTORY_COINS)
	play_sequence("C26_VICTORY")


## Deterministic victory reward (implementation parameter, not a confirmed value).
const VICTORY_COINS := 200
const VICTORY_SHARDS := 3


## A decisive result (victory, resolution) must reach the save slot before the
## game moves on. On a failed write the player retries, or returns to the title
## WITHOUT saving: the slot keeps its last good state, never half a result.
func _persist_or_title() -> bool:
	SaveManager.hold_autosaves()  # R9-03: no queued autosave may write behind the failure prompt
	while not await _decisive_save():
		if SaveManager.persist_state == "session":
			# This browser keeps nothing (the platform says so): retrying cannot
			# help, and the result lives in this session only. Say so and go on.
			hud.show_caption(tr("SAVE_SESSION_ONLY"), 4.0)
			break
		if not await _begin_scene():
			return false
		await dialogue._say("SAVE-X-FAILED")
		var pick: int = await dialogue._ask_choice([tr("SAVE-X-OPT-RETRY"), tr("SAVE-X-OPT-TITLE")])
		_end_scene()
		if pick != 0:
			# Leave WITHOUT saving: the slot keeps its last good state, and no
			# retry may write the abandoned result later.
			SaveManager.abandon_unsaved()
			SaveManager.release_autosaves()  # also drops anything queued meanwhile
			get_tree().paused = false
			if get_tree().current_scene == self:
				get_tree().change_scene_to_file(TITLE)
			else:
				title_requested.emit()  # embedded (test harness) world
			return false
	SaveManager.release_autosaves()
	return true


## The decisive result is kept only once it is really stored (Web: verified in
## the browser's store); the world is paused while that is checked.
func _decisive_save() -> bool:
	var was_paused := get_tree().paused
	get_tree().paused = true
	hud.show_caption(tr("SAVE_STORING"), 2.0)
	var ok: bool = await SaveManager.save_and_confirm("decisive")
	get_tree().paused = was_paused
	return ok


## --- Fixed-node travel (decision 29) -----------------------------------------

## Using a node pillar registers it. After the Boss, it lists the OTHER
## registered fixed nodes; travel starts only here, never from anywhere else.
func _h_node_reach(t: Dictionary) -> void:
	if GameState.commit("FT:" + String(t["arg"]), [{"op": "activate_node", "id": String(t["arg"]), "kind": "travel"}], "story"):
		hud.show_toast(tr("TOAST_NODE_REGISTERED"))


func _h_travel_node(def: Dictionary) -> void:
	_use_travel_node(String(def["arg"]))


func _use_travel_node(node_id: String) -> void:
	GameState.commit("FT:" + node_id, [{"op": "activate_node", "id": node_id, "kind": "travel"}], "story")
	if not bool(GameState.data["world"]["fast_travel_unlocked"]):
		_show(["TRAVEL-X-SEALED"])
		return
	var dest: Array = travel_destinations(node_id)
	if dest.is_empty():
		_show(["TRAVEL-X-NONE"])
		return
	if not await _begin_scene():
		return
	await dialogue._say("TRAVEL-X-ASK")
	var labels: Array = []
	for d in dest:
		labels.append(tr(WorldRegistry.data()["travel_nodes"][d]["name_key"]))
	labels.append(tr("TRAVEL-X-STAY"))
	var pick: int = await dialogue._ask_choice(labels)
	_end_scene()
	if pick < 0 or pick >= dest.size():
		return
	var n: Dictionary = WorldRegistry.data()["travel_nodes"][dest[pick]]
	Audio.play("travel")
	ArtSprites.burst(area, "interaction", "teleport", player.position + Vector2(0, -32))
	change_area(String(n["area"]), "x:%d" % int(area.tile_x_pos(float(n["tile_x"]))))


## An area interactable: its handler, and for a travel pillar a priority that
## follows the game state (usable -> it outranks NPCs standing beside it;
## sealed or with nowhere to go -> ordinary, the nearest target wins).
func _wire(it: Interactable) -> void:
	it.handler = _on_interactable
	var def: Dictionary = it.get_meta("def", {})
	if String(def.get("handler", "")) == "travel_node":
		var node_id := String(def["arg"])
		it.priority_fn = func() -> int:
			return Interactable.PRIORITY_TRAVEL if travel_usable(node_id) else 0
	elif String(def.get("handler", "")) == "supply_crate":
		# Once the class is chosen the crate is empty: Yan standing beside it
		# (the square, 3 tiles away) is the one E should reach (R24 play).
		it.priority_fn = func() -> int:
			return Interactable.PRIORITY_COMPANION if GameState.has_flag("CLASS_2") else 0


## Using this pillar now would offer a destination (travel open, another
## registered node). Using it registers the pillar itself.
static func travel_usable(node_id: String) -> bool:
	if not bool(GameState.data["world"]["fast_travel_unlocked"]):
		return false
	for id in WorldRegistry.data().get("travel_nodes", {}).keys():
		if id != node_id and GameState.data["world"]["activated_fast_travel"].has(id):
			return true
	return false


## Registered fixed nodes other than `from_id` (only whitelisted travel nodes).
static func travel_destinations(from_id: String) -> Array:
	var out: Array = []
	if not bool(GameState.data["world"]["fast_travel_unlocked"]):
		return out
	var nodes: Dictionary = WorldRegistry.data().get("travel_nodes", {})
	if not nodes.has(from_id) or not GameState.data["world"]["activated_fast_travel"].has(from_id):
		return out
	for id in nodes.keys():
		if id != from_id and GameState.data["world"]["activated_fast_travel"].has(id):
			out.append(id)
	return out


## --- C27: post-battle choice; E01-E03 local resolutions ---------------------
## The player picks a plan at the console (cancel any time before the work is
## finished). Each plan has its own physical steps in the chamber; only when
## they are done does ONE fixed event ("E:RESOLUTION") commit the outcome, so
## two resolutions can never exist. Thresholds are implementation proposals:
## ISOLATE always (after the saved victory); STABILIZE two verified route
## classes + the maintenance log; PRESERVE all three + log + A-Che's
## calibration card (asked for in person in the watch room).

const PLANS := ["STABILIZE", "ISOLATE", "PRESERVE"]
const PLAN_PROGRESS := ["LINE_A_SET", "LINE_B_SET", "BRIDGE_REMOVED", "BOLT_LOCKED", "RING_1", "RING_2", "RING_3"]
const LINE_TARGET := {"STABILIZE": {"A": 2, "B": 3}, "PRESERVE": {"A": 1, "B": 3}}
const RING_ORDER := ["OUTER", "MIDDLE", "INNER"]


static func current_plan() -> String:
	for p in PLANS:
		if GameState.has_flag("PLAN_" + p):
			return p
	return ""


static func resolution() -> String:
	for p in PLANS:
		if GameState.has_flag("RESOLUTION_" + p):
			return p
	return ""


## Missing KNOWN conditions for a plan (empty = available). Never names secrets.
static func plan_missing(plan: String) -> PackedStringArray:
	var m: PackedStringArray = []
	var routes: Array = ConvergenceRules.verified_routes(GameState.data)
	match plan:
		"STABILIZE":
			if routes.size() < 2:
				m.append(TranslationServer.translate("MISSING_TWO_ROUTES"))
			if not GameState.has_flag("TOWER_MAINTENANCE_LOG"):
				m.append(TranslationServer.translate("MISSING_LOG"))
		"PRESERVE":
			if routes.size() < 3:
				var names: PackedStringArray = []
				for e in routes:
					names.append(TranslationServer.translate("ROUTE_" + String(e)))
				m.append(TranslationServer.translate("MISSING_THREE_ROUTES") % "、".join(names))
			if not GameState.has_flag("TOWER_MAINTENANCE_LOG"):
				m.append(TranslationServer.translate("MISSING_LOG"))
			if not GameState.has_flag("CALIBRATION_SUPPORT"):
				m.append(TranslationServer.translate("MISSING_CALIBRATION"))
	return m


func _c27_console() -> void:
	if resolution() != "":
		_show(["E-X-AFTER-CORE"])
		return
	if not await _begin_scene():
		return
	if not GameState.has_flag("C27_SEEN"):
		for k in ["C27-X-NOTE-FOUND", "C27-01", "C27-02", "C27-03"]:
			await dialogue._say(k)
		GameState.commit("C27:SEEN", [{"op": "set_flag", "key": "C27_SEEN"}], "story")
	var plan := current_plan()
	if plan != "" and plan_complete(plan):
		_end_scene()
		await _finish_resolution(plan)
		return
	if plan != "":
		await dialogue._show_text("", tr("C27-X-CURRENT") % tr("PLAN_" + plan), "")
		var c: int = await dialogue._ask_choice([tr("C27-X-OPT-CONTINUE"), tr("C27-X-OPT-CHANGE"), tr("C27-X-OPT-LEAVE")])
		if c == 0:
			await dialogue._say("C27-X-PROC-" + plan)
		if c != 1:
			_end_scene()
			return
		_reset_plan()
		await dialogue._say("C27-X-RESET")
	while true:
		await dialogue._say("C27-X-ASK")
		var labels: Array = []
		for p in PLANS:
			labels.append(tr("PLAN_" + p) + ("" if plan_missing(p).is_empty() else " " + tr("PLAN_UNAVAILABLE")))
		labels.append(tr("C27-X-OPT-LEAVE"))
		var pick: int = await dialogue._ask_choice(labels)
		if pick < 0 or pick >= PLANS.size():
			break
		var p: String = PLANS[pick]
		var missing := plan_missing(p)
		if not missing.is_empty():
			await dialogue._show_text("", tr("C27-X-NEED") % "；".join(missing), "")
			continue
		await dialogue._say("C27-X-COST-" + p)
		if await dialogue._ask_choice([tr("C27-X-OPT-START"), tr("C27-X-OPT-BACK")]) != 0:
			continue
		var ops: Array = []
		for q in PLANS:
			ops.append({"op": "set_flag" if q == p else "clear_flag", "key": "PLAN_" + q})
		GameState.commit("C27:PLAN:%d" % GameState.story_revision(), ops, "story")
		await dialogue._say("C27-X-PROC-" + p)
		break
	_end_scene()


func _reset_plan() -> void:
	var ops: Array = []
	for q in PLANS:
		ops.append({"op": "clear_flag", "key": "PLAN_" + q})
	for f in PLAN_PROGRESS:
		ops.append({"op": "clear_flag", "key": f})
	GameState.commit("C27:RESET:%d" % GameState.story_revision(), ops, "story")


## Gate shared by every station: the right plan, and the step not yet done.
func _station_ok(plans: Array, done_flag: String) -> bool:
	var plan := current_plan()
	if plan == "":
		_show(["C27-X-PICK-PLAN-FIRST"])
		return false
	if not plans.has(plan):
		_show(["C27-X-NOT-THIS-PLAN"])
		return false
	if done_flag != "" and GameState.has_flag(done_flag):
		if plan_complete(plan):  # a save from a build that stored the last step separately: finish now
			_finish_resolution(plan)
		else:
			_show(["C27-X-DONE-PART"])
		return false
	return true


## True when every step of the plan is done (`assume` counts as done too).
static func plan_complete(plan: String, assume: String = "") -> bool:
	var has := func(f: String) -> bool: return f == assume or GameState.has_flag(f)
	match plan:
		"STABILIZE":
			return has.call("LINE_A_SET") and has.call("LINE_B_SET")
		"ISOLATE":
			return has.call("BRIDGE_REMOVED") and has.call("BOLT_LOCKED")
		"PRESERVE":
			return has.call("LINE_A_SET") and has.call("LINE_B_SET") and has.call("RING_3")
	return false


func _h_e_line(def: Dictionary) -> void:
	var which := String(def["arg"])
	if not _station_ok(["STABILIZE", "PRESERVE"], "LINE_%s_SET" % which):
		return
	var plan := current_plan()
	if not await _begin_scene():
		return
	await dialogue._show_text("", tr("C27-X-LINE-ASK") % tr("LINE_" + which), "")
	var pick: int = await dialogue._ask_choice([tr("C27-X-NOTCH-1"), tr("C27-X-NOTCH-2"), tr("C27-X-NOTCH-3"), tr("C27-X-OPT-NOT-NOW")])
	var final_step := false
	if pick == int(LINE_TARGET[plan][which]) - 1:
		final_step = plan == "STABILIZE" and plan_complete(plan, "LINE_%s_SET" % which)
		if not final_step:  # the plan's last step is committed WITH the resolution (R9-01)
			GameState.commit("E:%s:LINE_%s:%d" % [plan, which, GameState.story_revision()], [{"op": "set_flag", "key": "LINE_%s_SET" % which}], "story")
		await dialogue._show_text("", tr("C27-X-LINE-OK") % tr("LINE_" + which), "")
	elif pick < 3:
		await dialogue._say("C27-X-LINE-WRONG")
	_end_scene()
	if final_step:
		await _finish_resolution("STABILIZE", "LINE_%s_SET" % which)


func _h_e_bridge(_def: Dictionary) -> void:
	if not _station_ok(["ISOLATE"], "BRIDGE_REMOVED"):
		return
	GameState.commit("E:ISOLATE:BRIDGE:%d" % GameState.story_revision(), [{"op": "set_flag", "key": "BRIDGE_REMOVED"}], "story")
	_show(["C27-X-BRIDGE-OK"])


func _h_e_bolt(_def: Dictionary) -> void:
	if not _station_ok(["ISOLATE"], "BOLT_LOCKED"):
		return
	if not GameState.has_flag("BRIDGE_REMOVED"):
		_show(["C27-X-BOLT-BLOCKED"])
		return
	await _show(["C27-X-BOLT-OK"])
	await _finish_resolution("ISOLATE", "BOLT_LOCKED")  # the last step commits with the resolution


## PRESERVE's high-risk step: lock the rings outer -> middle -> inner. A wrong
## ring resets only the rings (safe reset; the line calibration stays).
func _h_e_ring(_def: Dictionary) -> void:
	if not _station_ok(["PRESERVE"], ""):
		return
	if not (GameState.has_flag("LINE_A_SET") and GameState.has_flag("LINE_B_SET")):
		_show(["C27-X-RING-NEED-LINES"])
		return
	if not await _begin_scene():
		return
	var final_ring := false
	while not GameState.has_flag("RING_3"):
		await dialogue._say("C27-X-RING-ASK")
		var pick: int = await dialogue._ask_choice([tr("C27-X-RING-OUTER"), tr("C27-X-RING-MIDDLE"), tr("C27-X-RING-INNER"), tr("C27-X-OPT-NOT-NOW")])
		if pick == 3 or pick < 0:
			break
		var n := 0
		for i in 3:
			if GameState.has_flag("RING_%d" % (i + 1)):
				n = i + 1
		if pick == n and n == 2:
			await dialogue._say("C27-X-RING-OK")  # the inner ring commits with the resolution
			final_ring = true
			break
		if pick == n:
			GameState.commit("E:PRESERVE:RING_%d:%d" % [n + 1, GameState.story_revision()], [{"op": "set_flag", "key": "RING_%d" % (n + 1)}], "story")
			await dialogue._say("C27-X-RING-OK")
		else:
			GameState.commit("E:PRESERVE:RING_RESET:%d" % GameState.story_revision(), [{"op": "clear_flag", "key": "RING_1"},
				{"op": "clear_flag", "key": "RING_2"}, {"op": "set_flag", "key": "RING_RESET_SEEN"}], "story")
			await dialogue._say("C27-X-RING-RESET")
			break
	_end_scene()
	if final_ring or GameState.has_flag("RING_3"):
		await _finish_resolution("PRESERVE", "RING_3")


const OUTCOME_FLAGS := {"STABILIZE": ["BELL_RHYTHM_RESTORED"], "ISOLATE": ["LOCAL_NODE_ISOLATED"],
	"PRESERVE": ["RECORDS_PRESERVED", "SAFETY_VALVE_MONITORED"]}
const ENDING_SCENE := {"STABILIZE": "E01_CORE", "ISOLATE": "E02_CORE", "PRESERVE": "E03_CORE"}


## One fixed event id for every plan: the first finished plan is the only one.
## Saved before the ending scene; then the chamber reloads to show the outcome.
func _finish_resolution(plan: String, final_step: String = "") -> void:
	if current_plan() != plan or resolution() != "" or not plan_complete(plan, final_step):
		return
	var ops: Array = [{"op": "milestone", "id": "RESOLUTION_7"}, {"op": "set_flag", "key": "RESOLUTION_" + plan},
		{"op": "journal_hint", "id": "NOTE_E_" + plan}]
	for f in OUTCOME_FLAGS[plan]:
		ops.append({"op": "set_flag", "key": f})
	for q in PLANS:
		ops.append({"op": "clear_flag", "key": "PLAN_" + q})
	for f in PLAN_PROGRESS:
		ops.append({"op": "clear_flag", "key": f})
	if not GameState.commit("E:RESOLUTION", ops, "story", false):
		return
	if not await _persist_or_title():
		return
	hud.show_toast(tr("TOAST_RESOLVED"))
	await play_sequence(ENDING_SCENE[plan])
	change_area(area.def["id"], "x:%d" % int(player.position.x))


## In-person ending reactions (deferred): only where the NPC really is, after
## Lian tells them; Gu's line also needs his earlier disclosure.
func _ending_reaction(npc_id: String) -> bool:
	var res := resolution()
	var key := "END_%s_%s" % [npc_id, res]
	if res == "" or not Loc.sequences.has(key) or GameState.has_flag("END_HEARD_" + npc_id):
		return false
	if npc_id == "NPC_GU" and not GameState.has_flag("GU_CONFESSION"):
		return false
	await play_sequence(key)
	return true


## --- Epilogue: C28 return and reunion, C29 pendant, C30 last record, --------
## --- C31 promise (P/R/I/N, companion), C32 free exploration -------------------
## Time passes only when Lian actually changes area or travels (never on loading
## a save), so the journey neither restarts nor advances on a reload. Every step
## is a persisted, uniquely identified event; nobody is teleported.

const CHE_JOURNEY := ["TOWER_FORECOURT", "TOWN_BELL_TOWER_ROAD", "TOWN_SQUARE"]
## Implementation proposals (not user-confirmed): Ling's own willingness.
## Offline, authored sources only: start 40, S04 answer +3, the kept promise +6
## (Lian tells her A-Che is alive), attending the reunion +6 -> 55 at most.
const LING_WILLING_TRUST := 55
const LING_WILLING_TRUST_WITHOUT_NIGHT := 70
const LING_PROPOSES_TRUST := 55
const LING_TENDER_TRUST := 55
const LING_REUNION_ATTENDED_TRUST := 6

var _companion: Npc = null


static func _npc_loc(npc_id: String) -> String:
	return String(GameState.npc(npc_id)["location_id"])


static func _in_town(loc: String) -> bool:
	return String(WorldRegistry.location(loc).get("area", "")) == "town"


## Runs once per area load. `travelled` is true for a real area change.
func _epilogue_on_load(travelled: bool) -> void:
	if resolution() == "":
		# Authored walks are epilogue-only today, but a loaded save with one
		# pending must still resume it (R17), or the walker never arrives.
		if not travelled:
			_resume_walks()
		return
	_companion_place()
	if travelled:
		_clear_en_route([])  # walks begun earlier finished while Lian travelled
		_che_leg()
		_ling_leg()
	else:
		_resume_walks()  # a loaded save: walkers set out again, nothing is skipped
	if _c32_pending():
		_c32_finish()
	await _epilogue_progress(travelled)


## Whatever the story can do now that people are where they really are. Runs
## after an area change, after a loaded save, and whenever a walker arrives.
func _epilogue_progress(travelled: bool = false) -> void:
	_qi_record_duty()
	_ling_hands_records()
	_ling_to_gate()
	if not _reunion_due():
		return
	if area.def["id"] == "town":
		await _reunion_in_town()
	elif not travelled:
		return
	elif not GameState.has_flag("REUNION_WAIT_1"):  # they wait a while for Lian to come back
		GameState.commit("C28:WAIT_1", [{"op": "set_flag", "key": "REUNION_WAIT_1"}], "story")
	elif not GameState.has_flag("REUNION_WAIT_2"):
		GameState.commit("C28:WAIT_2", [{"op": "set_flag", "key": "REUNION_WAIT_2"}], "story")
	else:
		_reunion_commit(false)  # life goes on without her: the reunion happens anyway


## --- Authored walks: the recorded location is where an NPC is going; while
## --- EN_ROUTE:<npc>:<origin> is set the body has not arrived yet -------------
## Nothing that needs people together (reunion, handover, C31) commits while a
## participant is en route. A walk Lian can see ends when the body gets there;
## one she cannot see ends with the area change that carried it.

static func en_route(npc_id: String) -> bool:
	return ProposalValidator.en_route(GameState.data, npc_id)


static func _en_route_keys(npc_ids: Array) -> Array:
	var out: Array = []
	var f: Dictionary = GameState.data["world"]["flags"]
	for k in f.keys():
		var parts := String(k).split(":")
		if parts.size() == 3 and parts[0] == "EN_ROUTE" and f[k] and (npc_ids.is_empty() or npc_ids.has(parts[1])):
			out.append(String(k))
	return out


## Ops for an authored move. Visible from here (the destination is in this area
## and the body is here or walks in) -> en route until the body arrives.
func _move_ops(npc_id: String, to: String) -> Array:
	var ops: Array = [{"op": "npc_location", "npc": npc_id, "location": to}]
	for k in _en_route_keys([npc_id]):
		ops.append({"op": "clear_flag", "key": k})
	var body: Npc = area.npcs.get(npc_id)
	var visible := area.has_location(to) and (body != null or not NpcRoutes.entry_from(String(area.def["id"]), _npc_loc(npc_id)).is_empty())
	if visible and body != null and not body.is_walking() and absf(body.position.x - area.location_x(npc_id, to)) <= 2.0:
		visible = false  # already standing there
	if visible:
		ops.append({"op": "set_flag", "key": "EN_ROUTE:%s:%s" % [npc_id, _npc_loc(npc_id)]})
	return ops


func _clear_en_route(npc_ids: Array) -> bool:
	var ops: Array = []
	for k in _en_route_keys(npc_ids):
		ops.append({"op": "clear_flag", "key": k})
	return not ops.is_empty() and GameState.commit("ARRIVE:%d" % GameState.story_revision(), ops, "story")


## A body reached its anchor: if that ends an authored walk, the story moves on.
## A body that reached an exit walks on out of view.
func _on_npc_arrived(npc_id: String, location_id: String) -> void:
	if location_id.begins_with(EXIT_PREFIX):
		_leave_area(npc_id)
		return
	if location_id != _npc_loc(npc_id) or not _clear_en_route([npc_id]):
		return
	await _epilogue_progress()
	if npc_id == "NPC_LING" and location_id == "TOWN_GATE":
		_retrigger("c31_gate")  # Lian may already be standing on the bridge


## Fires a story trigger again if Lian is standing inside it.
func _retrigger(handler: String) -> void:
	var tx := player.position.x / float(area.tile)
	for t in area.def.get("triggers", []):
		if String(t.get("handler", "")) == handler and tx >= float(t["from_tile"]) and tx <= float(t["to_tile"]) + 1.0:
			_on_trigger(t)


## A loaded save with someone still en route: the body sets out again from where
## it started (or the area entry) instead of standing at the destination.
func _resume_walks() -> void:
	for k in _en_route_keys([]):
		var parts := String(k).split(":")
		var npc_id := String(parts[1])
		var to := _npc_loc(npc_id)
		var body: Npc = area.npcs.get(npc_id)
		if body == null or not area.has_location(to) or is_companion(npc_id):
			continue  # not visible from here: it ends with the next area change
		var from_x: float
		var entry := NpcRoutes.entry_from(String(area.def["id"]), String(parts[2]))
		if area.has_location(String(parts[2])):
			from_x = area.location_x(npc_id, String(parts[2]))
		elif not entry.is_empty():
			from_x = area.spawn_point(String(entry["spawn"])).x
		else:
			_clear_en_route([npc_id])
			continue
		body.position = Vector2(from_x, area.ground_y_at(from_x))
		body.walk_to(to, area.location_x(npc_id, to))


## A-Che rests (two area changes after the resolution), then walks home one leg
## per area change. Ling waiting at the forecourt walks back with him.
func _che_leg() -> void:
	if GameState.has_flag("CHE_ARRIVED_TOWN"):
		return
	for r in ["CHE_RESTED_1", "CHE_RESTED_2"]:
		if not GameState.has_flag(r):
			GameState.commit("C28:" + r, [{"op": "set_flag", "key": r}], "story")
			return
	var loc := _npc_loc("NPC_CHE")
	# R20 (user decision): he may already be back in town on his own, e.g. an
	# accepted AI plan walked him there before the resolution. He counts as
	# arrived (else the reunion, C30 and C31 could never happen) and walks to
	# the square if he is elsewhere in town.
	if _in_town(loc) and not ProposalValidator.moving(GameState.data, "NPC_CHE"):
		var back: Array = [{"op": "set_flag", "key": "CHE_ARRIVED_TOWN"}, {"op": "journal_hint", "id": "NOTE_C28_LEG"}]
		if loc != "TOWN_SQUARE":
			back = _move_ops("NPC_CHE", "TOWN_SQUARE") + back
		if GameState.commit("C28:ALREADY_IN_TOWN", back, "story"):
			_arrive("NPC_CHE")
		return
	var i := CHE_JOURNEY.find(loc)
	if i >= CHE_JOURNEY.size() - 1:
		return
	var nxt: String = CHE_JOURNEY[i + 1]
	var ops: Array = _move_ops("NPC_CHE", nxt) + [{"op": "journal_hint", "id": "NOTE_C28_LEG"}]
	if loc == "TOWER_FORECOURT" and _npc_loc("NPC_LING") == "TOWER_FORECOURT":
		ops.append({"op": "set_flag", "key": "LING_ESCORTS_CHE"})
	if GameState.has_flag("LING_ESCORTS_CHE") or (loc == "TOWER_FORECOURT" and _npc_loc("NPC_LING") == "TOWER_FORECOURT"):
		if _npc_loc("NPC_LING") == loc:
			ops.append_array(_move_ops("NPC_LING", nxt))
	if nxt == "TOWN_SQUARE":
		ops.append({"op": "set_flag", "key": "CHE_ARRIVED_TOWN"})
	if GameState.commit("C28:LEG:" + nxt, ops, "story"):
		_arrive("NPC_CHE")
		_arrive("NPC_LING")


## An NPC on an authored walk whose new location is in this area but who has
## no body here walks in through the entry from where it set out (the same
## door or road Lian would use; no appearing out of nowhere).
func _arrive(npc_id: String) -> void:
	var loc := _npc_loc(npc_id)
	var keys := _en_route_keys([npc_id])
	if keys.is_empty() or not area.has_location(loc) or area.npcs.has(npc_id) or is_companion(npc_id):
		return
	var entry := NpcRoutes.entry_from(String(area.def["id"]), String(keys[0]).split(":")[2])
	if entry.is_empty():
		return
	var n := area.spawn_npc_at(npc_id, area.spawn_point(String(entry["spawn"])).x)
	n.interactable.handler = _on_npc_interact.bind(npc_id)
	NpcDirector.present_npcs[npc_id] = true
	n.walk_to(loc, area.location_x(npc_id, loc))


## Once A-Che is back, Ling (if she is not already with him) hears the news in
## town and goes to the square; from the forecourt she first walks the road.
func _ling_leg() -> void:
	if not GameState.has_flag("CHE_ARRIVED_TOWN") or GameState.has_flag("EV_CHE_REUNION"):
		return
	var loc := _npc_loc("NPC_LING")
	var nxt := ""
	if loc == "TOWER_FORECOURT":
		nxt = "TOWN_BELL_TOWER_ROAD"
	elif _in_town(loc) and loc != "TOWN_SQUARE":
		nxt = "TOWN_SQUARE"
	if nxt != "" and GameState.commit("C28:LING:%s:%d" % [nxt, GameState.story_revision()], _move_ops("NPC_LING", nxt), "story"):
		_arrive("NPC_LING")


## Both have really arrived at the square (not merely set out for it).
func _reunion_due() -> bool:
	return GameState.has_flag("CHE_ARRIVED_TOWN") and not GameState.has_flag("EV_CHE_REUNION") \
		and _npc_loc("NPC_CHE") == "TOWN_SQUARE" and _npc_loc("NPC_LING") == "TOWN_SQUARE" \
		and not ProposalValidator.moving(GameState.data, "NPC_CHE") and not ProposalValidator.moving(GameState.data, "NPC_LING")


var _reunion_running := false


## In town: the player may attend or leave them be; the reunion happens either way.
func _reunion_in_town() -> void:
	if _reunion_running:
		return
	_reunion_running = true
	await _reunion_scene()
	_reunion_running = false


func _reunion_scene() -> void:
	await get_tree().process_frame
	for i in 600:  # another arrival scene may be playing; the reunion waits its turn
		if not _busy:
			break
		await get_tree().process_frame
	if _reunion_due() == false or not await _begin_scene():
		return
	await dialogue._say("C28-X-PROMPT")
	var pick: int = await dialogue._ask_choice([tr("C28-X-OPT-ATTEND"), tr("C28-X-OPT-SKIP")])
	_end_scene()
	if pick != 0:
		_reunion_commit(false)
		return
	if not npc_here("NPC_CHE"):
		await _show(["C28-X-WALK"])  # scene cut: Lian walks to the square
		var sx: float = area.location_x("NPC_CHE", "TOWN_SQUARE") - 80.0
		player.position = Vector2(sx, area.ground_y_at(sx))
	await play_sequence("C28_REUNION")
	_reunion_commit(true)


## The reunion itself: both were really there; others learn from the notice.
func _reunion_commit(attended: bool) -> void:
	var ops: Array = [{"op": "milestone", "id": "EV_CHE_REUNION"}, {"op": "set_flag", "key": "C28_ATTENDED" if attended else "C28_SKIPPED"},
		{"op": "set_flag", "key": "CHE_TAKES_WATCH"}, {"op": "journal_hint", "id": "NOTE_C28"},
		{"op": "learn_claim", "npc": "NPC_LING", "claim": "CLAIM_CHE_ALIVE", "claim_type": "fact"},
		{"op": "remember", "npc": "NPC_LING", "event_id": "C28:REUNION", "summary": "A-Che came home safely; we met in the square. Next time he writes where he goes and with whom.", "kind": "relationship"},
		{"op": "remember", "npc": "NPC_CHE", "event_id": "C28:REUNION", "summary": "Ling met me in the square. I promised to write down where I go, and to do it. I take the tower watch back.", "kind": "relationship"}]
	if attended:  # Lian stood by them; Ling saw it (once, inside the reunion's own event)
		ops.append({"op": "trust", "npc": "NPC_LING", "delta": LING_REUNION_ATTENDED_TRUST})
		ops.append({"op": "remember", "npc": "NPC_LING", "event_id": "C28:LIAN_THERE", "summary": "Lian came to the square and stood with us while A-Che and I talked.", "kind": "relationship"})
	if not GameState.commit("C28:REUNION", ops, "story"):
		return
	if not attended:
		hud.show_caption(tr("C28-X-NOTICE"), 4.0)  # the public notice is the player's source
	_ling_hands_records()  # her next duty: she sets out for Qi straight away


## After the reunion Ling takes A-Che's records to Qi (her own duty; offline).
## One step per call: she sets out for Qi; once she has really arrived and Qi
## is there too, the handover is recorded. If Qi is somewhere Ling cannot go,
## Ling leaves the records on the library desk (no witness memory for Qi).
func _ling_hands_records() -> void:
	if not GameState.has_flag("EV_CHE_REUNION") or GameState.has_flag("LING_RECORDS_HANDED") or GameState.has_flag("COMPANION_JOINED"):
		return
	var qi := _npc_loc("NPC_QI")
	var with_qi: bool = WorldRegistry.npc("NPC_LING")["allowed_locations"].has(qi)
	var to: String = qi if with_qi else "TOWN_LIBRARY"
	if _npc_loc("NPC_LING") != to:
		if GameState.commit("C31:TO_QI:%d" % GameState.story_revision(), _move_ops("NPC_LING", to), "story"):
			_arrive("NPC_LING")
		return
	# Hand to hand needs real contact at the moment of the handover: both there,
	# neither walking (her own plan MOVE included), side by side when in view.
	if ProposalValidator.moving(GameState.data, "NPC_LING") or (with_qi and not NpcDirector.in_contact("NPC_LING", "NPC_QI")):
		return
	var ops: Array = [{"op": "set_flag", "key": "LING_RECORDS_HANDED"},
		{"op": "remember", "npc": "NPC_LING", "event_id": "C31:HANDOVER",
			"summary": "Handed A-Che's records and the watch log to Qi for the public file." if with_qi else "Left A-Che's records and the watch log on Qi's desk in the library.", "kind": "event"}]
	if with_qi:
		ops.append({"op": "remember", "npc": "NPC_QI", "event_id": "C31:HANDOVER", "summary": "Ling handed me A-Che's records and the watch log for the public file.", "kind": "event"})
	else:
		ops.append({"op": "set_flag", "key": "LING_RECORDS_ON_DESK"})
	GameState.commit("C31:HANDOVER", ops, "story")


## After the last record (C30) and her handover, Ling goes to the town gate.
func _ling_to_gate() -> void:
	if not GameState.has_flag("C30_DONE") or not GameState.has_flag("LING_RECORDS_HANDED") or GameState.has_flag("PROMISE_9"):
		return
	if _npc_loc("NPC_LING") == "TOWN_GATE" or not _in_town(_npc_loc("NPC_LING")):
		return
	GameState.commit("C31:LING_TO_GATE", _move_ops("NPC_LING", "TOWN_GATE"), "story")


## C29: the record crystal in the core (touch or not), once.
func _h_c29_crystal(_t: Dictionary) -> void:
	if GameState.has_flag("PENDANT_8") or _busy or resolution() == "":
		return
	if not await _begin_scene():
		return
	await dialogue._say("C29-X-ASK")
	var pick: int = await dialogue._ask_choice([tr("C29-X-OPT-TOUCH"), tr("C29-X-OPT-LEAVE")])
	_end_scene()
	await _pendant(pick == 0)


## Fallback on the way out (forecourt): the short near-field echo, once.
func _h_c29_near(_t: Dictionary) -> void:
	if GameState.has_flag("PENDANT_8") or _busy or resolution() == "":
		return
	await _pendant(false)


## Committed after the scene: an interrupted scene simply plays again later.
func _pendant(touched: bool) -> void:
	await play_sequence("C29_TOUCH" if touched else "C29_NEAR")
	GameState.commit("C29:PENDANT", [{"op": "milestone", "id": "PENDANT_8"}, {"op": "set_flag", "key": "PENDANT_TOUCHED" if touched else "PENDANT_NOT_TOUCHED"},
		{"op": "journal_hint", "id": "NOTE_C29"}], "story")


## C30: Qi's last public record, after the reunion and pendant, with Qi there
## in person at one of her record desks (library or archive reading room).
const C30_PLACES := ["TOWN_LIBRARY", "ARCHIVE_READING_ROOM"]


func _c30_ready() -> bool:
	var qi: Npc = area.npcs.get("NPC_QI")
	return ProposalValidator.c30_due(GameState.data) and C30_PLACES.has(_npc_loc("NPC_QI")) \
		and not ProposalValidator.moving(GameState.data, "NPC_QI") and npc_here("NPC_QI") and not qi.is_walking()


## While C30 is due the story owns Qi (her AI plans are held and cancelled):
## from anywhere but her library desk she walks back to it - seen from here she
## really walks (in through the door she would use), out of view it ends with
## the area change that carried Lian, like every authored walk. If Lian has
## found her in the archive reading room she stays and C30 happens there.
func _qi_record_duty() -> void:
	if not ProposalValidator.c30_due(GameState.data) or ProposalValidator.moving(GameState.data, "NPC_QI"):
		return
	var loc := _npc_loc("NPC_QI")
	if loc == "TOWN_LIBRARY" or (loc == "ARCHIVE_READING_ROOM" and area.def["id"] == "archive"):
		return
	if GameState.commit("C30:QI_TO_DESK:%d" % GameState.story_revision(), _move_ops("NPC_QI", "TOWN_LIBRARY"), "story"):
		_arrive("NPC_QI")


func _c30() -> void:
	await play_sequence("C30_RECORD")
	await _show(["C30-X-RECORD-" + resolution()])
	GameState.commit("C30:RECORD", [{"op": "set_flag", "key": "C30_DONE"}, {"op": "journal_hint", "id": "NOTE_C30"},
		{"op": "remember", "npc": "NPC_QI", "event_id": "C30:RECORD", "summary": "Filed the last public record of the bell tower fault with Lian; her name may stay blank.", "kind": "event"}], "story")
	_ling_to_gate()


## C30's other voices, in person and route-aware; after any pending E0x reaction.
func _c30_line(npc_id: String) -> bool:
	if not GameState.has_flag("C30_DONE") or GameState.has_flag("C30_HEARD_" + npc_id):
		return false
	var key := ""
	match npc_id:
		"NPC_YAN":
			key = "C30-04" if GameState.has_flag("E_M_VERIFIED") else "C30-X-YAN-NOMINE"
		"NPC_LI":
			key = "C30-05" if GameState.has_flag("E_F_VERIFIED") else "C30-X-LI-NOFOREST"
		"NPC_GU":
			key = "C30-06" if GameState.has_flag("GU_CONFESSION") else "C30-X-GU-DRAFTS"
		_:
			return false
	await _show([key])
	GameState.commit("C30:" + npc_id, [{"op": "set_flag", "key": "C30_HEARD_" + npc_id}], "story")
	return true


## C31 at the town gate bridge: Ling must really be there (arrived, not on her way).
func _h_c31_gate(_t: Dictionary) -> void:
	if GameState.has_flag("PROMISE_9") or _busy:
		return
	if _npc_loc("NPC_LING") != "TOWN_GATE" or en_route("NPC_LING") or not npc_here("NPC_LING"):
		hud.show_caption(tr("C31-X-NOT-YET"))
		return
	await _c31()


static func ling_willing() -> bool:
	var t := int(GameState.npc("NPC_LING")["trust_hidden"])
	return t >= LING_WILLING_TRUST_WITHOUT_NIGHT or (t >= LING_WILLING_TRUST and GameState.has_flag("LING_LIBRARY_NIGHT"))


static func ling_duties_done() -> bool:
	return GameState.has_flag("LING_RECORDS_HANDED") and GameState.has_flag("CHE_TAKES_WATCH")


## She offers herself only when she saw Lian stand by her and A-Che (the
## reunion attended) on top of being willing with her duties done.
static func ling_proposes() -> bool:
	return int(GameState.npc("NPC_LING")["trust_hidden"]) >= LING_PROPOSES_TRUST and ling_duties_done() and ling_willing() \
		and GameState.has_flag("C28_ATTENDED")


## Optional tenderness needs shared feeling: the rainy night answered honestly
## or by staying with her (S04 A/B), not just a number.
static func tender_context() -> bool:
	return int(GameState.npc("NPC_LING")["trust_hidden"]) >= LING_TENDER_TRUST and GameState.has_flag("LING_LIBRARY_NIGHT") \
		and (GameState.has_flag("S04_RESPONSE_A") or GameState.has_flag("S04_RESPONSE_B"))


func _c31() -> void:
	if not await _begin_scene():
		return
	for k in ["C31-01", "C31-02", "C31-03", "C31-04", "C31-05", "C31-06", "C31-07"]:
		await dialogue._say(k)
	await dialogue._say("C31-X-ASK")
	var path := ""
	if await dialogue._ask_choice([tr("C31-X-OPT-INVITE"), tr("C31-X-OPT-GOODBYE")]) == 0:
		if ling_willing() and ling_duties_done():
			path = "P"
			for k in ["C31-P1", "C31-P2", "C31-P3", "C31-P4"]:
				await dialogue._say(k)
		else:
			path = "R"
			for k in ["C31-R1", "C31-R2", "C31-R3", "C31-R4"]:
				await dialogue._say(k)
	elif ling_proposes():
		await dialogue._say("C31-I1")
		if await dialogue._ask_choice([tr("C31-X-OPT-ACCEPT"), tr("C31-X-OPT-DECLINE")]) == 0:
			path = "I_ACCEPT"
			await dialogue._say("C31-I2")
			await dialogue._say("C31-I3")
		else:
			path = "I_DECLINE"
			await dialogue._say("C31-I4")
			await dialogue._say("C31-I5")
	else:
		path = "N"
		for k in ["C31-N1", "C31-N2", "C31-N3"]:
			await dialogue._say(k)
	var joined := path == "P" or path == "I_ACCEPT"
	if joined and tender_context():
		if await dialogue._ask_choice([tr("C31-X-OPT-TENDER"), tr("C31-X-OPT-QUIET")]) == 0:
			await dialogue._say("C31-H1")
			await dialogue._say("C31-H2")
	_end_scene()
	var ops: Array = [{"op": "milestone", "id": "PROMISE_9"}, {"op": "set_flag", "key": "PROMISE_PATH_" + path},
		{"op": "journal_hint", "id": "NOTE_C31_COMPANION" if joined else "NOTE_C31_SOLO"},
		{"op": "remember", "npc": "NPC_LING", "event_id": "C31:PROMISE",
			"summary": ("Lian and I left the town together." if joined else "Lian left; we made a promise at the town gate.") + " (path " + path + ")", "kind": "relationship"}]
	if joined:
		ops.append({"op": "set_flag", "key": "COMPANION_JOINED"})
	if not GameState.commit("C31:PROMISE", ops, "story"):
		return
	if joined:
		hud.show_toast(tr("TOAST_COMPANION"))
		_companion_place()
	await _c32_finish()


## The promise is saved but the chapter's last page has not been closed: a save
## made during the companion note or C32 holds exactly this.
static func _c32_pending() -> bool:
	return GameState.has_flag("PROMISE_9") and not GameState.has_flag("FREE_EXPLORE_10")


var _c32_running := false


## The companion note (if she joined) and C32, then FREE_EXPLORE_10. Also the
## resume path after a reload: it asks nothing again and changes no relationship
## state; an interrupted run simply plays these lines again.
func _c32_finish() -> void:
	if _c32_running or not _c32_pending():
		return
	_c32_running = true
	await get_tree().physics_frame
	await get_tree().physics_frame
	while _busy or dialogue.active:  # an arrival scene may be playing after a load
		await get_tree().process_frame
	if GameState.has_flag("COMPANION_JOINED"):
		await _show(["C31-X-COMPANION"])
	await play_sequence("C32")
	if GameState.commit("C32:FREE", [{"op": "milestone", "id": "FREE_EXPLORE_10"}], "story"):
		hud.show_toast(tr("TOAST_CHAPTER_DONE"))
	_c32_running = false


## Accepted companionship: Ling stands beside Lian in every area and follows.
func _companion_place() -> void:
	if not GameState.has_flag("COMPANION_JOINED"):
		return
	var here := _nearest_location(player.position.x)
	if here != "" and _npc_loc("NPC_LING") != here:
		GameState.commit("COMP:%s:%d" % [here, GameState.story_revision()], [{"op": "npc_location", "npc": "NPC_LING", "location": here}], "system", false)
	_companion = area.npcs.get("NPC_LING")
	if _companion != null:
		_companion.speed_mult = 3.5
		_companion.follows_player = true
	if _companion == null:
		_companion = area.spawn_npc_at("NPC_LING", player.position.x - 48.0)
		_companion.speed_mult = 3.5
		_companion.interactable.handler = _on_npc_interact.bind("NPC_LING")
		NpcDirector.present_npcs["NPC_LING"] = true
	else:
		_companion.position = Vector2(player.position.x - 48.0, area.ground_y_at(player.position.x - 48.0))
	# She walks at Lian's side, so doors, pillars and devices in reach come
	# first; she is the target whenever nothing else is in reach. Her talk area
	# covers her whole follow band (she lets Lian get up to 90 px past where she
	# would stand, 48 px behind), so she can always be talked to.
	_companion.interactable.target_priority = Interactable.PRIORITY_COMPANION
	_companion.interactable.set_width(COMPANION_TALK_WIDTH)


const COMPANION_TALK_WIDTH := 220.0


func _companion_follow() -> void:
	if _companion == null or not is_instance_valid(_companion):
		return
	var want := player.position.x - 48.0 * float(player.facing)
	if absf(_companion.position.x - want) > 90.0:
		_companion.walk_to(_npc_loc("NPC_LING"), want)


static func is_companion(npc_id: String) -> bool:
	return npc_id == "NPC_LING" and GameState.has_flag("COMPANION_JOINED")
