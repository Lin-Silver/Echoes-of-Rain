extends TestCase
## Round 24 (review 2026-11-21, framing and hit feel): the walking line sits
## about two thirds down the screen, above the action bar and the dialogue box;
## the bottom HUD and system notices step aside during a scene; landed blows
## and hurts freeze the action briefly and heavy ones shake the view; light
## enemies flinch, armoured ones do not.


func _world(area_id: String = "town", x: int = 300, cls: String = "WARRIOR") -> Node:
	SaveManager.delete_all()
	GameState.new_game()
	Settings.values["gateway_url"] = "http://127.0.0.1:9"
	Settings.values["ai_enabled"] = false
	var ops: Array = [{"op": "set_flag", "key": "ARRIVAL_NOTICE_SEEN"}, {"op": "set_flag", "key": "C01_STALL_SEEN"},
		{"op": "set_flag", "key": "MEET_LING"}, {"op": "meet_npc", "npc": "NPC_LING"}, {"op": "set_flag", "key": "QUEST_INVESTIGATIONS_OPEN"},
		{"op": "set_flag", "key": "FIRST_BELL_ANOMALY"}]
	if cls != "UNCHOSEN":
		ops.append_array([{"op": "set_flag", "key": "CLASS_2"}, {"op": "set_player", "key": "class_id", "value": cls}])
	GameState.commit("SETUP", ops, "story", false)
	GameState.data["player"]["area"] = area_id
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
	Engine.time_scale = 1.0
	SaveManager.delete_all()
	Settings.values["ai_enabled"] = true
	Settings.values["screen_shake"] = true


## Lian's feet in screen pixels (0 = top of the 540 px view).
func _feet_on_screen(w: Node) -> float:
	var cam: Camera2D = w.camera
	cam.reset_smoothing()
	return w.player.global_position.y - (cam.get_screen_center_position().y - 270.0)


## --- Framing -------------------------------------------------------------------

func test_walking_line_two_thirds_down_in_every_area() -> void:
	for id in ["town", "archive", "forest", "tower", "tower_inner", "tower_core"]:
		var w := await _world(id, 6 * 32)
		for i in 4:
			await get_tree().physics_frame
		var y := _feet_on_screen(w)
		check(y >= 0.6 * 540.0 and y <= 0.7 * 540.0, "%s: feet at %d px (%.0f%% down)" % [id, y, y / 5.4])
		check(y < Hud.BAR_Y, "%s: feet above the action bar (top %d)" % [id, Hud.BAR_Y])
		check(y < 540.0 - 170.0, "%s: feet above the dialogue box (top 370)" % id)
		await _stop(w)


func test_look_ahead_never_carries_the_view_past_the_map() -> void:
	for c in [["tower_core", 26 * 32, 1], ["tower_core", 3 * 32, -1], ["town", 119 * 32, 1], ["town", 2 * 32, -1]]:
		var w := await _world(c[0], c[1])
		w.player.facing = c[2]
		# The camera eases into its limits (limit_smoothed); let it settle.
		for i in 150:
			await get_tree().physics_frame
		var x: float = w.camera.get_screen_center_position().x
		var size_x: float = w.area.size_px.x
		check(x - 480.0 >= -0.5 and x + 480.0 <= size_x + 0.5, "%s facing %d: view %d..%d inside 0..%d" % [c[0], c[2], x - 480.0, x + 480.0, size_x])
		await _stop(w)


func test_view_margin_below_the_map_is_painted_ground() -> void:
	GameState.new_game()
	var a := GameArea.new()
	add_child(a)
	a.load_area("archive")
	eq(a.view_bottom(), a.size_px.y + GameArea.VIEW_PAD_ROWS * a.tile, "the view may run below the map")
	var last := a.rows.size() + GameArea.VIEW_PAD_ROWS - 1
	check(a._tile_fill.get_cell_source_id(Vector2i(0, last)) != -1, "the lowest margin row is ground fill (left)")
	check(a._tile_fill.get_cell_source_id(Vector2i(String(a.rows[0]).length() - 1, last)) != -1, "and at the right end")
	check(a._tile_fill.get_cell_source_id(Vector2i(0, last + 1)) == -1, "nothing past the margin")
	a.queue_free()
	await get_tree().process_frame


