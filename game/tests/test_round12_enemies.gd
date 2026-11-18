extends TestCase

const EnemyFighter := preload("res://tests/enemy_fighter.gd")
## T15: the three forest enemies (苔壳虫 moss shell, 荆棘藤怪 thorn vine, 森域盘根者
## forest rootbinder elite), in real physics. Rules first, then a player-like
## fighter for each class with only the kit a player has by then (the two
## starting actives, plain attacks, dodge, jump; NO equipment, which is weaker
## than real play). The fighter reads only what the game shows: the warning
## state, the marked thorn zones, the elite's warned attack. Placeholder art.

var area: GameArea
var player: Player


func _spawn(cls: String, x: float = 30 * 32 + 16) -> PlayerCombat:
	GameState.new_game()
	var start: Array = SkillRules.data()["starting"][cls]
	var ops: Array = [{"op": "set_player", "key": "class_id", "value": cls}]
	for s in start:
		ops.append({"op": "learn_skill", "skill": s})
	ops.append({"op": "init_loadout", "actives": start})
	check(GameState.commit("SETUP", ops, "story", false), "rule setup " + cls)
	area = GameArea.new()
	add_child(area)
	area.load_area("town")
	player = Player.new()
	area.add_child(player)
	player.input_override = {}
	player.combat.input_override = {}
	player.position = Vector2(x, area.ground_y_at(x) - 1)
	await _frames(5)
	return player.combat


func _enemy(kind: String, dx: float) -> Enemy:
	var e := EnemyTypes.create(kind)
	var x := player.position.x + dx
	e.position = Vector2(x, area.ground_y_at(x))
	area.add_child(e)
	e.target = player
	return e


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _cleanup() -> void:
	area.queue_free()
	await get_tree().process_frame


func _until(cond: Callable, frames: int) -> bool:
	for i in frames:
		if cond.call():
			return true
		await _frames(1)
	return cond.call()


## --- Moss shell -------------------------------------------------------------

func test_moss_shell_front_and_back() -> void:
	await _spawn("WARRIOR")
	var s: EnemyTypes.MossShell = _enemy("MOSS_SHELL", 300)
	s.target = null
	await _frames(2)
	s.shell_dir = -1  # front faces west, toward Lian
	eq(s.receive_hit(Hit.make(20, player)), CombatRules.damage(20 * 0.25, 1.0), "front: 25%")
	player.position.x = s.position.x + 60
	eq(s.receive_hit(Hit.make(20, player)), CombatRules.damage(20 * 1.5, 1.0), "back: 150%")
	await _cleanup()


func test_moss_shell_rolls_past_and_turns_late() -> void:
	await _spawn("WARRIOR")
	var s: EnemyTypes.MossShell = _enemy("MOSS_SHELL", 110)
	check(await _until(func() -> bool: return s.state == "telegraph", 120), "warns first")
	var side0 := signf(s.position.x - player.position.x)
	player.input_override = {"dodge": true}  # i-frames through the roll
	await _frames(2)
	player.input_override = {}
	check(await _until(func() -> bool: return s.state == "recover", 120), "rolled")
	check(signf(s.position.x - player.position.x) != side0 or absf(s.position.x - player.position.x) < 30.0,
		"the roll carried it past Lian (%.0f vs %.0f)" % [s.position.x, player.position.x])
	var back := signf(player.global_position.x - s.global_position.x) != float(s.shell_dir)
	check(back, "it recovers with its back to her")
	var hp0 := s.hp
	s.receive_hit(Hit.make(20, player))
	eq(hp0 - s.hp, CombatRules.damage(20 * 1.5, 1.0), "a back hit in the opening")
	check(await _until(func() -> bool: return s.state == "chase" or s.state == "telegraph", 120), "back to chase")
	var turned_at := -1
	for i in 120:
		if s.shell_dir == int(signf(player.global_position.x - s.global_position.x)):
			turned_at = i
			break
		await _frames(1)
	check(turned_at >= 40, "the shell turns only after its delay (%d frames)" % turned_at)
	await _cleanup()


## --- Thorn vine -------------------------------------------------------------

func test_thorn_vine_warns_and_leaves_safe_gaps() -> void:
	await _spawn("WARRIOR")
	var v: EnemyTypes.ThornVine = _enemy("THORN_VINE", 150)
	check(await _until(func() -> bool: return v.state == "telegraph", 120), "warns")
	var rel := player.global_position.x - v.global_position.x
	check(v.zones.any(func(c: float) -> bool: return absf(c - rel) < 1.0), "one zone under Lian: %s rel %.0f" % [str(v.zones), rel])
	for i in v.zones.size() - 1:
		eq(v.zones[i + 1] - v.zones[i], v.ZONE_W + v.GAP_W, "regular spacing")
	check(v._marks[0].visible, "the zones are marked on the ground")
	check(v.GAP_W / 2.0 + v.ZONE_W / 2.0 < Player.RUN_SPEED * v.telegraph_time, "a gap is reachable in time")
	# Step 64 px west into the gap: no damage.
	var hp0 := player.combat.hp
	var goal := player.position.x - 64.0
	for i in 60:
		if player.position.x <= goal:
			break
		player.input_override = {"dir": -1.0}
		await _frames(1)
	player.input_override = {}
	check(await _until(func() -> bool: return v.state == "recover", 90), "erupted")
	eq(player.combat.hp, hp0, "standing in a gap: unhurt")
	# Next time she stays in the marked zone: hurt.
	player.combat._hurt_iframes = 0.0
	check(await _until(func() -> bool: return v.state == "telegraph", 240), "warns again")
	check(await _until(func() -> bool: return v.state == "recover", 120), "erupted again")
	check(player.combat.hp < hp0, "standing in a marked zone: hurt (%d -> %d)" % [hp0, player.combat.hp])
	await _cleanup()


