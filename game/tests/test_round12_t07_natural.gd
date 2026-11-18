extends "res://tests/skill_case.gd"
## T07 player loop on a NATURAL route, per class: a real-route save (bot
## play from a new game: forest + archive investigated, C20 linked; built by
## make_route_fixture at 2a08635, no rule-setup event), then only real play:
## the town eaves (active), the archive gallery and the forest far bank
## (passives), the tower scaffold before the Boss (ultimate), back to the
## library desk, learn and equip through the menu, then keys on the town
## training dummy, then save and reload. The two old chests were opened in
## that save already: the new records are still there, nothing doubles.

const W_FIX := "res://tests/fixtures/save_route_forest_archive_warrior_2a08635.json"
const M_FIX := "res://tests/fixtures/save_route_forest_archive_mage_2a08635.json"


func _area_id() -> String:
	return String(bot.world.area.def["id"])


func _exit(id: String, area_to: String) -> bool:
	check(await bot.use_id(id), "use " + id)
	return await bot.wait_area(area_to)


func _open_chest(id: String, rec: String, label: String) -> void:
	check(await bot.use_id(id), label + ": open " + id)
	await bot.wait_idle()
	check(_has_rec(rec), label + ": got " + rec)
	eq(GameState.data["event_ledger"]["applied_event_ids"].count("CHEST:%s:%s" % [_area_id(), id]), 1, label + ": chest once")


## Town eaves (rows 11 -> 8 above the square): two jumps.
func _eaves(rec: String, label: String) -> void:
	check(await bot.walk_to(bot.tile_x(40.5), 4.0), label + ": under the awning")
	await bot.jump_up()
	check(absf(bot.y() - 352.0) < 4.0, label + ": on the awning (y=%.0f)" % bot.y())
	check(await bot.walk_to(bot.tile_x(43.2), 3.0), label + ": awning edge")
	await bot.jump_up(1.0)
	check(absf(bot.y() - 256.0) < 4.0, label + ": on the eaves (y=%.0f)" % bot.y())
	await _open_chest("chest_eaves", rec, label)
	check(await bot.walk_to(bot.tile_x(51.5), 6.0), label + ": off the eaves")
	await bot._frames(40)


func _collect(cls: String) -> void:
	var w := cls == "WARRIOR"
	var label := cls.to_lower()
	eq(_area_id(), "town", label + ": the route save starts in town")
	for old in ["CHEST:forest:chest_collector", "CHEST:archive:chest_gallery"]:
		check(GameState.has_event(old), label + ": old chest already opened in this save: " + old)
	# 1. Town eaves: the missing active.
	await _eaves("REC_W_A03" if w else "REC_M_A04", label)
	# 2. Archive gallery: passive 2 (the ladder was set on this route).
	check(await bot.walk_to(bot.tile_x(58), 6.0), label + ": archive door")
	check(await _exit("to_archive", "archive"), label + ": in the archive")
	check(await bot.archive_climb_gallery(), label + ": up the gallery")
	await _open_chest("chest_stacks_gallery", "REC_W_P02" if w else "REC_M_P02", label)
	check(await bot.archive_leave_gallery(), label + ": down")
	check(await bot.walk_to(bot.tile_x(2), 6.0), label + ": archive exit")
	check(await _exit("to_town", "town"), label + ": back in town")
	# 3. Forest far bank: passive 1 (past the repaired bridge).
	check(await bot.walk_to(bot.tile_x(2), 6.0), label + ": forest road")
	check(await _exit("to_forest", "forest"), label + ": in the forest")
	check(not GameState.commit("T:FIELD_LOADOUT", [{"op": "set_loadout", "actives": _p()["loadout"], "location": "FOREST_ENTRANCE"}], "system", false),
		label + ": no loadout changes in the field")
	check(await bot.walk_to(bot.tile_x(76), 6.0, 4800), label + ": to the far bank")
	await _open_chest("chest_far_bank", "REC_W_P01" if w else "REC_M_P01", label)
	check(await bot.walk_to(bot.tile_x(2), 6.0, 4800), label + ": forest exit")
	check(await _exit("to_town", "town"), label + ": back in town")
	# 4. Tower scaffold (before the Boss): the ultimate, then walk home.
	check(await bot.walk_to(bot.tile_x(105), 6.0, 4800), label + ": tower road")
	check(await _exit("tower_road", "tower"), label + ": at the tower")
	await bot.wait_idle()
	for step in [[45.5, 352.0], [49.5, 256.0]]:
		check(await bot.walk_to(bot.tile_x(step[0]), 4.0), label + ": scaffold step")
		await bot.jump_up()
		check(absf(bot.y() - step[1]) < 4.0, label + ": up (y=%.0f)" % bot.y())
	await _open_chest("chest_scaffold", "REC_W_U01" if w else "REC_M_U01", label)
	check(not GameState.has_flag("BOSS_DEFEATED"), label + ": picked up before the Boss")
	check(await bot.walk_to(bot.tile_x(2), 6.0, 4800), label + ": tower exit")
	check(await _exit("to_town", "town"), label + ": back in town (the way home is open)")


## At the library desk: learn every record of the class, put the new active in slot 3.
func _learn_and_equip(cls: String, new_active: String) -> void:
	var label := cls.to_lower()
	check(await bot.use_id("skill_desk"), label + ": skill desk")
	check(_menu() != null and _menu().mode == "skills", label + ": the desk menu is open")
	var learned := await _learn_all()
	print("  [t07] %s learned via menu: %s" % [label, str(learned)])
	for rec in SkillRules.data()["records"].keys():
		var sid := SkillRules.record_skill(rec)
		if SkillRules.skill(sid)["class"] == cls and not ["W_A04", "M_A02"].has(sid):
			check(_p()["learned_skills"].has(sid), label + ": learned " + sid)
	# This route did forest + archive: the mine chest's record (W_A04 / M_A02,
	# an existing source) was not visited, so 2 starting + 6 records here.
	eq(_p()["learned_skills"].size(), 8, label + ": 2 starting + 6 records (no mine visit on this route)")
	check(await _put(2, new_active), label + ": menu: slot 3 -> " + new_active)
	await _close_menu()


func _load_text(text: String) -> void:
	GameState.new_game()
	Settings.values["gateway_url"] = "http://127.0.0.1:9"
	Settings.values["ai_enabled"] = false
	check(SaveManager.import_text(text)["ok"], "reload the save")
	bot = PlaythroughBot.new()
	add_child(bot)
	await bot.start_world()
	await bot.wait_idle()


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
