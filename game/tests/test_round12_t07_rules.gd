extends TestCase
## T07 per-skill rules in real physics (rule setup: class, learned skills
## and loadout are labelled commits; no equipment, so no crit). Each case uses
## a fresh training dummy so element auras do not carry over; resonance is
## reset between single-skill measurements and tested on its own below.

var area: GameArea
var player: Player


func _spawn(cls: String, learned: Array, loadout: Array) -> PlayerCombat:
	GameState.new_game()
	var ops: Array = [{"op": "set_player", "key": "class_id", "value": cls}]
	for s in learned:
		ops.append({"op": "learn_skill", "skill": s})
	ops.append({"op": "init_loadout", "actives": loadout})
	check(GameState.commit("SETUP", ops, "story", false), "rule setup " + cls)
	area = GameArea.new()
	add_child(area)
	area.load_area("town")
	player = Player.new()
	area.add_child(player)
	player.input_override = {}
	player.combat.input_override = {}
	player.position = Vector2(30 * 32 + 16, area.ground_y_at(30 * 32 + 16) - 1)
	player.facing = 1
	await _frames(5)
	player.combat.refresh_stats()
	return player.combat


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _dummy(dx: float) -> Enemy:
	var d := EnemyTypes.create("TRAINING_DUMMY")
	d.position = Vector2(player.position.x + dx, area.ground_y_at(player.position.x + dx))
	area.add_child(d)
	return d


func _cleanup() -> void:
	area.queue_free()
	await get_tree().process_frame


## Casts `id` (charged or not) at a fresh dummy dx ahead; returns the hits.
func _hits(c: PlayerCombat, id: String, dx: float, wait: int, charged := false) -> Array:
	var d := _dummy(dx)
	await _frames(3)
	var out: Array = []
	d.damaged.connect(func(a: int, r: String) -> void: out.append([a, r]))
	await _idle(c)
	c.resonance = 0
	c._last_element = ""
	eq(c.try_skill(id, charged), "", id + " fires")
	await _frames(wait)
	d.queue_free()
	await _frames(2)
	c.cooldowns.clear()
	return out


## The previous skill's busy window and swing are over.
func _idle(c: PlayerCombat) -> void:
	for i in 120:
		if c._skill_busy <= 0.0 and c._phase == "":
			return
		await _frames(1)


func _dmg(base: float) -> int:
	return CombatRules.damage(base, 0.0)


func _amounts(hits: Array) -> Array:
	return hits.map(func(h: Array) -> int: return int(h[0]))


func _parry(c: PlayerCombat) -> void:
	var wolf := EnemyTypes.create("RAIN_WOLF")
	wolf.position = player.position + Vector2(60, 0)
	area.add_child(wolf)
	await _frames(1)
	c.blocking = true
	c._block_time = 0.05
	c._hurt_iframes = 0.0
	eq(c.receive_hit(Hit.make(14, wolf)), 0, "a real perfect parry")
	c.blocking = false
	wolf.queue_free()
	await _frames(1)


func test_warrior_actives_rage_parry_dodge_and_ultimate() -> void:
	var c := await _spawn("WARRIOR", ["W_A01", "W_A02", "W_A03", "W_A04", "W_A05", "W_A06", "W_U01"], ["W_A01", "W_A02", "W_A03"])
	eq(_amounts(await _hits(c, "W_A01", 90, 20)), [_dmg(14)], "W_A01 dash strike 14")
	var d := _dummy(30)
	await _frames(3)
	var a2: Array = []
	d.damaged.connect(func(a: int, _r: String) -> void: a2.append(a))
	eq(c.try_skill("W_A02", false), "", "W_A02 fires")
	await _frames(30)
	eq(a2, [_dmg(24)], "W_A02 heavy strike 24")
	check(d._armor_break > 0.0, "W_A02 breaks armour")
	d.queue_free()
	c.cooldowns.clear()
	eq(_amounts(await _hits(c, "W_A03", 30, 50)), [_dmg(8), _dmg(8), _dmg(8)], "W_A03 spin 3 x 8")
	# Equipping matters: W_A04-06 are learned but not in the three slots.
	eq(c.try_skill("W_A05", false), "not_equipped", "unequipped actives cannot be cast")
	GameState.commit("L", [{"op": "set_loadout", "actives": ["W_A04", "W_A05", "W_A06"], "location": "TOWN_LIBRARY"}], "system", false)
	eq(c.try_skill("W_A04", false), "needs_parry", "W_A04 counter needs a parry")
	eq(c.try_skill("W_A06", false), "needs_dodge", "W_A06 pursuit needs a dodge")
	c.resource = 0.0
	eq(c.try_skill("W_A05", false), "no_resource", "W_A05 needs 30 rage")
	await _parry(c)
	eq(int(c.resource), 20, "parry: +20 rage")
	eq(_amounts(await _hits(c, "W_A04", 30, 30)), [_dmg(30)], "W_A04 counter 30 right after the parry")
	await _parry(c)
	eq(int(c.resource), 40, "second parry")
	eq(_amounts(await _hits(c, "W_A05", 30, 60)), [_dmg(12), _dmg(12), _dmg(20)], "W_A05 3 hits, last +8")
	eq(int(c.resource), 10, "W_A05 spent 30 rage")
	player.input_override = {"dodge": true}
	await _frames(2)
	player.input_override = {}
	eq(_amounts(await _hits(c, "W_A06", 100, 25)), [_dmg(16)], "W_A06 pursuit 16 right after a dodge")
	eq(c.try_skill("W_U01", false), "no_resource", "W_U01 needs 100 rage")
	for i in 5:
		await _parry(c)
	eq(int(c.resource), 100, "rage full")
	var u := await _hits(c, "W_U01", 30, 60)
	eq(_amounts(u), [_dmg(10), _dmg(10), _dmg(10), _dmg(10), _dmg(10), _dmg(10)], "W_U01 6 x 10")
	eq(int(c.resource), 0, "W_U01 spent 100 rage")
	await _cleanup()