func test_open_cells_below_the_walking_line_have_a_back_wall() -> void:
	GameState.new_game()
	var a := GameArea.new()
	add_child(a)
	a.load_area("forest")  # the dip at columns 34-41, rows 14-17; the gap under the bridge, row 15
	check(a._tile_back.get_cell_source_id(Vector2i(37, 15)) != -1, "the dip has a back wall")
	check(a._tile_back.get_cell_source_id(Vector2i(17, 15)) != -1, "so does the gap under the bridge")
	check(a._tile_back.get_cell_source_id(Vector2i(37, 10)) == -1, "none above the walking line (the background art is there)")
	check(a._tile_back.get_cell_source_id(Vector2i(37, 18)) == -1, "none behind solid ground")
	check(a._tile_back.z_index < a._tile_fill.z_index, "behind the ground")
	a.queue_free()
	await get_tree().process_frame


func test_near_strip_is_solid_and_stands_below_the_walking_line() -> void:
	GameState.new_game()
	for id in ["town", "forest"]:
		var a := GameArea.new()
		add_child(a)
		a.load_area(id)
		var near := a.find_child("Near", false, false) as Parallax2D
		var s := near.get_child(0) as Sprite2D
		var ground: float = a.background_grounds().max()
		eq(s.modulate.a, 1.0, id + ": not see-through over the action")
		check(s.position.y >= ground - 12.0, "%s: top %d reaches the walking line %d at most" % [id, s.position.y, ground])
		a.queue_free()
		await get_tree().process_frame


## --- HUD during a scene ------------------------------------------------------------

func test_bottom_hud_steps_aside_and_notices_wait_for_the_scene() -> void:
	var w := await _world()
	var hud: Hud = w.hud
	await get_tree().process_frame
	check(hud._controls.visible and hud._menu_bar.visible and hud._skill_bar.visible, "in play: controls line and both bars")
	w.dialogue.show_lines(["C02-06"], "NPC_LING")
	await get_tree().process_frame
	await get_tree().process_frame
	check(not hud._controls.visible and not hud._menu_bar.visible and not hud._skill_bar.visible, "in a scene: all three hidden")
	var before := hud._toasts.get_child_count()
	hud.show_toast("checkpoint")
	eq(hud._toasts.get_child_count(), before, "a notice during the scene waits")
	w.dialogue._advance.emit()
	for i in 3:
		await get_tree().process_frame
	check(not w.dialogue.active, "the line closed")
	eq(hud._toasts.get_child_count(), before + 1, "the held notice shows once the scene ends")
	eq((hud._toasts.get_child(-1) as Label).text, "checkpoint", "the same notice")
	check(hud._controls.visible and hud._menu_bar.visible, "the bars return")
	# A notice already up when a scene starts steps aside and comes back after.
	for l in hud._toasts.get_children():
		l.free()
	hud.show_toast("lamp lit")
	w.dialogue.show_lines(["C02-06"], "NPC_LING")
	await get_tree().process_frame
	await get_tree().process_frame
	eq(hud._toasts.get_child_count(), 0, "the notice clears for the scene")
	w.dialogue._advance.emit()
	for i in 3:
		await get_tree().process_frame
	eq(hud._toasts.get_child_count(), 1, "and returns once it ends")
	eq((hud._toasts.get_child(0) as Label).text, "lamp lit", "the same notice")
	await _stop(w)


func test_area_line_omits_the_class_until_one_is_chosen() -> void:
	var w := await _world("town", 300, "UNCHOSEN")
	eq(w.hud._area.text, tr(w.hud.area_name_key), "only the place")
	await _stop(w)
	w = await _world()
	check(w.hud._area.text.contains("·"), "with a class: place · class (%s)" % w.hud._area.text)
	await _stop(w)


## --- Hitstop and shake ---------------------------------------------------------------

func test_hitstop_freezes_for_a_fixed_number_of_frames() -> void:
	var f := CombatFeel.new()
	add_child(f)
	f.hitstop(CombatFeel.STOP_HIT)
	eq(Engine.time_scale, CombatFeel.STOP_SCALE, "the action slows to a near stop")
	# physics_frame is emitted before the nodes' physics step of that frame,
	# so N waits see N - 1 steps; one more wait lets the N-th step run.
	for i in CombatFeel.STOP_HIT:
		await get_tree().physics_frame
	check(f.stopping(), "still stopped before its last frame has run")
	await get_tree().physics_frame
	eq(Engine.time_scale, 1.0, "full speed again after %d frames" % CombatFeel.STOP_HIT)
	f.hitstop(CombatFeel.STOP_HEAVY)
	f.hitstop(CombatFeel.STOP_LIGHT)
	eq(f._stop_left, CombatFeel.STOP_HEAVY, "a shorter stop never cuts a longer one")
	f.queue_free()
	await get_tree().process_frame
	eq(Engine.time_scale, 1.0, "leaving mid-stop restores full speed")


