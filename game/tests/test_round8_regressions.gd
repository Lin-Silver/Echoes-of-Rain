extends TestCase
## Regression tests for independent review R8-01..R8-04 (2bb635e). Each
## asserts the CORRECT behaviour. R8-05 (?qa_observe must equal 1) is a
## browser check in tools/web_boss_check.py.

var bot: PlaythroughBot


func _stop() -> void:
	if bot != null and is_instance_valid(bot.world):
		bot.world.queue_free()
	if bot != null:
		bot.queue_free()
	SaveManager.delete_all()
	await get_tree().process_frame


func _core(class_id: String) -> void:
	SaveManager.delete_all()
	GameState.new_game()
	Settings.values["gateway_url"] = "http://127.0.0.1:9"
	var ops: Array = [{"op": "set_flag", "key": "CLASS_2"}, {"op": "set_player", "key": "class_id", "value": class_id},
		{"op": "milestone", "id": "RESCUE_5"}, {"op": "set_flag", "key": "TOWER_MAINTENANCE_LOG"}]
	GameState.commit("SETUP", ops, "story", false)
	GameState.data["player"]["area"] = "tower_core"
	GameState.data["player"]["spawn_tag"] = "from_bay"
	bot = PlaythroughBot.new()
	add_child(bot)
	await bot.start_world()
	await bot.wait_idle()


func _safe(frames: int) -> void:
	for i in frames:
		if is_instance_valid(bot.world):
			bot.world.player.combat._hurt_iframes = 1.0
		await bot._frames(1)


## R8-01: the aura and the armour break expire on the Warden as on any enemy.
func test_r8_01_warden_effects_expire() -> void:
	await _core("MAGE")
	var b: WardenBoss = bot.world.boss
	bot.world.boss.activate()
	b.receive_hit(Hit.make(5.0, null, Vector2.ZERO, "fire"))
	b.apply_armor_break(0.5, 5.0)
	eq(b.aura, "fire", "fresh fire aura")
	b.receive_hit(Hit.make(5.0, null, Vector2.ZERO, "frost"))
	eq(b.last_reaction, "melt", "a reaction while the aura is fresh")
	b.receive_hit(Hit.make(5.0, null, Vector2.ZERO, "fire"))
	await _safe(60 * 7)
	eq(b.aura, "", "aura gone after its duration")
	check(b._armor_break == 0.0, "armour break gone after 5 s")
	b.receive_hit(Hit.make(5.0, null, Vector2.ZERO, "frost"))
	eq(b.last_reaction, "", "no reaction from an expired aura")
	await _stop()


## R8-02: a hit refused by the shield or a transition grants no reaction bonus.
func test_r8_02_refused_hit_has_no_stale_reaction() -> void:
	await _core("MAGE")
	var b: WardenBoss = bot.world.boss
	b.activate()
	var pc: PlayerCombat = bot.world.player.combat
	b.receive_hit(Hit.make(5.0, null, Vector2.ZERO, "fire"))
	pc._deliver(b, Hit.make(5.0, bot.world.player, Vector2.ZERO, "frost"))
	eq(b.last_reaction, "melt", "a valid reaction")
	var res := pc.resonance
	check(res >= 1, "the valid reaction gave resonance")
	b._set_stage("transition", 5.0)  # rule setup: a refused-hit window
	var hp := b.hp
	pc._deliver(b, Hit.make(5.0, bot.world.player, Vector2.ZERO, "fire"))
	eq(b.hp, hp, "refused hit: no damage")
	eq(b.last_reaction, "", "refused hit: no reaction reported")
	eq(pc.resonance, res, "refused hit: no resonance")
	await _stop()


## R8-03: queued fight captions are each shown; a fade never hides a newer one.
func test_r8_03_captions_queue_and_stay_readable() -> void:
	await _core("WARRIOR")
	var hud: Hud = bot.world.hud
	hud.show_caption("OLD", 0.1)
	await bot._frames(3)
	hud.show_caption("NEW", 4.0)
	await bot._frames(int(0.75 * 60))
	eq(hud.caption_text(), "NEW", "the newer caption is still visible after the old one's fade time")
	var b: WardenBoss = bot.world.boss
	b.activate()
	await bot._frames(2)
	var seen: Array = []
	b.receive_hit(Hit.make(5000.0, null))  # into the P2 transition: three fixed lines
	# Four 3.2 s captions queue behind NEW; the heavy blow's hitstop (R24,
	# 5 frames at near-zero speed) moves the last one to the edge of 14 s.
	for i in 60 * 15:
		var t := hud.caption_text()
		if t != "" and not seen.has(t):
			seen.append(t)
		bot.world.player.combat._hurt_iframes = 1.0
		await bot._frames(1)
	for k in ["C26-P2-01", "C26-P2-02", "C26-P2-03"]:
		var shown := false
		for t in seen:
			if t.contains(tr(k)):
				shown = true
		check(shown, "phase line actually shown: " + k)
	check(bot.world.player.control_enabled and not bot.world._busy, "control stays with the player")
	await _stop()


## R8-04: a save made mid-fight reloads at the final checkpoint; a victory save keeps its place.
func test_r8_04_mid_fight_save_reloads_at_final_checkpoint() -> void:
	await _core("WARRIOR")
	check(await bot.use_id("core_console", [0]), "fight started")
	check(bot.world.boss.fighting(), "fighting")
	bot.world.player.position.x = 462.0
	await bot._frames(2)
	check(SaveManager.save_game("manual"), "manual save mid-fight")
	eq(int(GameState.data["player"]["position"][0]), 462, "saved at x462")
	GameState.new_game()
	check(SaveManager.load_game()["ok"], "reload")
	await bot.start_world()
	await bot.wait_idle()
	check(absf(bot.world.player.position.x - bot.world.area.tile_x_pos(3.0)) < 2.0, "back at the final checkpoint (x112)")
	eq(bot.world.boss.stage, "dormant", "the Warden is reset")
	# A completed victory is not dragged back into a fight.
	GameState.commit("T:WIN", [{"op": "boss_victory"}], "story", false)
	bot.world.player.position.x = 600.0
	await bot._frames(2)
	check(SaveManager.save_game("after"), "save after victory")
	GameState.new_game()
	check(SaveManager.load_game()["ok"], "reload after victory")
	await bot.start_world()
	await bot.wait_idle()
	check(absf(bot.world.player.position.x - 600.0) < 2.0, "a victory save keeps its position")
	check(bot.world.boss == null, "no Warden after victory")
	await _stop()
