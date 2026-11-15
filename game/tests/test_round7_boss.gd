extends TestCase
## C25-C26: the Warden. Both classes win a real fight (scripted bot reading
## the warnings), the three phases cannot be skipped, a defeat retries from
## the final checkpoint without the long entrance, the exit is sealed during
## the fight, and victory commits BOSS_DEFEATED + FAST_TRAVEL_UNLOCKED once and
## atomically. Travel then works only between registered fixed nodes.

var bot: PlaythroughBot
var _seen: Array = []


func _stop() -> void:
	if bot != null and is_instance_valid(bot.world):
		bot.world.queue_free()
	if bot != null:
		bot.queue_free()
	SaveManager.delete_all()
	await get_tree().process_frame


## After the rescue, standing in the core chamber (rule setup, labelled).
func _core_state(class_id: String) -> void:
	SaveManager.delete_all()
	GameState.new_game()
	Settings.values["gateway_url"] = "http://127.0.0.1:9"
	var ops: Array = []
	for f in ["MEET_LING", "ARRIVAL_NOTICE_SEEN", "C01_STALL_SEEN", "QUEST_INVESTIGATIONS_OPEN", "CLASS_2", "FIRST_BELL_ANOMALY",
			"C20_LINKED", "TOWER_ACCESS_READY", "TOWER_FORECOURT_REACHED", "TOWER_INNER_PATH_FOUND", "C22_STAIR_OPEN",
			"C23_STARTED", "RESCUE_DOOR_OPEN", "ARCHE_ALIVE_CONFIRMED", "S04_FALLBACK_OFFERED"]:
		ops.append({"op": "set_flag", "key": f})
	ops.append({"op": "milestone", "id": "RESCUE_5"})
	check(GameState.commit("SETUP", ops, "story", false), "setup")
	# The real C04 choice: starter weapon, coat and two skills (minimal kit).
	var c04 := _c04_ops(Loc.sequences["C04_PICK"]["steps"], class_id)
	check(not c04.is_empty(), "found the C04 ops for " + class_id)
	check(GameState.commit("C04:CLASS_CHOSEN", c04, "story", false), "class " + class_id)
	for e in ["E_F", "E_S", "E_T"]:
		GameState.commit("TEST:" + e, [{"op": "add_evidence", "id": e, "source": "test setup"}], "story", false)
	GameState.data["player"]["area"] = "tower_core"
	GameState.data["player"]["position"] = []
	GameState.data["player"]["spawn_tag"] = "from_bay"
	bot = PlaythroughBot.new()
	bot.shot_cb = func(n: String) -> void: _seen.append(n)
	add_child(bot)
	await bot.start_world()
	await bot.wait_idle()


func _c04_ops(steps: Array, class_id: String) -> Array:
	for st in steps:
		if st.has("commit") and st["commit"]["event"] == "C04:CLASS_CHOSEN":
			for op in st["commit"]["ops"]:
				if op.get("op") == "set_player" and op.get("value") == class_id:
					return st["commit"]["ops"]
		for k in ["steps"]:
			if st.has(k):
				var r := _c04_ops(st[k], class_id)
				if not r.is_empty():
					return r
		if st.has("choice"):
			for c in st["choice"]:
				var r := _c04_ops(c.get("steps", []), class_id)
				if not r.is_empty():
					return r
	return []


func _warden() -> WardenBoss:
	return bot.world.boss


func _start_fight() -> void:
	_seen.clear()
	bot.shot_lines = {"C25-01": "long_entrance", "C25-X-RETRY": "retry", "C25-06": "title"}
	check(await bot.use_id("core_console", [0]), "core console")
	check(_warden() != null and _warden().fighting(), "the fight started from the console")


