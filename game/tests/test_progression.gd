extends TestCase
## Skills, equipment, loot and death rules (decisions 22-28).

func test_item_generation_is_deterministic_and_quality_bound() -> void:
	var a := ItemRules.generate("EQ_HOOD_OILCLOTH", "fine", "seed-1")
	var b := ItemRules.generate("EQ_HOOD_OILCLOTH", "fine", "seed-1")
	eq(a, b, "same seed -> identical item (replay-safe)")
	eq(a["affixes"].size(), 2, "fine = 2 affixes")
	eq(ItemRules.generate("EQ_CHARM_BELL", "unique", "s")["affixes"].size(), 4, "unique = 4 affixes")
	eq(ItemRules.generate("EQ_CHARM_BELL", "common", "s")["affixes"].size(), 1, "common = 1 affix")
	var c := ItemRules.generate("EQ_HOOD_OILCLOTH", "fine", "seed-2")
	check(c["uid"] != a["uid"], "different seed -> different instance")
	for af in a["affixes"]:
		check(ItemRules.pool_for("EQ_HOOD_OILCLOTH").has(af["stat"]), "affix from the slot's pool")
	for i in 40:
		for af in ItemRules.generate("EQ_BOOK_DRIFTLEAF", "rare", "book%d" % i)["affixes"]:
			check(af["stat"] != "atk", "spellbooks never roll physical attack")
		for af in ItemRules.generate("EQ_SWORD_RAINEDGE", "rare", "sword%d" % i)["affixes"]:
			check(af["stat"] != "elem_atk", "swords never roll elemental attack")
	var keys := JSON.stringify([ItemRules.data()["bases"].keys(), ItemRules.data()["affix_ranges"].keys(), ItemRules.data()["slots"]]).to_lower()
	check(not keys.contains("rune") and not keys.contains("socket"), "no rune items, stats or slots in chapter 1")


func test_upgrade_never_rerolls_and_unlocks_at_levels() -> void:
	var it := ItemRules.generate("EQ_BOOTS_MOSS", "common", "boots")
	var before: Array = it["affixes"].duplicate(true)
	var lv1 := ItemRules.upgraded(it)
	eq(lv1["affixes"].size(), 1)
	eq(lv1["affixes"][0]["stat"], before[0]["stat"], "same stat kept")
	check(int(lv1["affixes"][0]["value"]) > int(before[0]["value"]), "value grew")
	var lv2 := ItemRules.upgraded(lv1)
	eq(lv2["affixes"].size(), 2, "level 2 unlocks a new affix (cap 2 for common)")
	eq(lv2["affixes"][0]["stat"], before[0]["stat"], "original affix still first and unchanged in kind")
	var lv4 := ItemRules.upgraded(ItemRules.upgraded(lv2))
	eq(lv4["affixes"].size(), 2, "common capped at 2 affixes")
	var lv5 := ItemRules.upgraded(lv4)
	eq(ItemRules.upgrade_cost(lv5), {}, "max level 5")


func test_loot_is_seeded_by_event() -> void:
	eq(ItemRules.roll_loot("RAIN_WOLF", "LOOT:forest:wolf_1:1"), ItemRules.roll_loot("RAIN_WOLF", "LOOT:forest:wolf_1:1"))
	var any_equipment := false
	for i in 60:
		if not ItemRules.roll_loot("RAIN_WOLF", "LOOT:x:%d" % i)["equipment"].is_empty():
			any_equipment = true
	check(any_equipment, "wolves can drop equipment")


func test_equip_rules() -> void:
	GameState.new_game()
	GameState.commit("C", [{"op": "set_player", "key": "class_id", "value": "WARRIOR"},
		{"op": "grant_generated", "base": "EQ_BOOK_NOVICE", "quality": "common", "seed": "b"},
		{"op": "grant_generated", "base": "EQ_SWORD_GUARD", "quality": "common", "seed": "s", "equip": "weapon"}], "story", false)
	var book: Dictionary = GameState.data["player"]["items"][0]
	check(not GameState.commit("E1", [{"op": "equip", "slot": "weapon", "uid": book["uid"]}], "system", false), "warrior cannot equip a spellbook")
	check(not GameState.commit("E2", [{"op": "equip", "slot": "head", "uid": GameState.data["player"]["items"][1]["uid"]}], "system", false), "sword not in head slot")
	var st := ItemRules.equipment_stats(GameState.data["player"])
	check(int(st["atk"]) >= 4, "sword base attack counted")