func test_warrior_passives() -> void:
	var c := await _spawn("WARRIOR", ["W_A01"], ["W_A01"])
	var hp0 := c.max_hp
	var base := _amounts(await _hits(c, "W_A01", 90, 20))
	GameState.commit("P", [{"op": "learn_skill", "skill": "W_P01"}, {"op": "learn_skill", "skill": "W_P02"}], "system", false)
	c.refresh_stats()
	eq(c.max_hp, hp0 + 15, "W_P02 +15 max HP")
	var boosted := _amounts(await _hits(c, "W_A01", 90, 20))
	eq(base, [_dmg(14)], "before")
	eq(boosted, [_dmg(14 * 1.1)], "W_P01 x1.1 physical (%s -> %s)" % [str(base), str(boosted)])
	await _cleanup()


func test_mage_actives_charge_reaction_resonance_and_ultimate() -> void:
	var all := ["M_A01", "M_A02", "M_A03", "M_A04", "M_A05", "M_A06", "M_U01"]
	var c := await _spawn("MAGE", all, ["M_A01", "M_A02", "M_A03"])
	var h := await _hits(c, "M_A01", 60, 20)
	eq(_amounts(h), [_dmg(12)], "M_A01 fire bolt 12")
	h = await _hits(c, "M_A01", 60, 20, true)
	eq(_amounts(h), [_dmg(26)], "M_A01 charged 26")
	await _idle(c)
	c.resource = 100.0
	eq(c.try_skill("M_A01", true), "", "charged again")
	eq(int(round(c.resource)), 84, "charged cost 16, read right after the cast")
	c.cooldowns.clear()
	await _frames(120)  # that bolt flies off-screen before the next dummy appears
	eq(_amounts(await _hits(c, "M_A02", 120 + 0, 40)), [_dmg(22)], "M_A02 area ahead 22 after the delay")
	h = await _hits(c, "M_A03", 40, 6)
	eq(_amounts(h), [_dmg(10)], "M_A03 frost ring 10")
	GameState.commit("L", [{"op": "set_loadout", "actives": ["M_A04", "M_A05", "M_A06"], "location": "TOWN_LIBRARY"}], "system", false)
	c.resource = 100.0
	eq(_amounts(await _hits(c, "M_A04", 110, 150)), [_dmg(6), _dmg(6), _dmg(6), _dmg(6)], "M_A04 4 ticks x 6")
	eq(_amounts(await _hits(c, "M_A05", 80, 20)), [_dmg(14)], "M_A05 lightning bolt 14")
	eq(_amounts(await _hits(c, "M_A06", 150, 10)), [_dmg(12)], "M_A06 chain 12")
	# Charge through the real key path (held skill key, scripted).
	GameState.commit("L2", [{"op": "set_loadout", "actives": ["M_A01", "M_A03", "M_A05"], "location": "TOWN_LIBRARY"}], "system", false)
	c.resource = 100.0
	var d := _dummy(60)
	await _frames(3)
	var got: Array = []
	d.damaged.connect(func(a: int, r: String) -> void: got.append([a, r]))
	c.resonance = 0
	c._last_element = ""
	c.input_override = {"skill_1": true, "skill_1_held": true}
	await _frames(1)
	for i in 36:
		c.input_override = {"skill_1_held": true}
		await _frames(1)
	c.input_override = {}
	await _frames(20)
	eq(_amounts(got), [_dmg(26)], "held key 1 (0.6 s) releases the charged bolt")
	eq(d.aura, "fire", "fire attaches")
	# Reaction and resonance: fire aura + frost = melt; +1 alternate, +1 reaction.
	c.input_override = {"skill_2": true}
	await _frames(3)
	c.input_override = {}
	await _frames(3)
	check(got.size() == 2 and got[1][1] == "melt", "frost on fire: melt (%s)" % str(got))
	eq(c.resonance, 2, "resonance 2 after alternate + reaction")
	await _idle(c)
	eq(c.try_skill("M_U01", false), "needs_resonance", "M_U01 needs resonance 3")
	c.cooldowns.clear()
	await _frames(20)
	c.input_override = {"skill_3": true}  # lightning: alternate element
	await _frames(20)
	c.input_override = {}
	check(c.resonance >= 3, "resonance %d after a third element" % c.resonance)
	await _idle(c)
	c.resource = 39.0
	eq(c.try_skill("M_U01", false), "no_resource", "M_U01 needs 40 mana")
	c.resource = 100.0
	eq(c.try_skill("M_U01", false), "", "M_U01 fires with resonance 3 and mana")
	eq(int(round(c.resource)), 60, "M_U01 cost 40")
	for i in 12:
		c._add_resonance(1)
	eq(c.resonance, int(SkillRules.data()["resonance"]["max"]), "resonance caps at 5")
	await _frames(int(60 * 8.5))
	eq(c.resonance, 0, "resonance decays after 8 s without casting")
	d.queue_free()
	await _cleanup()


