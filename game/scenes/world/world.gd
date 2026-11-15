extends Node2D
## Runtime world: loads the current area, player, camera, HUD, dialogue and
## pause menu; routes interactions/triggers to story sequences; keeps NPC
## bodies in sync with GameState NPC locations.

signal area_change_requested(area_id: String)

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
var _menu: GameMenus
var _coins_marker: Area2D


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
	_attach_lift_ride()

	player = Player.new()
	player.name = "Player"
	area.add_child(player)
	var saved: Array = GameState.data["player"].get("position", [])
	var spawn_tag := String(GameState.data["player"].get("spawn_tag", ""))
	GameState.data["player"].erase("spawn_tag")
	if spawn_tag.begins_with("x:"):
		var sx := float(spawn_tag.trim_prefix("x:"))
		player.position = Vector2(sx, area.ground_y_at(sx))
	elif spawn_tag != "":
		player.position = area.spawn_point(spawn_tag)
	else:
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
	dialogue.host = self
	add_child(dialogue)
	dialogue.finished.connect(func() -> void: player.control_enabled = true)
	_build_pause_menu()
	var pause_input := preload("res://scenes/world/pause_input.gd").new()
	pause_input.name = "PauseInput"
	pause_input.world = self
	add_child(pause_input)

	NpcDirector.reset()
	NpcDirector.present_npcs = {}
	for npc_id in area.npcs.keys():
		NpcDirector.present_npcs[npc_id] = true
	NpcDirector.npc_move_requested.connect(_on_npc_move_requested)
	NpcDirector.active = true
	GameState.state_changed.connect(_on_state_changed)
	_refresh_coins_marker()
	if area.def["id"] == "forest":
		GameState.commit("F:ENTERED", [{"op": "set_flag", "key": "F_ENTERED"}], "story")
	AiClient.check_status()
	SaveManager.request_autosave("enter_area")


func _exit_tree() -> void:
	NpcDirector.active = false
	if NpcDirector.npc_move_requested.is_connected(_on_npc_move_requested):
		NpcDirector.npc_move_requested.disconnect(_on_npc_move_requested)
	if GameState.state_changed.is_connected(_on_state_changed):
		GameState.state_changed.disconnect(_on_state_changed)


func _physics_process(_delta: float) -> void:
	GameState.data["player"]["position"] = [roundi(player.position.x), roundi(player.position.y)]
	GameState.data["player"]["location_id"] = _nearest_location(player.position.x)
	camera.offset.x = move_toward(camera.offset.x, LOOK_AHEAD * player.facing, 4.0)
	area.follow_camera(camera.get_screen_center_position())


## Called by PauseInput (runs even while paused). Precedence for Esc:
## open modal menu (handles itself) > journal > settings > pause toggle.
## Each press does exactly one thing; key repeat is ignored.
func handle_global_input(event: InputEvent) -> void:
	if event is InputEventKey and event.is_echo():
		return
	if dialogue.active or is_instance_valid(_menu):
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
		_:
			call("_h_" + String(def["handler"]), def)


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
			yan_talk()
		"NPC_LI":
			if GameState.has_flag("MEET_LI"):
				_show(["F00-05"])
			else:
				_h_f00({})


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
	en.defeated.connect(_on_enemy_defeated)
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
	for req in def.get("requires", []):
		if not GameState.has_flag(req[0]):
			_show([req[1]])
			return
	if def.has("before_sequence") and not GameState.has_flag(def.get("before_unless", "")):
		await play_sequence(def["before_sequence"])
	change_area(def["target_area"], def["target_spawn"])


func _h_checkpoint(t: Dictionary) -> void:
	var id := String(t["arg"])
	if GameState.data["world"].get("last_respawn", "") == id:
		return
	# Respawn checkpoint and fixed travel node are separate records; travel
	# stays locked until the Boss is defeated (decision 29).
	if GameState.commit("CP:%s:%d" % [id, GameState.story_revision()], [
			{"op": "activate_node", "id": id, "kind": "respawn"},
			{"op": "activate_node", "id": id.replace("CP_", "FT_"), "kind": "travel"}], "system"):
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
		hud.show_toast(tr("TOAST_COINS") % int(c.get("coins", 0)))
		if by.has("record"):
			hud.show_toast(tr("TOAST_PICKUP") % [tr(by["record"]), 1])
		if by.has("equipment"):
			hud.show_toast(tr("TOAST_ITEM") % [tr(by["equipment"][0]), tr("Q_" + by["equipment"][1])])


func _on_enemy_defeated(en: Enemy) -> void:
	if en.enemy_id == "BREAKABLE_ROCK":
		if GameState.commit("BREAK:%s:%s" % [area.def["id"], en.spawn_id], [{"op": "set_flag", "key": "BROKEN_" + en.spawn_id.to_upper()}], "story"):
			hud.show_toast(tr("TOAST_ROCK_BROKEN"))
		return
	if en.enemy_id == "MINE_HEAVY_GUARD":
		GameState.commit("M03:GUARD_DEFEATED", [{"op": "set_flag", "key": "M03_GUARD_CLEARED"}], "story")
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
	else:
		yan_talk()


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
	_sync_npcs()
	if is_instance_valid(_lift_ride):
		_lift_ride.enabled = GameState.has_flag("M_LIFT_FIXED")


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


func _to_title() -> void:
	SaveManager.save_game("to_title")
	get_tree().paused = false
	get_tree().change_scene_to_file(TITLE)
