extends "res://tests/t07_route_case.gd"
## T07 player loop on a NATURAL route, per class: a real-route save (bot
## play from a new game: forest + archive investigated, C20 linked; built by
## make_route_fixture at 2a08635, no rule-setup event), then only real play:
## the town eaves (active), the archive gallery and the forest far bank
## (passives), the tower scaffold before the Boss (ultimate), back to the
## library desk, learn and equip through the menu, then keys on the town
## training dummy, then save and reload. The two old chests were opened in
## that save already: the new records are still there, nothing doubles.



func test_warrior_natural_t07_loop() -> void:
	await _load_fixture(W_FIX)
	var hp0: int = bot.world.player.combat.max_hp
	await _collect("WARRIOR")
	await _learn_and_equip("WARRIOR", "W_A03")
	eq(_p()["loadout"], ["W_A01", "W_A02", "W_A03"], "loadout after the desk")
	var c: PlayerCombat = bot.world.player.combat
	eq(c.max_hp, hp0 + 15, "W_P02: +15 max HP (%d -> %d)" % [hp0, c.max_hp])
	eq(SkillRules.passive_total(_p(), "phys_mult"), 0.1, "W_P01: +10% physical")
	eq(SkillRules.equipped_ultimate(_p()), "W_U01", "ultimate slotted")
	var d := await _face_dummy(-6.0)
	print("  [t07] warrior x=%.1f facing=%d dummy x=%.1f" % [bot.player().position.x, bot.player().facing, d.position.x])
	var hits: Array = []
	d.damaged.connect(func(a: int, _r: String) -> void: hits.append(a))
	var used: Array = []
	c.skill_used.connect(func(id: String) -> void: used.append(id))
	var refused: Array = []
	c.skill_refused.connect(func(id: String, r: String) -> void: refused.append([id, r]))
	await _key(KEY_3)
	await bot._frames(60)
	eq(used, ["W_A03"], "key 3 casts the new active")
	eq(hits.size(), 3, "spin: 3 hits on the dummy (%s)" % str(hits))
	await _key(KEY_4)
	check(refused.has(["W_U01", "no_resource"]), "ultimate refused without 100 rage")
	for i in 120:  # build rage with plain attacks (J)
		if c.resource >= 100.0:
			break
		await _key(KEY_J)
		await bot._frames(14)
	check(c.resource >= 100.0, "rage built to %.0f by attacking" % c.resource)
	await bot._frames(40)  # the last swing ends (a skill during a swing is refused as busy)
	hits.clear()
	refused.clear()
	await _key(KEY_4)
	await bot._frames(90)
	check(used.has("W_U01"), "key 4: the ultimate (refused: %s)" % str(refused))
	check(c.resource < 50.0, "rage spent (%.0f left)" % c.resource)
	check(hits.size() >= 6, "ultimate hits (%d)" % hits.size())
	GameState.data["player"]["position"] = []
	var save := SaveManager.export_text()
	var t0: Array = _p()["learned_skills"].duplicate()
	await _stop()
	await _load_text(save)
	eq(_p()["learned_skills"], t0, "learned skills after reload")
	eq(_p()["loadout"], ["W_A01", "W_A02", "W_A03"], "loadout after reload")
	eq(bot.world.player.combat.max_hp, hp0 + 15, "passive HP after reload")
	await _stop()


func test_mage_natural_t07_loop() -> void:
	await _load_fixture(M_FIX)
	await _collect("MAGE")
	await _learn_and_equip("MAGE", "M_A04")
	eq(_p()["loadout"], ["M_A01", "M_A03", "M_A04"], "loadout after the desk")
	var c: PlayerCombat = bot.world.player.combat
	eq(SkillRules.passive_total(_p(), "elem_mult"), 0.15, "M_P01: +15% elemental")
	eq(SkillRules.passive_total(_p(), "reaction_mana"), 6.0, "M_P02: +6 mana per reaction")
	eq(SkillRules.equipped_ultimate(_p()), "M_U01", "ultimate slotted")
	var d := await _face_dummy(20.0)
	print("  [t07] mage x=%.1f facing=%d dummy x=%.1f" % [bot.player().position.x, bot.player().facing, d.position.x])
	var reactions: Array = []
	d.damaged.connect(func(_a: int, r: String) -> void:
		if r != "":
			reactions.append(r))
	var used: Array = []
	c.skill_used.connect(func(id: String) -> void: used.append(id))
	var refused: Array = []
	c.skill_refused.connect(func(id: String, r: String) -> void: refused.append([id, r]))
	await _key(KEY_1)
	check(await _until(func() -> bool: return d.aura == "fire", 60), "key 1: fire attaches")
	var mana_before := c.resource
	await _key(KEY_2)
	await bot._frames(20)
	check(reactions.has("melt"), "key 2: frost on fire = melt (%s)" % str(reactions))
	check(c.resource > mana_before - 14.0, "M_P02 refund after the reaction (%.1f -> %.1f, ring costs 14)" % [mana_before, c.resource])
	await _key(KEY_4)
	check(refused.has(["M_U01", "needs_resonance"]) or c.resonance >= 3, "ultimate needs resonance 3 (now %d)" % c.resonance)
	await bot._frames(40)
	await _key(KEY_3)  # frost ticks
	await bot._frames(150)
	await _key(KEY_1, 45)  # held: the charged fire bolt
	await bot._frames(40)
	check(c.resonance >= 3, "resonance built to %d" % c.resonance)
	await _key(KEY_4)
	await bot._frames(90)
	check(used.has("M_U01"), "key 4: the ultimate once resonance allows (%s; refused %s)" % [str(used), str(refused)])
	eq(used.slice(0, 3), ["M_A01", "M_A03", "M_A04"], "keys 1-3 cast slots 1-3")
	GameState.data["player"]["position"] = []
	var save := SaveManager.export_text()
	var t0: Array = _p()["learned_skills"].duplicate()
	await _stop()
	await _load_text(save)
	eq(_p()["learned_skills"], t0, "learned skills after reload")
	eq(_p()["loadout"], ["M_A01", "M_A03", "M_A04"], "loadout after reload")
	await _stop()