func test_mage_passives() -> void:
	var c := await _spawn("MAGE", ["M_A01", "M_A03"], ["M_A01", "M_A03"])
	var base := _amounts(await _hits(c, "M_A01", 60, 20))
	GameState.commit("P", [{"op": "learn_skill", "skill": "M_P01"}, {"op": "learn_skill", "skill": "M_P02"}], "system", false)
	c.refresh_stats()
	var boosted := _amounts(await _hits(c, "M_A01", 60, 20))
	eq(base, [_dmg(12)], "before")
	eq(boosted, [_dmg(12 * 1.15)], "M_P01 x1.15 elemental")
	var d := _dummy(40)
	await _frames(3)
	c.resonance = 0
	c._last_element = ""
	eq(c.try_skill("M_A01", false), "", "fire")
	await _frames(12)
	c.cooldowns.clear()
	c.resource = 50.0
	var reacted: Array = []
	d.damaged.connect(func(_a: int, r: String) -> void: reacted.append(r))
	eq(c.try_skill("M_A03", false), "", "frost ring")
	await _frames(1)
	check(reacted.has("melt"), "melt")
	check(c.resource >= 50.0 - 14.0 + 6.0 - 0.01 and c.resource <= 50.0 - 14.0 + 6.0 + 1.0,
		"M_P02: ring 14 spent, +6 back on the reaction (50 -> %.2f)" % c.resource)
	d.queue_free()
	await _cleanup()


## The loadout changes only at the library desk: never in the field or a fight.
func test_no_reconfiguration_outside_the_library() -> void:
	GameState.new_game()
	GameState.commit("SETUP", [{"op": "set_player", "key": "class_id", "value": "MAGE"}, {"op": "learn_skill", "skill": "M_A01"},
		{"op": "learn_skill", "skill": "M_A03"}, {"op": "learn_skill", "skill": "M_A05"}, {"op": "init_loadout", "actives": ["M_A01", "M_A03"]}], "story", false)
	for loc in ["FOREST_ENTRANCE", "TOWER_FORECOURT", "TOWN_SQUARE", "MINE_CAMP"]:
		var m := GameMenus.new()
		add_child(m)
		m.open("skills", loc)
		await get_tree().process_frame
		await get_tree().process_frame
		m._set_slot(2, "M_A05")
		eq(GameState.data["player"]["loadout"], ["M_A01", "M_A03"], "no change at " + loc)
		m.close()
		await get_tree().process_frame
	var inv := GameMenus.new()
	add_child(inv)
	inv.open("inventory", "TOWN_LIBRARY")
	await get_tree().process_frame
	await get_tree().process_frame
	var set_buttons := inv._box.get_children().filter(func(b: Node) -> bool: return b is Button and String(b.text).contains("…"))
	eq(set_buttons.size(), 0, "the inventory (Tab) shows skills read-only")
	inv.close()
	var desks := 0
	for id in WorldRegistry.data()["areas"].keys():
		var f := FileAccess.open("res://data/world/areas/%s.json" % id, FileAccess.READ)
		var dd: Dictionary = JSON.parse_string(f.get_as_text())
		for i in dd.get("interactables", []):
			if i.get("handler", "") == "skill_desk":
				desks += 1
				eq(String(id), "town", "the only desk is in town")
	eq(desks, 1, "one skill desk")
	eq(SkillRules.data()["loadout_locations"], ["TOWN_LIBRARY"], "loadout_locations = [TOWN_LIBRARY]")