func test_blows_and_hurts_reach_the_feel_and_shake_follows_the_setting() -> void:
	var w := await _world()
	var feel: CombatFeel = w.feel
	var e := EnemyTypes.create("RAIN_WOLF")
	e.position = w.player.position + Vector2(400, 0)
	w.area.add_child(e)
	w._hook_enemy(e)
	await get_tree().physics_frame
	e.receive_hit(Hit.make(10.0, w.player, Vector2.ZERO))
	check(feel.stopping(), "a landed blow freezes the action")
	eq(feel._shake_amp, 0.0, "a light blow does not shake the view")
	for i in 8:
		await get_tree().physics_frame
	e.receive_hit(Hit.make(999.0, w.player, Vector2.ZERO))
	check(feel.stopping() and feel._shake_amp > 0.0, "a killing blow freezes and shakes")
	for i in 30:
		await get_tree().physics_frame
	eq(feel.shake_offset, Vector2.ZERO, "the shake settles")
	w.player.combat.receive_hit(Hit.make(12.0, null, Vector2.ZERO))  # the wolf is gone
	check(feel.stopping() and feel._shake_amp > 0.0, "a hurt freezes and shakes")
	for i in 30:
		await get_tree().physics_frame
	Settings.values["screen_shake"] = false
	feel.player_hurt(30, false)
	eq(feel._shake_amp, 0.0, "shake off in Settings: no shake")
	check(feel.stopping(), "the freeze still plays")
	await _stop(w)


## --- Hit reaction ------------------------------------------------------------------

func _enemy(kind: String) -> Enemy:
	var e := EnemyTypes.create(kind)
	add_child(e)
	return e


func test_light_enemy_flinches_while_closing_in() -> void:
	var e := _enemy("RAIN_WOLF")
	await get_tree().physics_frame
	e._set_state("chase")
	e.receive_hit(Hit.make(10.0, null, Vector2.ZERO))
	eq(e.state, "hurt", "a blow while it closes in stops it")
	for i in int(e.flinch_time * 60.0) + 2:
		await get_tree().physics_frame
	check(e.state != "hurt", "it recovers after %.2f s (now %s)" % [e.flinch_time, e.state])
	e._set_state("recover")
	e.receive_hit(Hit.make(10.0, null, Vector2.ZERO))
	eq(e.state, "recover", "the punish window is not shortened by a flinch")
	e.queue_free()


func test_wind_up_breaks_only_once_its_poise_is_spent() -> void:
	var e := _enemy("RAIN_WOLF")
	await get_tree().physics_frame
	e._set_state("telegraph")
	e.receive_hit(Hit.make(12.0, null, Vector2.ZERO))
	eq(e.state, "telegraph", "one blow does not call off the pounce")
	e.receive_hit(Hit.make(12.0, null, Vector2.ZERO))
	eq(e.state, "hurt", "the second blow in the same crouch does")
	e._set_state("telegraph")
	e.receive_hit(Hit.make(12.0, null, Vector2.ZERO))
	eq(e.state, "telegraph", "a new crouch starts from zero")
	e.queue_free()


func test_armoured_enemies_keep_going() -> void:
	for kind in ["MINING_CONSTRUCT", "MINE_HEAVY_GUARD", "FOREST_ROOTBINDER"]:
		var e := _enemy(kind)
		await get_tree().physics_frame
		e._set_state("chase")
		e.receive_hit(Hit.make(20.0, null, Vector2.ZERO))
		eq(e.state, "chase", kind + ": super armour")
		e._set_state("telegraph")
		e.receive_hit(Hit.make(200.0, null, Vector2.ZERO))
		check(e.state == "telegraph" or e.state == "dead", kind + ": its wind-up is never broken")
		e.queue_free()
	# The moss shell takes blows on its shell, not on its back.
	var m := _enemy("MOSS_SHELL")
	var src := Node2D.new()
	add_child(src)
	await get_tree().physics_frame
	m.shell_dir = 1
	src.global_position = m.global_position + Vector2(50, 0)
	m._set_state("chase")
	m.receive_hit(Hit.make(20.0, src, Vector2.ZERO))
	eq(m.state, "chase", "a blow on the shell: no flinch")
	src.global_position = m.global_position + Vector2(-50, 0)
	m.receive_hit(Hit.make(20.0, src, Vector2.ZERO))
	eq(m.state, "hurt", "a blow on the soft back: it flinches")
	m.queue_free()
	src.queue_free()


## --- Found in the R24 browser playthrough ---------------------------------------