func _win(class_id: String) -> void:
	await _core_state(class_id)
	check(_warden() != null and _warden().stage == "dormant", "the Warden waits until the console is used")
	check(not GameState.has_flag("BOSS_ENCOUNTER_STARTED"), "nothing committed on entering")
	var phases: Array = []
	_warden().phase_changed.connect(func(p: int) -> void: phases.append(p))
	await _start_fight()
	check(_seen.has("long_entrance") and _seen.has("title"), "C25 played in full the first time")
	check(GameState.has_flag("BOSS_ENCOUNTER_STARTED") and not GameState.has_flag("BOSS_DEFEATED"), "encounter started, no victory flag")
	check(await bot.use_id("to_bay"), "try the exit mid-fight")
	eq(String(bot.world.area.def["id"]), "tower_core", "the exit is sealed during the fight")
	var won: bool = await bot.fight_warden(_warden())
	check(won, class_id + " defeats the Warden")
	await bot.wait_idle()
	eq(phases, [0, 1, 2], "all three phases were fought in order")
	var w: Dictionary = GameState.data["world"]
	check(bool(w["boss_defeated"]) and bool(w["fast_travel_unlocked"]), "boss_defeated + fast_travel_unlocked")
	check(GameState.has_flag("BOSS_DEFEATED") and GameState.has_flag("WARDEN_6"), "BOSS_DEFEATED / WARDEN_6")
	eq(GameState.data["event_ledger"]["applied_event_ids"].count("C26:WARDEN_DEFEATED"), 1, "victory committed once")
	var log: Array = GameState.data["event_ledger"]["event_log"].filter(func(e: Dictionary) -> bool: return e["event_id"] == "C26:WARDEN_DEFEATED")
	check(log.size() == 1 and log[0]["ops"].has("boss_victory"), "both flags in one transaction")
	var d := SaveCodec.decode(FileAccess.open(SaveManager.main_path, FileAccess.READ).get_as_text())
	check(d["ok"] and bool(d["state"]["world"]["boss_defeated"]) and bool(d["state"]["world"]["fast_travel_unlocked"]), "victory saved")
	check(not GameState.commit("C26:WARDEN_DEFEATED", [{"op": "boss_victory"}], "story", false), "victory cannot be committed twice")
	await bot.start_world()  # reload the chamber
	await bot.wait_idle()
	check(bot.world.boss == null, "the Warden does not return after victory")
	check(await bot.use_id("core_console", [3]), "console after victory: C27 menu, leave")
	check(not GameState.has_flag("RESOLUTION_7") and load("res://scenes/world/world.gd").current_plan() == "", "leaving the menu chose nothing")
	await _stop()


func test_warrior_defeats_the_warden() -> void:
	await _win("WARRIOR")


func test_mage_defeats_the_warden() -> void:
	await _win("MAGE")


## Rule test of the HP gates only: the idle player is kept out of harm's way
## (hurt i-frames refreshed) so the waiting does not end the fight.
func _wait_safe(frames: int) -> void:
	for i in frames:
		bot.world.player.combat._hurt_iframes = 1.0
		await bot._frames(1)


func test_phases_cannot_be_skipped_and_p3_core_gates_damage() -> void:
	await _core_state("WARRIOR")
	await _start_fight()
	var b := _warden()
	var huge := Hit.make(5000.0, null)
	b.receive_hit(huge)
	eq(b.hp, 600, "a huge hit stops at the P1 threshold")
	eq(b.stage, "transition", "phase change plays out")
	eq(b.receive_hit(huge), 0, "no damage during the transition")
	await _wait_safe(int(WardenBoss.TRANSITION * 60.0) + 10)
	eq(b.phase, 1, "phase 2")
	b.receive_hit(huge)
	eq(b.hp, 300, "stops at the P2 threshold")
	await _wait_safe(int(WardenBoss.TRANSITION * 60.0) + 10)
	eq(b.phase, 2, "phase 3")
	check(not b.exposed, "core shielded at the start of P3")
	eq(b.receive_hit(Hit.make(50.0, null)), 0, "P3: no damage while the core is shielded")
	for i in 60 * 30:
		if b.exposed:
			break
		await _wait_safe(1)
	check(b.exposed, "the core opens after a P3 cycle")
	check(b.receive_hit(Hit.make(50.0, null)) > 0, "damage while exposed")
	check(not GameState.has_flag("BOSS_DEFEATED"), "no victory without HP zero")
	await _stop()


func test_defeat_retries_from_the_final_checkpoint() -> void:
	await _core_state("MAGE")
	await _start_fight()
	var coins := int(GameState.data["player"]["currency"])
	var b := _warden()
	b.receive_hit(Hit.make(5000.0, null))  # into phase 2, to prove the reset
	bot.world.player.combat.receive_hit(Hit.make(9999.0, null))
	check(await bot.wait_area("tower_core"), "reloaded at the final checkpoint")
	await bot.wait_idle()
	eq(GameState.data["world"]["last_respawn"], "CP_TOWER_CORE", "final checkpoint")
	check(bot.world.boss != null and bot.world.boss.stage == "dormant" and bot.world.boss.hp == WardenBoss.MAX_HP, "the Warden is reset")
	check(not GameState.has_flag("BOSS_DEFEATED") and not bool(GameState.data["world"]["fast_travel_unlocked"]), "no victory, travel locked")
	check(int(GameState.data["player"]["currency"]) <= coins, "the usual death rule applied")
	await _start_fight()
	check(_seen.has("retry") and not _seen.has("long_entrance"), "retry skips the long entrance")
	check(_seen.has("title"), "the title card still shows")
	await _stop()