## --- Forest rootbinder (elite) ----------------------------------------------

func test_rootbinder_sweep_jump_grasp_dodge_and_window() -> void:
	await _spawn("WARRIOR")
	var r: EnemyTypes.ForestRootbinder = _enemy("FOREST_ROOTBINDER", 120)
	check(await _until(func() -> bool: return r.state == "telegraph", 120), "warns")
	eq(r.mode, "sweep", "close: the root sweep")
	check(r._mark_l.visible and r._mark_r.visible, "both sides marked")
	var hp0 := player.combat.hp
	check(await _until(func() -> bool: return r._t >= r.telegraph_time - 0.1, 90), "just before the sweep")
	player.input_override = {"jump": true, "jump_held": true}
	await _frames(20)
	player.input_override = {}
	check(await _until(func() -> bool: return r.state == "recover", 60), "swept")
	eq(player.combat.hp, hp0, "jumped over the sweep")
	var rh := r.hp
	await _frames(int(r.recover_time * 60.0) - 20)
	check(r.state == "recover", "a long counter window (%.1f s)" % r.recover_time)
	r.receive_hit(Hit.make(20, player))
	check(r.hp < rh, "hit in the window")
	await _cleanup()
	# At range (out of the sweep, inside its reach): step back during an opening.
	await _spawn("WARRIOR")
	r = _enemy("FOREST_ROOTBINDER", 120)
	check(await _until(func() -> bool: return r.state == "recover", 240), "first attack over")
	player.combat._hurt_iframes = 0.0
	player.combat.hp = player.combat.max_hp
	player.position.x = r.position.x - 230.0
	check(await _until(func() -> bool: return r.state == "telegraph", 240), "warns")
	eq(r.mode, "grasp", "at range: the grasp")
	check(r._mark_g.visible, "the grasp lane is marked")
	hp0 = player.combat.hp
	var x0 := player.position.x
	check(await _until(func() -> bool: return r.state == "attack", 90), "grasp")
	await _frames(int(r.attack_time * 60.0) + 2)
	check(player.combat.hp < hp0, "standing in the lane: hurt")
	check(player.position.x > x0 + 20.0, "and dragged toward it (%.0f -> %.0f)" % [x0, player.position.x])
	player.combat._hurt_iframes = 0.0
	player.position.x = r.position.x - 230.0
	hp0 = player.combat.hp
	check(await _until(func() -> bool: return r.state == "telegraph", 300), "warns again")
	eq(r.mode, "grasp", "grasp again")
	check(await _until(func() -> bool: return r._t >= r.telegraph_time - 0.05, 90), "just before")
	player.facing = 1
	player.input_override = {"dodge": true}
	await _frames(2)
	player.input_override = {}
	await _frames(20)
	eq(player.combat.hp, hp0, "dodged through the grasp")
	await _cleanup()


func test_rootbinder_keeps_to_its_clearing() -> void:
	await _spawn("WARRIOR")
	var r: EnemyTypes.ForestRootbinder = _enemy("FOREST_ROOTBINDER", 140)
	var home := r.position.x
	for i in 240:
		player.input_override = {"dir": -1.0}
		await _frames(1)
	player.input_override = {}
	await _frames(240)
	check(absf(r.position.x - home) <= r.LEASH + r.patrol_half_width + 10.0, "stays near home (%.0f from it)" % absf(r.position.x - home))
	await _cleanup()


## --- Both classes, chapter kit, a player-like fighter -----------------------

func _fight(e: Enemy, seconds: float) -> bool:
	return await EnemyFighter.fight(player, e, seconds)


func _duel(cls: String, kind: String, dx: float, seconds: float) -> void:
	var c := await _spawn(cls)
	var e := _enemy(kind, dx)
	var won := await _fight(e, seconds)
	print("  [t15] %s vs %s: won=%s hp=%d/%d" % [cls, kind, str(won), c.hp, c.max_hp])
	check(won, "%s beats %s with the chapter kit" % [cls, kind])
	check(c.hp > 0, "%s survives" % cls)
	await _cleanup()


func test_warrior_beats_the_three() -> void:
	await _duel("WARRIOR", "MOSS_SHELL", 200, 90)
	await _duel("WARRIOR", "THORN_VINE", 200, 90)
	await _duel("WARRIOR", "FOREST_ROOTBINDER", 200, 180)


func test_mage_beats_the_three() -> void:
	await _duel("MAGE", "MOSS_SHELL", 200, 90)
	await _duel("MAGE", "THORN_VINE", 200, 90)
	await _duel("MAGE", "FOREST_ROOTBINDER", 260, 180)