func test_near_strip_fades_while_lian_walks_behind_it() -> void:
	GameState.new_game()
	var a := GameArea.new()
	add_child(a)
	a.load_area("town")
	var s: Sprite2D = a._near
	var street: float = a.background_grounds().max()
	for i in 60:
		a.update_near_fade(street, 1.0 / 60.0)
	eq(s.modulate.a, GameArea.NEAR_ALPHA, "on the street: solid")
	# The mine head steps go well below the strip's top (feet about y 545).
	for i in 60:
		a.update_near_fade(s.position.y + GameArea.NEAR_COVER + 60.0, 1.0 / 60.0)
	check(s.modulate.a <= GameArea.NEAR_FADED + 0.01, "below the strip's top: faded to %.2f" % s.modulate.a)
	for i in 60:
		a.update_near_fade(street, 1.0 / 60.0)
	eq(s.modulate.a, GameArea.NEAR_ALPHA, "back on the street: solid again")
	a.queue_free()
	await get_tree().process_frame


func test_an_emptied_chest_is_examined_not_opened() -> void:
	GameState.new_game()
	var a := GameArea.new()
	add_child(a)
	a.load_area("archive")
	var it: Interactable = a.interactables["chest_gallery"]
	eq(it.action_key, "ACT_OPEN", "a closed chest opens")
	GameState.commit("CHEST:archive:chest_gallery", [{"op": "currency", "amount": 1}], "system")
	eq(it.action_key, "ACT_EXAMINE", "once looted the prompt changes at once")
	a.queue_free()
	await get_tree().process_frame
	var b := GameArea.new()
	add_child(b)
	b.load_area("archive")
	eq((b.interactables["chest_gallery"] as Interactable).action_key, "ACT_EXAMINE", "and stays changed on the next visit")
	b.queue_free()
	await get_tree().process_frame


func test_young_lian_stands_out_from_the_dream_tint() -> void:
	var w := await _world("dream", 6 * 32)
	if w.player.art_dir == Player.DREAM_ART:
		eq(w.player.modulate, w.DREAM_SILHOUETTE, "the silhouette is lifted to a pale glow")
	else:
		check(w.player.modulate != Color.WHITE, "placeholder tinted")
	await _stop(w)


func test_free_text_input_shows_lians_face() -> void:
	var w := await _world()
	var box = w.dialogue
	box.show_lines(["C02-06"], "NPC_LING")
	await get_tree().process_frame
	box._advance.emit()
	await get_tree().process_frame
	box._ask_text("…")
	await get_tree().process_frame
	eq(box._speaker.text, tr("PC_LIAN"), "Lian is the speaker")
	check(box._portrait.texture != null and box._portrait.visible, "a portrait shows")
	eq(box._portrait.texture, box.portrait_for("PC_LIAN"), "with her own portrait, not Ling's")
	box._free_text.emit("")
	await get_tree().process_frame
	await _stop(w)


func test_an_emptied_supply_crate_yields_to_yan_beside_it() -> void:
	var w := await _world("town", 44 * 32, "UNCHOSEN")
	var crate: Interactable = w.area.interactables["supply_crate"]
	eq(crate.priority(), 0, "before the class: the crate offers the choice")
	GameState.commit("T:CLASS", [{"op": "set_flag", "key": "CLASS_2"}, {"op": "set_player", "key": "class_id", "value": "WARRIOR"}], "story", false)
	check(crate.priority() < 0, "emptied: below anyone standing beside it")
	await _stop(w)


func test_camera_catches_up_on_a_long_drop() -> void:
	var w := await _world()
	eq(w.camera.position_smoothing_speed, w.CAMERA_SMOOTHING, "standing: the usual easing")
	for i in 20:
		w.player.velocity.y = 850.0
		w._physics_process(1.0 / 60.0)
	eq(w.camera.position_smoothing_speed, w.CAMERA_FALL_SMOOTHING, "a long drop: the view follows faster")
	for i in 20:
		w.player.velocity.y = 0.0
		w._physics_process(1.0 / 60.0)
	eq(w.camera.position_smoothing_speed, w.CAMERA_SMOOTHING, "landed: back to the usual easing")
	await _stop(w)


