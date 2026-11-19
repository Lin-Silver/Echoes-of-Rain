extends TestCase
## Formal art wired into the game (game/assets/art via ArtSprites): Lian's two
## sprite sets with their action animations and manifest VFX; the placeholder
## stays as the fallback when a set is missing.

var area: GameArea
var player: Player


func _spawn(cls: String) -> PlayerCombat:
	GameState.new_game()
	var start: Array = SkillRules.data()["starting"][cls]
	var ops: Array = [{"op": "set_player", "key": "class_id", "value": cls}]
	for s in start:
		ops.append({"op": "learn_skill", "skill": s})
	ops.append({"op": "init_loadout", "actives": start})
	check(GameState.commit("SETUP", ops, "story", false), "setup " + cls)
	area = GameArea.new()
	add_child(area)
	area.load_area("town")
	player = Player.new()
	area.add_child(player)
	player.input_override = {}
	player.combat.input_override = {}
	var x := 30 * 32 + 16.0
	player.position = Vector2(x, area.ground_y_at(x) - 1)
	await _frames(5)
	return player.combat


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _cleanup() -> void:
	area.queue_free()
	await get_tree().process_frame


func _vfx_names() -> Array:
	var out: Array = []
	for c in player.get_children():
		if String(c.name).begins_with("Vfx_"):
			out.append(String(c.get_meta("art_dir", "")) + ":" + String((c as AnimatedSprite2D).animation))
	return out


func test_loader_reads_manifests_on_the_source_grid() -> void:
	var dir := "res://assets/art/sprites/lian_warrior"
	var sf := ArtSprites.frames(dir)
	check(sf != null, "warrior frames load")
	for a in ["idle", "run", "jump", "fall", "land", "dodge", "hurt", "death", "interact", "attack_1", "attack_2",
			"attack_3", "block", "block_hold", "skill_dash", "skill_heavy", "skill_multi", "skill_spin"]:
		check(sf.has_animation(a), "warrior has " + a)
	eq((sf.get_frame_texture("idle", 0) as AtlasTexture).region.size, Vector2(96, 128), "2x source cell")
	var s := ArtSprites.sprite(dir)
	eq(s.scale, Vector2(0.5, 0.5), "drawn at 1 / density")
	eq(s.position, Vector2(0, -32), "feet on the origin")
	s.free()
	eq(ArtSprites.sprite("res://assets/art/sprites/does_not_exist"), null, "missing set -> null (placeholder stays)")
	var fx := ArtSprites.vfx("res://assets/art/vfx/warrior_slashes/attack_1.png")
	check(fx != null and fx.material is CanvasItemMaterial and (fx.material as CanvasItemMaterial).blend_mode == CanvasItemMaterial.BLEND_MODE_ADD, "slash is additive")
	fx.free()


func test_warrior_actions_show_their_strips() -> void:
	var c := await _spawn("WARRIOR")
	eq(player.art_dir, "res://assets/art/sprites/lian_warrior", "warrior art")
	eq(player._sprite.animation, &"idle", "idle at rest")
	c.input_override = {"attack": true}
	await _frames(2)
	eq(player._sprite.animation, &"attack_1", "first swing strip")
	check(_vfx_names().has("res://assets/art/vfx/warrior_slashes:attack_1"), "its slash arc plays: %s" % [_vfx_names()])
	check(not c._swing.visible, "placeholder swing hidden under the art")
	await _frames(40)
	c.input_override = {"block": true}
	await _frames(3)
	eq(player._sprite.animation, &"block", "guard up")
	await _frames(15)
	eq(player._sprite.animation, &"block_hold", "guard held")
	c.input_override = {}
	await _frames(20)
	player.act("skill_spin", 0.3, "W_U01")
	await _frames(1)
	check(_vfx_names().has("res://assets/art/vfx/warrior_ultimate:skill_spin"), "ultimate uses its VFX variant: %s" % [_vfx_names()])
	await _frames(40)
	player.step(1.0 / 60.0, 0.0, false, false, true)
	await _frames(1)
	eq(player._sprite.animation, &"dodge", "dodge strip")
	player.facing = -1
	player.act("attack_2")
	await _frames(1)
	check(player._sprite.flip_h, "faces left")
	await _cleanup()


func test_mage_switch_cast_and_charge() -> void:
	var c := await _spawn("MAGE")
	eq(player.art_dir, "res://assets/art/sprites/lian_mage", "mage art")
	c.resource = c.resource_max
	c.input_override = {"attack": true, "attack_held": true}
	await _frames(1)
	for i in 10:
		c.input_override = {"attack_held": true}
		await _frames(1)
	eq(player._sprite.animation, &"charge", "charging")
	for i in 30:
		c.input_override = {"attack_held": true}
		await _frames(1)
	eq(player._sprite.animation, &"charge_hold", "fully charged")
	c.input_override = {}
	await _frames(2)
	eq(player._sprite.animation, &"cast_charged", "charged release")
	# A class change swaps the whole set.
	GameState.data["player"]["class_id"] = "WARRIOR"
	player.refresh_class()
	eq(player.art_dir, "res://assets/art/sprites/lian_warrior", "back to the warrior set")
	eq(player.get_children().filter(func(n: Node) -> bool: return n is AnimatedSprite2D and n.name == &"Sprite").size(), 1, "one body sprite")
	await _cleanup()