func test_travel_only_between_registered_nodes_after_the_warden() -> void:
	GameState.new_game()
	var w: Dictionary = GameState.data["world"]
	for id in ["FT_TOWN_GATE", "FT_TOWER_FORECOURT", "FT_ARCHIVE_ENTRANCE", "FT_TOWER_INNER"]:
		GameState.commit("T:" + id, [{"op": "activate_node", "id": id, "kind": "travel"}], "story", false)
	var World := load("res://scenes/world/world.gd")
	eq(World.travel_destinations("FT_TOWER_FORECOURT"), [], "nothing before the Boss")
	GameState.commit("T:WIN", [{"op": "boss_victory"}], "story", false)
	eq(World.travel_destinations("FT_TOWER_FORECOURT"), ["FT_TOWN_GATE"], "only registered fixed nodes (no checkpoints, no unregistered nodes)")
	eq(World.travel_destinations("FT_MINE_CAMP"), [], "cannot start from a node never registered")
	eq(World.travel_destinations("FT_TOWER_INNER"), [], "a checkpoint is not a travel node")
	var s := GameState.data.duplicate(true)
	s["world"]["boss_defeated"] = false
	eq(SaveCodec.decode(SaveCodec.encode(s))["error"], "fast_travel_without_boss", "a save cannot unlock travel without the Boss")


func test_travel_pillar_moves_between_nodes_after_victory() -> void:
	await _core_state("WARRIOR")
	for id in ["FT_TOWN_GATE", "FT_TOWER_FORECOURT"]:
		GameState.commit("T:" + id, [{"op": "activate_node", "id": id, "kind": "travel"}], "story", false)
	GameState.data["player"]["area"] = "tower"
	GameState.data["player"]["spawn_tag"] = "from_town"
	await bot.start_world()
	await bot.wait_idle()
	check(await bot.use_id("travel_anchor"), "forecourt pillar before victory")
	eq(String(bot.world.area.def["id"]), "tower", "sealed before the Boss")
	GameState.commit("T:WIN", [{"op": "boss_victory"}], "story", false)
	check(await bot.use_id("travel_anchor", [0]), "pillar after victory: pick the town gate")
	check(await bot.wait_area("town"), "travelled to the town gate node")
	check(absf(bot.world.player.position.x - bot.world.area.tile_x_pos(6.0)) < 4.0, "arrived at the node pillar")
	check(await bot.use_id("travel_node", [1]), "town pillar: stay")
	eq(String(bot.world.area.def["id"]), "town", "choosing to stay stays")
	await _stop()


## Every walkable floor tile is inside the Warden's reach: no safe corner.
func test_arena_covers_the_whole_floor() -> void:
	await _core_state("WARRIOR")
	var row: String = bot.world.area.rows[13]
	var first := row.find(".")
	var last := row.rfind(".")
	var b := _warden()
	check(b.arena_left <= first * 32.0 and b.arena_right >= (last + 1) * 32.0,
		"arena %.0f-%.0f covers the floor %d-%d" % [b.arena_left, b.arena_right, first * 32, (last + 1) * 32])
	await _stop()


## Victory with a failing first write: nothing advances until the retry
## succeeds; a repeated defeat callback commits nothing (rewards once).
func test_victory_save_failure_retry_and_duplicate_callback() -> void:
	await _core_state("MAGE")
	await _start_fight()
	var b := _warden()
	var coins := int(GameState.data["player"]["currency"])
	b.phase = 2  # rule setup: last phase, then real damage to zero while exposed
	b.hp = 10
	b.exposed = true
	SaveManager.fail_next = "write"
	_seen.clear()
	bot.shot_lines = {"SAVE-X-FAILED": "save_failed", "C26-P3-03": "victory_scene"}
	bot.choices = [0]  # "retry saving"
	b.receive_hit(Hit.make(500.0, null))
	await bot.wait_idle()
	check(GameState.has_flag("BOSS_DEFEATED"), "victory committed")
	check(_seen.has("save_failed"), "the failed write was reported to the player")
	check(_seen.find("save_failed") < _seen.find("victory_scene"), "the victory scene came only after the retry saved")
	var d := SaveCodec.decode(FileAccess.open(SaveManager.main_path, FileAccess.READ).get_as_text())
	check(d["ok"] and bool(d["state"]["world"]["boss_defeated"]), "the retry wrote the victory to the slot")
	eq(int(GameState.data["player"]["currency"]), coins + 200, "victory coins once")
	eq(int(GameState.data["player"]["inventory"].get("MAT_ECHO_SHARD", 0)) >= 3, true, "victory shards")
	bot.world._boss_victory(b)  # a duplicate callback
	await bot._frames(5)
	eq(int(GameState.data["player"]["currency"]), coins + 200, "duplicate callback: no second reward")
	eq(GameState.data["event_ledger"]["applied_event_ids"].count("C26:WARDEN_DEFEATED"), 1, "one victory event")
	await _stop()