func test_the_prompt_on_screen_changes_once_the_chest_is_looted() -> void:
	var w := await _world("archive", 61 * 32 + 16)
	w.player.global_position = (w.area.interactables["chest_gallery"] as Node2D).global_position
	for i in 6:
		await get_tree().physics_frame
	eq(w.player.interact_target, w.area.interactables["chest_gallery"], "standing at the chest")
	check(w.hud._prompt.text.contains(tr("ACT_OPEN")), "before: %s" % w.hud._prompt.text)
	w._on_interactable(w.player.interact_target, w.player)
	await get_tree().process_frame
	check(GameState.has_event("CHEST:archive:chest_gallery"), "looted")
	check(w.hud._prompt.text.contains(tr("ACT_EXAMINE")), "after: %s" % w.hud._prompt.text)
	await _stop(w)


func test_boss_bar_name_uses_the_bundled_cjk_font() -> void:
	# Without the theme the label fell back to the OS font: Chinese showed as
	# boxes in the browser, where there is no system CJK font (R24 play).
	var w := await _world("tower_core", 6 * 32)
	w.hud.show_boss(w.boss)
	await get_tree().process_frame
	eq(w.hud._boss_label.get_theme_font("font"), UiTheme.font, "the bundled pixel font")
	check(UiTheme.font.has_char("守".unicode_at(0)), "which has the glyphs")
	await _stop(w)


func test_tower_anchor_first_touched_after_the_warden_offers_travel() -> void:
	var w := await _world("tower", 8 * 32)
	GameState.data["world"]["boss_defeated"] = true
	GameState.data["world"]["fast_travel_unlocked"] = true
	GameState.commit("T:TOWN_NODE", [{"op": "activate_node", "id": "FT_TOWN_GATE", "kind": "travel"}], "story", false)
	w._h_tower_anchor({})
	for i in 4:
		await get_tree().process_frame
	check(GameState.has_flag("TOWER_ANCHOR_ACTIVATED"), "registered")
	eq(w.dialogue.current_line, "TRAVEL-X-ASK", "travel offered, not the 'sealed until the Warden' line")
	w.dialogue._advance.emit()
	for i in 3:
		await get_tree().process_frame
	w.dialogue._choice_made.emit(1)  # stay
	for i in 3:
		await get_tree().process_frame
	await _stop(w)


func test_short_choices_share_rows_and_keep_the_speakers_visible() -> void:
	var w := await _world()
	var box = w.dialogue
	box.show_lines(["C02-06"], "NPC_LING")
	await get_tree().process_frame
	box._advance.emit()
	await get_tree().process_frame
	var tops := {}
	for labels in [["留下来", "今晚不行"], ["坦诚：会害怕", "安静陪伴", "务实：从今天起一起记录", "冷淡：不愿多谈", "用自己的话回答……"]]:
		box._open()
		box._text.text = "你会害怕吗？"
		box._ask_choice(labels)
		for i in 4:
			await get_tree().process_frame
		tops[labels.size()] = box._panel.get_global_rect().position.y
		print("  choice box top with %d options: %d" % [labels.size(), tops[labels.size()]])
		# Keyboard order is the list order across rows.
		var b0: Button = box._choices.get_child(0)
		eq(b0.get_node(b0.focus_neighbor_bottom), box._choices.get_child(1), "Down from the first goes to the second")
		box._choice_made.emit(0)
		await get_tree().process_frame
	var feet := _feet_on_screen(w)
	check(tops[2] >= feet, "two short options: the box stays below the speakers' feet (top %d, feet %d)" % [tops[2], feet])
	check(tops[5] >= 280.0, "five options: the box stays in the lower half (top %d)" % tops[5])
	await _stop(w)


func test_enemies_hold_while_a_conversation_is_open() -> void:
	# R24 browser play: a wolf killed Lian while she typed to Ling (an AI reply
	# can take half a minute). While the box is open nothing attacks or lands.
	var w := await _world("town", 20 * 32)
	var wolf := EnemyTypes.create("RAIN_WOLF")
	w.area.add_child(wolf)
	wolf.global_position = w.player.global_position + Vector2(40, 0)
	w._hook_enemy(wolf)
	var full: int = w.player.combat.hp
	w.dialogue.show_lines(["C02-06"], "NPC_LING")
	await get_tree().physics_frame
	var at := wolf.global_position
	for i in 180:
		await get_tree().physics_frame
	eq(w.player.combat.hp, full, "three seconds beside a wolf with the box open: no damage")
	eq(wolf.global_position, at, "the wolf stands still")
	eq(w.player.combat.receive_hit(Hit.make(30.0, wolf, Vector2.ZERO)), 0, "a hit already on its way does not land either")
	w.dialogue._advance.emit()
	var hurt := false
	for i in 300:
		await get_tree().physics_frame
		if w.player.combat.hp < full:
			hurt = true
			break
	check(hurt, "the box closed: the wolf fights again")
	await _stop(w)
