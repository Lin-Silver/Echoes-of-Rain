extends TestCase
## Combat in real physics: warrior combo, mage bolts, wolf telegraph/attack,
## parry/guard rules, element reactions, and the C04 class lock.

var area: GameArea
var player: Player


func _spawn(cls: String, tile_x: int) -> void:
	GameState.new_game()
	if cls != "UNCHOSEN":
		GameState.commit("CLS", [{"op": "set_player", "key": "class_id", "value": cls}], "story", false)
	area = GameArea.new()
	add_child(area)
	area.load_area("town")
	player = Player.new()
	area.add_child(player)
	player.input_override = {}
	player.combat.input_override = {}
	player.position = Vector2(tile_x * 32 + 16, area.ground_y_at(tile_x * 32 + 16) - 1)
	await _frames(5)


func _dummy_at(x: float) -> Enemy:
	var d := EnemyTypes.create("TRAINING_DUMMY")
	d.position = Vector2(x, area.ground_y_at(x))
	area.add_child(d)
	return d


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _cleanup() -> void:
	area.queue_free()
	await get_tree().process_frame


func test_warrior_three_hit_combo() -> void:
	await _spawn("WARRIOR", 30)
	var dummy := _dummy_at(player.position.x + 36)
	var total := [0]
	dummy.damaged.connect(func(a: int, _r: String) -> void: total[0] += a)
	for i in 3:
		player.combat.input_override["attack"] = true
		await _frames(18)
	await _frames(20)
	eq(total[0], 10 + 12 + 18, "combo damage 10+12+18")
	eq(int(player.combat.resource), 18, "rage +6 per landed hit")
	await _cleanup()


func test_combo_resets_after_window() -> void:
	await _spawn("WARRIOR", 30)
	var dummy := _dummy_at(player.position.x + 36)
	var hits: Array = []
	dummy.damaged.connect(func(a: int, _r: String) -> void: hits.append(a))
	player.combat.input_override["attack"] = true
	await _frames(60)  # far beyond the 0.35s combo window
	player.combat.input_override["attack"] = true
	await _frames(30)
	eq(hits, [10, 10], "a late press restarts the combo at hit 1")
	await _cleanup()


func test_mage_bolt_and_charged_bolt() -> void:
	await _spawn("MAGE", 30)
	var dummy := _dummy_at(player.position.x + 120)
	var hits: Array = []
	dummy.damaged.connect(func(a: int, _r: String) -> void: hits.append(a))
	player.combat.input_override = {"attack": true, "attack_held": true}
	await _frames(2)
	player.combat.input_override["attack_held"] = false
	await _frames(30)
	eq(hits, [8], "tap fires a basic bolt")
	var mana0 := player.combat.resource
	player.combat.input_override = {"attack": true, "attack_held": true}
	await _frames(36)  # hold 0.6s > 0.45s charge
	player.combat.input_override["attack_held"] = false
	await _frames(30)
	eq(hits, [8, 22], "held release fires a charged bolt")
	check(player.combat.resource < mana0, "charged bolt spends mana")
	await _cleanup()


func test_wolf_telegraphs_then_hits_unguarded_player() -> void:
	await _spawn("WARRIOR", 30)
	var wolf := EnemyTypes.create("RAIN_WOLF")
	wolf.position = Vector2(player.position.x + 120, area.ground_y_at(player.position.x + 120))
	area.add_child(wolf)
	wolf.target = player
	var saw_telegraph := false
	var hp0 := player.combat.hp
	for i in 90:
		await _frames(1)
		if wolf.state == "telegraph":
			saw_telegraph = true
			check(player.combat.hp == hp0, "no damage during the warning")
		if player.combat.hp < hp0:
			break
	check(saw_telegraph, "wolf showed a readable telegraph first")
	eq(hp0 - player.combat.hp, 10, "14 attack - 4 warrior defense")
	await _cleanup()


func test_parry_and_guard_rules() -> void:
	await _spawn("WARRIOR", 30)
	var wolf := EnemyTypes.create("RAIN_WOLF")
	wolf.position = player.position + Vector2(60, 0)
	area.add_child(wolf)
	await _frames(1)
	var c := player.combat
	c.blocking = true
	c._block_time = 0.05
	eq(c.receive_hit(Hit.make(14, wolf)), 0, "perfect parry negates damage")
	eq(wolf.state, "stagger", "attacker staggered")
	eq(int(c.resource), 20, "rage from parry")
	c._block_time = 0.6
	c._hurt_iframes = 0.0
	eq(c.receive_hit(Hit.make(14, wolf)), 3, "late block = guard: (14-4)*0.3")
	c._hurt_iframes = 0.0
	c.blocking = false
	eq(c.receive_hit(Hit.make(14, wolf)), 10, "no block = full damage")
	eq(c.receive_hit(Hit.make(14, wolf)), 0, "post-hit i-frames")
	c._hurt_iframes = 0.0
	player.combat.blocking = true
	c._block_time = 0.05
	wolf.position = player.position + Vector2(-60, 0)  # attack from behind
	check(c.receive_hit(Hit.make(14, wolf)) > 0, "cannot parry an attack from behind")
	await _cleanup()


func test_dodge_iframes_avoid_damage() -> void:
	await _spawn("MAGE", 30)
	player.input_override = {"dodge": true}
	await _frames(2)
	eq(player.combat.receive_hit(Hit.make(20, null)), 0, "dodge i-frames avoid the hit")
	await _cleanup()


func test_element_reactions() -> void:
	var r := CombatRules.apply_element("", "fire")
	eq(r["aura"], "fire")
	r = CombatRules.apply_element("fire", "frost")
	eq(r["reaction"]["id"], "melt")
	eq(r["aura"], "", "reaction consumes aura")
	eq(CombatRules.apply_element("lightning", "fire")["reaction"]["id"], "overload", "order independent")
	eq(CombatRules.apply_element("frost", "lightning")["reaction"]["id"], "shatter")
	eq(CombatRules.apply_element("frost", "frost")["reaction"], {}, "same element refreshes")


func test_class_choice_via_c04_is_locked() -> void:
	GameState.new_game()
	var box := DialogueBox.new()
	add_child(box)
	var picks := [1, 1, 0, 0]  # book -> "think again" -> sword -> confirm
	box.play("C04")
	while box.active:
		await get_tree().process_frame
		if box._mode == "line":
			box._advance.emit()
		elif box._mode == "choice":
			box._choice_made.emit(picks.pop_front() if not picks.is_empty() else 0)
	eq(GameState.data["player"]["class_id"], "WARRIOR", "reconsidering then picking the sword")
	check(GameState.has_flag("CLASS_2"), "CLASS_2 milestone")
	box.play("C04_PICK")
	picks = [1, 0]  # try to take the book now
	while box.active:
		await get_tree().process_frame
		if box._mode == "line":
			box._advance.emit()
		elif box._mode == "choice":
			box._choice_made.emit(picks.pop_front() if not picks.is_empty() else 0)
	eq(GameState.data["player"]["class_id"], "WARRIOR", "no class switch in chapter 1")
	box.queue_free()