func test_loadout_only_at_library_and_max_three() -> void:
	GameState.new_game()
	GameState.commit("C", [{"op": "set_player", "key": "class_id", "value": "MAGE"},
		{"op": "learn_skill", "skill": "M_A01"}, {"op": "learn_skill", "skill": "M_A03"}, {"op": "learn_skill", "skill": "M_A05"},
		{"op": "learn_skill", "skill": "M_A06"}], "story", false)
	check(not GameState.commit("L1", [{"op": "set_loadout", "actives": ["M_A01"], "location": "FOREST_ENTRANCE"}], "system", false), "not in the field")
	check(not GameState.commit("L2", [{"op": "set_loadout", "actives": ["M_A01", "M_A03", "M_A05", "M_A06"], "location": "TOWN_LIBRARY"}], "system", false), "max 3 actives")
	check(not GameState.commit("L3", [{"op": "set_loadout", "actives": ["M_A02"], "location": "TOWN_LIBRARY"}], "system", false), "not learned")
	check(not GameState.commit("L4", [{"op": "learn_skill", "skill": "W_A01"}], "system", false), "no cross-class skills")
	check(GameState.commit("L5", [{"op": "set_loadout", "actives": ["M_A05", "M_A01", "M_A03"], "location": "TOWN_LIBRARY"}], "system", false), "valid at library")
	eq(GameState.data["player"]["loadout"], ["M_A05", "M_A01", "M_A03"])
	eq(SkillRules.data()["skills"].keys().filter(func(k: String) -> bool: return SkillRules.skill(k)["slot"] == "active").size(), 12, "6 actives x 2 classes")


func test_death_drop_and_recovery() -> void:
	GameState.new_game()
	GameState.commit("C", [{"op": "currency", "amount": 100}], "system", false)
	check(GameState.commit("D1", [{"op": "drop_currency", "amount": 15, "area": "forest", "x": 100, "y": 400}], "system", false), "drop")
	eq(GameState.data["player"]["currency"], 85)
	check(GameState.commit("D2", [{"op": "drop_currency", "amount": 12, "area": "forest", "x": 300, "y": 400}], "system", false), "second death")
	eq(GameState.data["world"]["dropped_currency"]["amount"], 12, "only the latest drop is recoverable")
	check(GameState.commit("R1", [{"op": "recover_currency"}], "system", false), "recover")
	eq(GameState.data["player"]["currency"], 85)
	check(not GameState.commit("R2", [{"op": "recover_currency"}], "system", false), "cannot recover twice")


func test_skills_in_physics() -> void:
	GameState.new_game()
	GameState.commit("C", [{"op": "set_player", "key": "class_id", "value": "WARRIOR"},
		{"op": "learn_skill", "skill": "W_A01"}, {"op": "learn_skill", "skill": "W_A06"},
		{"op": "init_loadout", "actives": ["W_A01", "W_A06"]}], "story", false)
	var area := GameArea.new()
	add_child(area)
	area.load_area("town")
	var p := Player.new()
	area.add_child(p)
	p.input_override = {}
	p.position = Vector2(30 * 32 + 16, area.ground_y_at(30 * 32 + 16) - 1)
	var dummy := EnemyTypes.create("TRAINING_DUMMY")
	dummy.position = Vector2(p.position.x + 90, area.ground_y_at(p.position.x + 90))
	area.add_child(dummy)
	for i in 5:
		await get_tree().physics_frame
	var hits: Array = []
	dummy.damaged.connect(func(a: int, _r: String) -> void: hits.append(a))
	eq(p.combat.try_skill("W_A06", false), "needs_dodge", "pursuit requires a recent dodge")
	eq(p.combat.try_skill("W_A01", false), "", "dash strike fires")
	await get_tree().physics_frame
	eq(hits, [14], "dash strike hit the dummy")
	eq(p.combat.try_skill("W_A01", false), "cooldown", "cooldown applies")
	for i in 15:
		await get_tree().physics_frame  # let the dash finish
	p.input_override = {"dodge": true}
	await get_tree().physics_frame
	await get_tree().physics_frame
	eq(p.combat.try_skill("W_A06", false), "", "pursuit available right after dodge")
	area.queue_free()
	await get_tree().process_frame


func test_mage_reaction_builds_resonance() -> void:
	GameState.new_game()
	GameState.commit("C", [{"op": "set_player", "key": "class_id", "value": "MAGE"},
		{"op": "learn_skill", "skill": "M_A01"}, {"op": "learn_skill", "skill": "M_A03"},
		{"op": "init_loadout", "actives": ["M_A01", "M_A03"]}], "story", false)
	var area := GameArea.new()
	add_child(area)
	area.load_area("town")
	var p := Player.new()
	area.add_child(p)
	p.input_override = {}
	p.position = Vector2(30 * 32 + 16, area.ground_y_at(30 * 32 + 16) - 1)
	var dummy := EnemyTypes.create("TRAINING_DUMMY")
	dummy.position = Vector2(p.position.x + 40, area.ground_y_at(p.position.x + 40))
	area.add_child(dummy)
	for i in 5:
		await get_tree().physics_frame
	var reactions: Array = []
	dummy.damaged.connect(func(_a: int, r: String) -> void: reactions.append(r))
	eq(p.combat.try_skill("M_A01", false), "", "flame bolt")
	for i in 12:
		await get_tree().physics_frame
	eq(dummy.aura, "fire", "fire aura applied")
	eq(p.combat.try_skill("M_A03", false), "", "frost ring")
	await get_tree().physics_frame
	check(reactions.has("melt"), "fire + frost = melt: " + str(reactions))
	eq(p.combat.resonance, 2, "+1 alternating element, +1 reaction")
	area.queue_free()
	await get_tree().process_frame