## No control-locking scene while the Warden attacks: messages become captions.
func test_messages_during_the_fight_do_not_lock_control() -> void:
	await _core_state("WARRIOR")
	await _start_fight()
	bot.world._h_exit({"id": "to_bay", "lock_in_boss": true, "target_area": "tower_inner", "target_spawn": "from_core"})
	bot.world._h_core_console({})
	await bot._frames(3)
	check(not bot.world._busy and not bot.world.dialogue.active, "no dialogue box during the fight")
	check(bot.world.player.control_enabled, "the player keeps control")
	check(bot.world.hud.caption_text() != "", "the message is shown as a caption")
	eq(String(bot.world.area.def["id"]), "tower_core", "still sealed in")
	await _stop()


## Respawn checkpoints never register travel nodes; reaching a pillar does.
func test_checkpoints_are_not_travel_nodes() -> void:
	GameState.new_game()
	Settings.values["gateway_url"] = "http://127.0.0.1:9"
	GameState.commit("SETUP", [{"op": "set_flag", "key": "MEET_LING"}, {"op": "set_flag", "key": "ARRIVAL_NOTICE_SEEN"},
		{"op": "set_flag", "key": "C01_STALL_SEEN"}], "story", false)
	GameState.data["player"]["spawn_tag"] = "x:48"
	bot = PlaythroughBot.new()
	add_child(bot)
	await bot.start_world()
	await bot.wait_idle()
	check(await bot.walk_to(bot.tile_x(4)), "onto the town checkpoint")
	await bot._frames(10)
	eq(GameState.data["world"]["last_respawn"], "CP_TOWN_GATE", "respawn point recorded")
	check(not GameState.data["world"]["activated_fast_travel"].has("FT_TOWN_GATE"), "the checkpoint did not register a travel node")
	check(await bot.walk_to(bot.tile_x(6)), "to the node pillar")
	await bot._frames(10)
	check(GameState.data["world"]["activated_fast_travel"].has("FT_TOWN_GATE"), "reaching the pillar registers the node")
	await _stop()


## R7-01: the receiver lamp follows the timing records in real seconds
## (beats 5/6/7/9/10 s, period 20 s) and a replay replaces the running one.
func test_receiver_lamp_matches_the_timing_records() -> void:
	var W := load("res://scenes/world/world.gd")
	eq(W.C22_SIGNAL["beats"], [5.0, 6.0, 7.0, 9.0, 10.0], "beats from timing record B")
	eq(W.C22_SIGNAL["period"], 20.0, "repeats every 20 s, as the caption says")
	eq(W.C22_MAIN_BEAT["period"], 12.0, "main bell every 12 s (record A)")
	SaveManager.delete_all()
	GameState.new_game()
	GameState.data["player"]["area"] = "tower_inner"
	GameState.data["player"]["spawn_tag"] = "from_forecourt"
	bot = PlaythroughBot.new()
	add_child(bot)
	await bot.start_world()
	bot.world._blink_receiver(W.C22_SIGNAL)
	var lamp: ColorRect = bot.world.area.interactables["receiver"].get_node("Lamp")
	var first: Tween = lamp.get_meta("tween")
	bot.world._blink_receiver(W.C22_SIGNAL)
	check(not first.is_valid(), "the earlier demonstration was stopped")
	await bot._frames(60 * 4)
	check(lamp.modulate.a < 0.5, "dark before the first beat (5 s)")
	await bot._frames(60 * 1 + 6)
	check(lamp.modulate.a > 0.9, "lit at 5 s")
	await bot._frames(60 * 3)
	check(lamp.modulate.a < 0.5, "dark at 8 s (the pause)")
	await bot._frames(60 * 17)
	check(lamp.modulate.a > 0.9, "lit again at 25 s (20 s later)")
	await _stop()
