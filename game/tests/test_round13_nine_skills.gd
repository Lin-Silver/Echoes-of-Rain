extends "res://tests/t07_route_case.gd"
## Round 13: all nine skills of a class in ONE save, by real play. From the
## same natural route saves as Round 12 (forest + archive done, no rule
## setup): the four Round 12 record chests, then the mine (its existing
## inspection chest holds W_A04 / M_A02), back to the library desk: learn all
## nine, equip the mine skill through the menu, save, reload, and trigger it
## in combat. The Round 12 eight-skill route stays as the old-save regression.
## The only scripted parts are the player's inputs (bot / parry timing).


func _mine_record(cls: String) -> void:
	var w := cls == "WARRIOR"
	var label := cls.to_lower() + " mine"
	check(await bot.walk_to(bot.tile_x(100), 6.0, 4800), label + ": mine road")
	check(await _exit("to_mine", "mine"), label + ": in the mine")
	if not GameState.has_flag("M_TOOL_ACCESS"):
		check(await bot.use_id("tool_cabinet"), label + ": public tool cabinet")
	check(await bot.cross_lift_gap(true), label + ": over the open lift shaft")
	check(await bot.side_shaft_down(), label + ": down the side shaft")
	check(await bot.use_id("guard_console"), label + ": guard console (tools)")
	await _open_chest("chest_inspection", "REC_W_A04" if w else "REC_M_A02", label)
	check(await bot.side_shaft_up(), label + ": back up the side shaft")
	check(await bot.cross_lift_gap(false), label + ": back over the shaft")
	check(await _exit("to_town", "town"), label + ": back in town")


func _all_nine(cls: String) -> Array:
	var out: Array = []
	for id in SkillRules.data()["skills"].keys():
		if SkillRules.skill(id)["class"] == cls:
			out.append(id)
	return out


func _kinds_learned(cls: String) -> Dictionary:
	var k := {"active": 0, "ultimate": 0, "passive": 0}
	for id in _p()["learned_skills"]:
		if SkillRules.skill(id)["class"] == cls:
			k[SkillRules.skill(id)["slot"]] += 1
	return k


## A real perfect parry against a forest wolf (block as its pounce lands),
## then key 3 within the counter window.
func _parry_then_counter(label: String) -> bool:
	var c: PlayerCombat = bot.world.player.combat
	var used: Array = []
	c.skill_used.connect(func(id: String) -> void: used.append(id))
	var refused: Array = []
	c.skill_refused.connect(func(id: String, r: String) -> void: refused.append([id, r]))
	for attempt in 8:
		var wolf: Enemy = null
		for e in bot.world.area.enemies:
			if is_instance_valid(e) and e.enemy_id == "RAIN_WOLF" and e.state != "dead":
				if wolf == null or absf(e.position.x - bot.player().position.x) < absf(wolf.position.x - bot.player().position.x):
					wolf = e
		if wolf == null:
			return false
		var parried := false
		for i in 600:
			if not is_instance_valid(wolf) or wolf.state == "dead":
				break
			var dx := wolf.global_position.x - bot.player().global_position.x
			bot.player().facing = int(signf(dx)) if dx != 0.0 else 1
			var mv := 0.0
			if absf(dx) > 120.0:
				mv = signf(dx)
			bot.player().input_override = {"dir": mv}
			var block := wolf.state == "attack" and absf(dx) < 70.0
			c.input_override = {"block": block}
			await bot._frames(1)
			if c._since_parry < 0.2:
				parried = true
				break
		c.input_override = null  # real keys again (a scripted dict would swallow key 3)
		bot.player().input_override = null
		if parried:
			await bot._frames(4)
			await _key(KEY_3)
			await bot._frames(40)
			print("  [r13] %s parry -> skills %s refused %s" % [label, str(used), str(refused)])
			if used.has("W_A04"):
				return true
	return false


func test_warrior_nine_skills_in_one_save() -> void:
	await _load_fixture(W_FIX)
	var hp0: int = bot.world.player.combat.max_hp
	await _collect("WARRIOR")
	await _mine_record("WARRIOR")
	await _learn_and_equip("WARRIOR", "W_A04", true)
	var learned: Array = _p()["learned_skills"].duplicate()
	learned.sort()
	var want := _all_nine("WARRIOR")
	want.sort()
	eq(learned, want, "the save holds all nine warrior skills")
	eq(_kinds_learned("WARRIOR"), {"active": 6, "ultimate": 1, "passive": 2}, "six actives, one ultimate, two passives")
	eq(_p()["loadout"], ["W_A01", "W_A02", "W_A04"], "W_A04 in slot 3")
	GameState.data["player"]["position"] = []
	var save := SaveManager.export_text()
	await _stop()
	await _load_text(save)
	eq(_p()["loadout"], ["W_A01", "W_A02", "W_A04"], "after reload: the loadout")
	eq(_p()["learned_skills"].size(), 9, "after reload: nine skills")
	eq(bot.world.player.combat.max_hp, hp0 + 15, "after reload: W_P02 HP")
	eq(bot.world.player.combat.try_skill("W_A04", false), "needs_parry", "W_A04 still needs a parry")
	check(await bot.walk_to(bot.tile_x(2), 6.0), "forest road")
	check(await _exit("to_forest", "forest"), "in the forest")
	check(await _parry_then_counter("warrior"), "a real parry against a wolf, then key 3: W_A04 counter fires")
	await _stop()


func test_mage_nine_skills_in_one_save() -> void:
	await _load_fixture(M_FIX)
	await _collect("MAGE")
	await _mine_record("MAGE")
	await _learn_and_equip("MAGE", "M_A02", true)
	var learned: Array = _p()["learned_skills"].duplicate()
	learned.sort()
	var want := _all_nine("MAGE")
	want.sort()
	eq(learned, want, "the save holds all nine mage skills")
	eq(_kinds_learned("MAGE"), {"active": 6, "ultimate": 1, "passive": 2}, "six actives, one ultimate, two passives")
	eq(_p()["loadout"], ["M_A01", "M_A03", "M_A02"], "M_A02 in slot 3")
	GameState.data["player"]["position"] = []
	var save := SaveManager.export_text()
	await _stop()
	await _load_text(save)
	eq(_p()["loadout"], ["M_A01", "M_A03", "M_A02"], "after reload: the loadout")
	eq(_p()["learned_skills"].size(), 9, "after reload: nine skills")
	eq(SkillRules.passive_total(_p(), "elem_mult"), 0.15, "after reload: M_P01")
	var d := await _face_dummy(100.0)
	var hits: Array = []
	d.damaged.connect(func(a: int, _r: String) -> void: hits.append(a))
	var used: Array = []
	bot.world.player.combat.skill_used.connect(func(id: String) -> void: used.append(id))
	await _key(KEY_3)
	await bot._frames(45)
	eq(used, ["M_A02"], "key 3 casts the mine skill")
	eq(hits.size(), 1, "the fire burst lands on the dummy (%s)" % str(hits))
	await _stop()
