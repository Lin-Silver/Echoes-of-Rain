extends "res://tests/skill_case.gd"
## T15 in the real forest: the new commons sit on the forest path, the elite
## in an optional clearing past the last contact. Starting from the natural
## warrior/mage route saves (town; forest and archive already done; no rule
## setup), with only real play. Entering, the way back, a death and retry,
## the one-time defeat and its reward. The fighter is the shared
## warning-reading helper (scripted input, not a human).

const EnemyFighter := preload("res://tests/enemy_fighter.gd")


func _enemy_by(kind: String) -> Enemy:
	for e in bot.world.area.enemies:
		if is_instance_valid(e) and e.enemy_id == kind and e.state != "dead":
			return e
	return null


func _forest(fixture: String) -> void:
	await _load_fixture(fixture)
	check(await bot.walk_to(bot.tile_x(2), 6.0), "forest road")
	check(await bot.use_id("to_forest"), "to the forest")
	check(await bot.wait_area("forest"), "in the forest")
	for k in ["MOSS_SHELL", "THORN_VINE", "FOREST_ROOTBINDER"]:
		check(_enemy_by(k) != null, k + " placed in the forest")


func _clearing(label: String) -> Enemy:
	check(await bot.walk_to(bot.tile_x(119), 6.0, 6000), label + ": to the last contact (mainline end)")
	var r := _enemy_by("FOREST_ROOTBINDER")
	await bot._frames(60)
	check(r != null and r.state == "idle", label + ": the elite does not come out to the path (state %s)" % (r.state if r else "none"))
	check(absf(r.position.x - bot.player().position.x) > r.aggro_range, label + ": out of its reach at the contact")
	return r


## Plain walking (no auto-fight): toward x until there or `frames` pass.
func _walk_plain(x: float, frames: int = 900) -> void:
	for i in frames:
		var dx := x - bot.player().position.x
		if absf(dx) < 8.0:
			break
		bot.player().input_override = {"dir": signf(dx)}
		await bot._frames(1)
	bot.player().input_override = {}


func _defeat(r: Enemy, label: String) -> void:
	await _walk_plain(r.position.x - 210.0)
	r.target = bot.player()
	check(await EnemyFighter.fight(bot.player(), r, 180.0), label + ": the elite is beaten")
	bot.player().input_override = {}
	bot.player().combat.input_override = null
	await bot._frames(30)
	check(GameState.has_flag("F_ROOTBINDER_CLEARED"), label + ": it stays defeated")
	check(GameState.has_event("LOOT:forest:rootbinder:1"), label + ": its reward (one roll, seeded)")


func test_forest_path_retry_reward_and_way_back() -> void:
	await _forest(W_FIX_PATH)
	var r := await _clearing("warrior")
	# A death in the clearing: back to the checkpoint, the elite goes home.
	var hp_before := r.hp
	r.target = bot.player()
	bot.player().combat.hp = 1  # rule setup for the death check: almost dead
	var cp := String(GameState.data["world"].get("last_respawn", ""))
	await _walk_plain(r.position.x - 120.0)
	var died := false
	for i in 900:
		if bot.player().position.x < bot.tile_x(20) or bot._reloading or bot.world.area.def["id"] != "forest":
			died = true
			break
		await bot._frames(1)
	check(died, "died in the clearing and respawned (checkpoint %s)" % cp)
	await bot._frames(30)
	eq(bot.world.area.def["id"], "forest", "same area")
	check(not GameState.has_flag("F_ROOTBINDER_CLEARED"), "not cleared by dying")
	# Re-entering the forest gives a fresh elite (full HP).
	check(await bot.walk_to(bot.tile_x(2), 6.0, 6000), "back to the exit")
	check(await bot.use_id("to_town"), "out")
	check(await bot.wait_area("town"), "town (the way back)")
	check(await bot.walk_to(bot.tile_x(2), 6.0), "forest road")
	check(await bot.use_id("to_forest"), "in again")
	check(await bot.wait_area("forest"), "forest")
	r = await _clearing("retry")
	eq(r.hp, r.max_hp, "full HP after re-entering (was %d)" % hp_before)
	await _defeat(r, "warrior")
	# Out and back in: it does not return.
	check(await bot.walk_to(bot.tile_x(2), 6.0, 6000), "to the exit")
	check(await bot.use_id("to_town"), "out")
	check(await bot.wait_area("town"), "town")
	check(await bot.walk_to(bot.tile_x(2), 6.0), "forest road")
	check(await bot.use_id("to_forest"), "in")
	check(await bot.wait_area("forest"), "forest")
	check(_enemy_by("FOREST_ROOTBINDER") == null, "the cleared elite is gone")
	await _stop()


func test_mage_clears_the_forest_with_the_chapter_kit() -> void:
	await _forest(M_FIX_PATH)
	var r := await _clearing("mage")
	await _defeat(r, "mage")
	check(_p()["learned_skills"].size() == 2, "only the two starting actives were used")
	await _stop()


const W_FIX_PATH := "res://tests/fixtures/save_route_forest_archive_warrior_2a08635.json"
const M_FIX_PATH := "res://tests/fixtures/save_route_forest_archive_mage_2a08635.json"
