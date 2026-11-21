extends TestCase
## Real physics in the real town area: movement, jump arc, variable jump,
## coyote time, dodge i-frames; i18n and dialogue data integrity.

var area: GameArea
var player: Player


func _spawn(tile_x: int) -> void:
	area = GameArea.new()
	add_child(area)
	area.load_area("town")
	player = Player.new()
	area.add_child(player)
	player.input_override = {}
	player.position = Vector2(tile_x * 32 + 16, area.ground_y_at(tile_x * 32 + 16) - 1)
	await _frames(10)


func _cleanup() -> void:
	area.queue_free()
	await get_tree().process_frame


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func test_walk_and_floor() -> void:
	await _spawn(30)
	check(player.is_on_floor(), "spawned on floor")
	var x0 := player.position.x
	player.input_override = {"dir": 1.0}
	await _frames(60)
	var moved := player.position.x - x0
	check(moved > 170.0 and moved < 215.0, "~1s of running moves ~RUN_SPEED px (got %.1f)" % moved)
	eq(player.facing, 1)
	player.input_override = {"dir": 0.0}
	await _frames(20)
	check(absf(player.velocity.x) < 1.0, "friction stops the player")
	await _cleanup()


func test_full_and_short_jump() -> void:
	await _spawn(30)
	var y0 := player.position.y
	player.input_override = {"jump": true, "jump_held": true}
	var apex := y0
	for i in 60:
		await _frames(1)
		apex = minf(apex, player.position.y)
	var full := y0 - apex
	check(full > 95.0 and full < 125.0, "full jump ~112px (got %.1f)" % full)
	check(player.is_on_floor(), "landed")
	player.input_override = {"jump": true, "jump_held": true}
	await _frames(4)
	player.input_override["jump_held"] = false
	apex = player.position.y
	for i in 50:
		await _frames(1)
		apex = minf(apex, player.position.y)
	var short := y0 - apex
	check(short < full * 0.6, "releasing early gives a lower jump (%.1f vs %.1f)" % [short, full])
	await _cleanup()


func test_coyote_time_allows_late_jump() -> void:
	# Mine-head edge (R23): street (row 14) to tile 85, first step down (row 15) at 86.
	await _spawn(85)
	check(player.is_on_floor(), "on step")
	player.input_override = {"dir": 1.0}
	var left_floor := false
	for i in 120:
		await _frames(1)
		if not player.is_on_floor():
			left_floor = true
			break
	check(left_floor, "walked off the step")
	await _frames(2)  # ~0.033s after leaving the ledge, within 0.10s coyote time
	player.input_override = {"dir": 1.0, "jump": true, "jump_held": true}
	await _frames(1)
	check(player.velocity.y < -400.0, "coyote jump accepted (vy=%.1f)" % player.velocity.y)
	await _cleanup()


func test_dodge_iframes_are_fixed_duration() -> void:
	await _spawn(30)
	player.input_override = {"dodge": true}
	await _frames(1)
	var inv_frames := 0
	for i in 30:
		if player.invulnerable:
			inv_frames += 1
		await _frames(1)
	check(inv_frames >= 8 and inv_frames <= 10, "~0.15s of i-frames at 60Hz (got %d frames)" % inv_frames)
	await _cleanup()


func test_npc_spawns_follow_state_and_ground() -> void:
	GameState.new_game()
	await _spawn(30)
	area.spawn_npcs()
	check(area.npcs.has("NPC_LING") and area.npcs.has("NPC_QI"), "Ling and Qi present")
	check(not area.npcs.has("NPC_CHE"), "A-Che is not in town before rescue")
	var ling: Npc = area.npcs["NPC_LING"]
	eq(ling.position.x, area.location_x("NPC_LING", "TOWN_NOTICE_BOARD"))
	await _cleanup()


func test_localization_both_locales() -> void:
	var missing: Array = []
	for id in Loc.lines.keys():
		var l: Dictionary = Loc.lines[id]
		if String(l.get("en", "")) == "" or String(l.get("zh_CN", "")) == "":
			missing.append(id)
	eq(missing, [], "every dialogue line has en and zh_CN")
	TranslationServer.set_locale("en")
	eq(tr("MENU_NEW_GAME"), "New Game")
	eq(tr("C02-03"), "A-Che. Two days ago he said he was going to check the old bell tower, and he never came back.")
	TranslationServer.set_locale("zh_CN")
	eq(tr("MENU_NEW_GAME"), "新游戏")
	eq(tr("C02-03"), "阿澈。两天前说要检查旧钟塔，之后再也没回来。")
	TranslationServer.set_locale("en")


func test_sequences_reference_existing_lines() -> void:
	var bad: Array = []
	var check_steps := func(steps: Array, rec: Callable) -> void:
		for s in steps:
			if s.has("say") and not Loc.has_line(s["say"]):
				bad.append(s["say"])
			if s.has("choice"):
				for o in s["choice"]:
					if tr(o["label"]) == o["label"] and not Loc.has_line(o["label"]):
						bad.append(o["label"])
					rec.call(o.get("steps", []), rec)
	for sid in Loc.sequences.keys():
		check_steps.call(Loc.sequences[sid]["steps"], check_steps)
	eq(bad, [], "all referenced lines exist")


func test_scripted_sequences_commit_once() -> void:
	GameState.new_game()
	var box := DialogueBox.new()
	add_child(box)
	# Drive the runner by auto-advancing every line and picking option 0.
	var adv := func() -> void:
		while box.active:
			await get_tree().process_frame
			if box._mode == "line":
				box._advance.emit()
			elif box._mode == "choice":
				box._choice_made.emit(0)
	box.play("C01_NOTICE")
	await adv.call()
	box.play("C02")
	await adv.call()
	check(GameState.has_flag("MEET_LING"), "C02 committed MEET_LING")
	check(GameState.has_flag("PROMISED_LING_HELP"), "chose option A1 -> promise recorded")
	check(GameState.npc("NPC_LING")["met"], "Ling met")
	eq(GameState.npc("NPC_LING")["location_id"], "TOWN_LIBRARY", "Ling heads to the library")
	var rev := GameState.story_revision()
	box.play("C02")
	await adv.call()
	eq(GameState.story_revision(), rev, "replaying C02 commits nothing new")
	box.play("C03")
	await adv.call()
	check(GameState.has_flag("QUEST_INVESTIGATIONS_OPEN"), "C03 opened investigations")
	eq(GameState.npc("NPC_QI")["received_claims"][0]["sender"], "NPC_LING", "Qi records Ling's testimony with source")
	box.queue_free()