func _enemy(kind: String, dx: float) -> Enemy:
	var e := EnemyTypes.create(kind)
	var x := player.position.x + dx
	e.position = Vector2(x, area.ground_y_at(x))
	area.add_child(e)
	e.target = player
	return e


func test_every_enemy_kind_uses_its_art() -> void:
	await _spawn("WARRIOR")
	for kind in ["RAIN_WOLF", "MOSS_SHELL", "THORN_VINE", "ECHO_REMNANT", "MINING_CONSTRUCT", "CRYSTAL_SENTINEL",
			"MINE_HEAVY_GUARD", "FOREST_ROOTBINDER", "TRAINING_DUMMY"]:
		var e := _enemy(kind, 400)
		await _frames(1)
		check(e._art != null and not e._body.visible, kind + " drawn with its art, placeholder hidden")
		e.queue_free()
	await _frames(2)
	# The wolf: crouch, then the pounce strip for its attack; hit flash + hurt.
	var w := _enemy("RAIN_WOLF", 120)
	var warned := false
	for i in 240:
		await _frames(1)
		if w.state == "telegraph":
			warned = true
			break
	check(warned, "wolf warns")
	await get_tree().process_frame
	eq(w._art.animation, &"telegraph", "warning strip")
	w._set_state("attack")
	await get_tree().process_frame
	eq(w._art.animation, &"pounce", "its attack is the pounce")
	w.queue_free()
	# The rootbinder shows the warning of the attack it chose.
	var r: EnemyTypes.ForestRootbinder = _enemy("FOREST_ROOTBINDER", 100)
	r.mode = "grasp"
	r.state = "telegraph"
	await get_tree().process_frame
	eq(r._art.animation, &"telegraph_grasp", "grasp warning")
	r.mode = "sweep"
	r.state = "attack"
	await get_tree().process_frame
	eq(r._art.animation, &"sweep", "sweep strike")
	r.queue_free()
	await _cleanup()


func test_rock_sizes_and_damage_states() -> void:
	await _spawn("WARRIOR")
	var rock := EnemyTypes.BreakableRock.new()
	rock.configure_from({"width_tiles": 2, "top_row": 10, "bottom_row": 12, "hp": 40, "id": "t"}, 32)
	rock.position = player.position + Vector2(200, 0)
	area.add_child(rock)
	await get_tree().process_frame
	eq(String(rock._art.get_meta("art_dir")), "res://assets/art/sprites/breakable_rock/tall", "2x3 tiles -> tall art")
	eq(rock._art.animation, &"intact", "intact")
	rock.receive_hit(Hit.make(5, player))
	await get_tree().process_frame
	eq(rock._art.animation, &"cracked", "cracked after a hit")
	await _cleanup()


func test_warden_art_follows_phase_and_attack() -> void:
	await _spawn("WARRIOR")
	var b := WardenBoss.new()
	b.position = player.position + Vector2(260, 0)
	area.add_child(b)
	b.target = player
	await get_tree().process_frame
	check(b._art != null and not b._body.visible and not b._core.visible, "Warden drawn with its art")
	eq(String(b._art.get_meta("art_dir")), "res://assets/art/sprites/warden_echo/phase_1", "phase 1 set")
	check(b._art.flip_h, "faces Lian on its left")
	b.attack = "SLAM"
	b._set_stage("warn", 1.0)
	await get_tree().process_frame
	eq(b._art.animation, &"telegraph_slam", "slam warning")
	b.phase = 1
	b.attack = "RIPPLE2"
	b._set_stage("act", 1.0)
	await get_tree().process_frame
	eq(String(b._art.get_meta("art_dir")), "res://assets/art/sprites/warden_echo/phase_2", "phase 2 set")
	eq(b._art.animation, &"ripple2", "phase 2 ripple")
	b.stage = "dormant"
	await _cleanup()


func test_dialogue_portraits() -> void:
	for id in ["PC_LIAN", "SPK_LIAN_INNER", "NPC_LING", "NPC_QI", "NPC_YAN", "NPC_LI", "NPC_GU", "NPC_CHE"]:
		check(DialogueBox.portrait_for(id) != null, "portrait for " + id)
	eq(DialogueBox.portrait_for("SPK_CAPTION"), null, "captions have none")
	var box := DialogueBox.new()
	add_child(box)
	await get_tree().process_frame
	box._open()
	box._show_text("Ling", "...", "", "", "NPC_LING")
	check(box._portrait.visible and box._portrait.texture != null, "Ling's portrait shows")
	box._show_text("", "caption", "", "", "")
	check(not box._portrait.visible, "no portrait for a caption")
	box.queue_free()
	await get_tree().process_frame
