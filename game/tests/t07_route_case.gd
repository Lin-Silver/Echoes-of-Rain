extends "res://tests/skill_case.gd"
## Shared real-play steps of the T07 natural-route tests (Round 12 and 13):
## from the real-route saves, the new record chests, the library desk.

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


## At the library desk: learn every record of the class held, put
## `new_active` in slot 3. Without the mine route the mine record (W_A04 /
## M_A02, an existing source) is not held: 8 skills; with it: all 9.
func _learn_and_equip(cls: String, new_active: String, with_mine: bool = false) -> void:
	var label := cls.to_lower()
	check(await bot.use_id("skill_desk"), label + ": skill desk")
	check(_menu() != null and _menu().mode == "skills", label + ": the desk menu is open")
	var learned := await _learn_all()
	print("  [t07] %s learned via menu: %s" % [label, str(learned)])
	for rec in SkillRules.data()["records"].keys():
		var sid := SkillRules.record_skill(rec)
		if SkillRules.skill(sid)["class"] == cls and (with_mine or not ["W_A04", "M_A02"].has(sid)):
			check(_p()["learned_skills"].has(sid), label + ": learned " + sid)
	eq(_p()["learned_skills"].size(), 9 if with_mine else 8, label + (": all 9 skills of the class" if with_mine else ": 2 starting + 6 records (no mine visit on this route)"))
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


