extends TestCase
## Regression tests for independent review R9-01 and R9-03 (60ed046). Each
## asserts the CORRECT behaviour. R9-02 is checked by
## `python -I tools/check_keyboard_choices.py --self-check`.

const W := preload("res://scenes/world/world.gd")
const STUCK_STABILIZE := "res://tests/fixtures/save_last_step_stabilize_a36e813.json"
const STUCK_ISOLATE := "res://tests/fixtures/save_last_step_isolate_a36e813.json"

var bot: PlaythroughBot
var _seen: Array = []
var _snap := {}
var _titled := false


func _stop() -> void:
	SaveManager.autosave_enabled = false
	SaveManager.release_autosaves()
	if bot != null and is_instance_valid(bot.world):
		bot.world.queue_free()
	if bot != null:
		bot.queue_free()
	SaveManager.delete_all()
	await get_tree().process_frame


func _after_victory(extra: Array = []) -> void:
	SaveManager.delete_all()
	GameState.new_game()
	Settings.values["gateway_url"] = "http://127.0.0.1:9"
	var ops: Array = [{"op": "set_flag", "key": "CLASS_2"}, {"op": "set_player", "key": "class_id", "value": "WARRIOR"},
		{"op": "milestone", "id": "RESCUE_5"}, {"op": "set_flag", "key": "TOWER_MAINTENANCE_LOG"}, {"op": "set_flag", "key": "C27_SEEN"},
		{"op": "set_flag", "key": "CALIBRATION_SUPPORT"}, {"op": "boss_victory"}, {"op": "milestone", "id": "WARDEN_6"}]
	check(GameState.commit("SETUP", ops, "story", false), "setup")
	for e in ["E_F", "E_S", "E_T"] + extra:
		GameState.commit("TEST:" + e, [{"op": "add_evidence", "id": e, "source": "test setup"}], "story", false)
	GameState.data["player"]["area"] = "tower_core"
	GameState.data["player"]["position"] = []
	GameState.data["player"]["spawn_tag"] = "from_bay"
	await _spawn()


func _spawn() -> void:
	bot = PlaythroughBot.new()
	bot.shot_cb = _on_line
	add_child(bot)
	await bot.start_world()
	bot.world.title_requested.connect(func() -> void: _titled = true)
	await bot.wait_idle()


## Line hook: record it; at the "snapshot" line, save as an autosave would.
func _on_line(name: String) -> void:
	_seen.append(name)
	if name == "snapshot":
		var ok := SaveManager.save_game("ack-autosave")
		_snap = {"saved": ok, "res": GameState.has_flag("RESOLUTION_7"), "flags": GameState.data["world"]["flags"].duplicate(),
			"text": FileAccess.open(SaveManager.main_path, FileAccess.READ).get_as_text()}


func _reload() -> void:
	GameState.new_game()
	check(SaveManager.load_game()["ok"], "reload")
	await bot.start_world()
	bot.world.title_requested.connect(func() -> void: _titled = true)
	await bot.wait_idle()


func _ledger(id: String) -> int:
	return GameState.data["event_ledger"]["applied_event_ids"].count(id)


## A save taken WHILE the final acknowledgement is shown never holds "all steps
## done, no resolution"; reloading it and redoing the last step resolves once.
func _final_step_case(plan: String, prep: Array, final_id: String, final_pick: Array, ack_line: String) -> void:
	await _after_victory(["E_M"])
	check(await bot.use_id("core_console", [W.PLANS.find(plan), 0]), "adopt " + plan)
	for p in prep:
		check(await bot.use_id(p[0], p[1]), "step " + p[0])
	_snap = {}
	_seen.clear()
	bot.shot_lines = {ack_line: "snapshot"}
	var coins := int(GameState.data["player"]["currency"])
	check(await bot.use_id(final_id, final_pick), "final step " + final_id)
	check(await bot.wait_area("tower_core"), "resolved and reloaded")
	await bot.wait_idle()
	check(_snap.get("saved", false), "a save was taken during the final acknowledgement")
	check(not _snap.get("res", true), "...before the resolution")
	eq(_ledger("E:RESOLUTION"), 1, plan + " resolved once")
	# Restore the save taken during the acknowledgement: the final step is simply not done yet.
	var d := SaveCodec.decode(SaveCodec.encode(GameState.data))
	check(d["ok"], "state valid")
	var flags: Dictionary = _snap.get("flags", {})
	var all_done := true
	match plan:
		"STABILIZE":
			all_done = flags.get("LINE_A_SET", false) and flags.get("LINE_B_SET", false)
		"ISOLATE":
			all_done = flags.get("BOLT_LOCKED", false)
		"PRESERVE":
			all_done = flags.get("RING_3", false)
	check(not all_done, "the interrupted save never holds every step done without the resolution")
	eq(int(GameState.data["player"]["currency"]), coins, "no reward from a resolution")


func test_r9_01_e01_final_line_b_then_a_orders() -> void:
	await _final_step_case("STABILIZE", [["prot_line_a", [1]]], "prot_line_b", [2], "C27-X-LINE-OK")
	await _stop()
	await _final_step_case("STABILIZE", [["prot_line_b", [2]]], "prot_line_a", [1], "C27-X-LINE-OK")
	await _stop()


func test_r9_01_e02_final_bolt() -> void:
	await _final_step_case("ISOLATE", [["relay_bridge", []]], "isolation_bolt", [], "C27-X-BOLT-OK")
	await _stop()


func test_r9_01_e03_final_ring() -> void:
	await _final_step_case("PRESERVE", [["prot_line_a", [0]], ["prot_line_b", [2]], ["record_ring", [0, 1, 3]]], "record_ring", [2], "C27-X-RING-OK")
	await _stop()


## Interrupted acknowledgement + reload of that save, then revisiting: resolves once.
func test_r9_01_interrupted_save_reload_and_revisit() -> void:
	await _after_victory()
	check(await bot.use_id("core_console", [1, 0]), "adopt ISOLATE")
	check(await bot.use_id("relay_bridge"), "bridge")
	bot.shot_lines = {"C27-X-BOLT-OK": "snapshot"}
	_snap = {}
	check(await bot.use_id("isolation_bolt"), "final step (a save is taken at its acknowledgement)")
	check(await bot.wait_area("tower_core"), "this run resolved")
	check(_snap.get("saved", false), "save taken at the acknowledgement")
	# A refresh at that moment: the slot holds exactly the acknowledgement save.
	check(SaveManager.import_text(String(_snap["text"]))["ok"], "restore the acknowledgement-time save")
	await bot.start_world()
	bot.world.title_requested.connect(func() -> void: _titled = true)
	await bot.wait_idle()
	check(GameState.has_flag("PLAN_ISOLATE") and GameState.has_flag("BRIDGE_REMOVED"), "plan and bridge kept")
	check(not GameState.has_flag("BOLT_LOCKED") and not GameState.has_flag("RESOLUTION_7"), "bolt not done, nothing resolved")
	check(await bot.use_id("isolation_bolt"), "revisit the bolt")
	check(await bot.wait_area("tower_core"), "resolved")
	await bot.wait_idle()
	check(GameState.has_flag("RESOLUTION_ISOLATE"), "ISOLATE resolved")
	eq(_ledger("E:RESOLUTION"), 1, "once")
	await _stop()


## Real stuck saves written by the a36e813 build (every step done, no
## resolution): a revisit of a station or the console finishes the plan once.
func _stuck(path: String, station: String, plan: String) -> void:
	SaveManager.delete_all()
	var d := SaveCodec.decode(FileAccess.open(path, FileAccess.READ).get_as_text())
	check(d["ok"], "old stuck save decodes: " + String(d["error"]))
	GameState.load_state(d["state"])
	check(W.plan_complete(plan) and not GameState.has_flag("RESOLUTION_7"), "every step done, nothing resolved")
	await _spawn()
	check(await bot.use_id(station), "revisit " + station)
	check(await bot.wait_area("tower_core"), "resolved and reloaded")
	await bot.wait_idle()
	check(GameState.has_flag("RESOLUTION_" + plan), plan + " resolved from the old save")
	eq(_ledger("E:RESOLUTION"), 1, "once")
	check(await bot.use_id("core_console"), "console afterwards")
	eq(_ledger("E:RESOLUTION"), 1, "a revisit after the resolution commits nothing")


func test_r9_01_old_stuck_saves_resume() -> void:
	await _stuck(STUCK_STABILIZE, "prot_line_b", "STABILIZE")
	await _stop()
	await _stuck(STUCK_ISOLATE, "isolation_bolt", "ISOLATE")
	await _stop()


func test_r9_01_old_stuck_save_resumes_from_the_console() -> void:
	SaveManager.delete_all()
	GameState.load_state(SaveCodec.decode(FileAccess.open(STUCK_STABILIZE, FileAccess.READ).get_as_text())["state"])
	await _spawn()
	check(await bot.use_id("core_console"), "console")
	check(await bot.wait_area("tower_core"), "resolved")
	await bot.wait_idle()
	check(GameState.has_flag("RESOLUTION_STABILIZE"), "resolved from the console")
	await _stop()


## R9-03: with production autosave ON, a failed decisive write cannot be
## overtaken by a queued autosave while the failure prompt waits.
func _hold_prompt(seconds: float) -> void:
	for i in int(seconds * 60.0):
		await bot._frames(1)


func _disk_flag(key: String) -> bool:
	var d := SaveCodec.decode(FileAccess.open(SaveManager.main_path, FileAccess.READ).get_as_text())
	return d["ok"] and bool(d["state"]["world"]["flags"].get(key, false))


func _isolate_until_bolt(choices: Array) -> void:
	await _after_victory()
	check(SaveManager.save_game("baseline"), "baseline save")
	SaveManager.autosave_enabled = true
	check(await bot.use_id("core_console", [1, 0]), "adopt ISOLATE")
	check(await bot.use_id("relay_bridge"), "bridge (queues an autosave)")
	if SaveManager.pending_autosave() == "":
		SaveManager.request_autosave("queued-before-final (setup)")  # as the last station leaves it
	check(SaveManager.pending_autosave() != "", "an autosave is queued when the final step starts")
	SaveManager.fail_next = "write"
	bot.choices = choices
	bot.world._h_e_bolt({})


func test_r9_03_delayed_retry_and_immediate_title() -> void:
	# Delayed retry: the prompt waits 3 s; the disk must not change until the retry.
	await _isolate_until_bolt([])
	bot.auto_answer = false
	for i in 600:
		if bot.world.dialogue._mode == "choice":
			break
		await bot._frames(1)
	await bot._frames(3)  # let the prompt start listening before answering it
	await _hold_prompt(3.0)
	check(SaveManager.autosaves_held() and SaveManager.pending_autosave() == "", "autosaves held, nothing queued")
	check(not _disk_flag("RESOLUTION_7"), "waiting at the prompt changed nothing on disk")
	bot.world.dialogue._choice_made.emit(0)  # retry
	bot.auto_answer = true
	check(await bot.wait_area("tower_core"), "retry saved; ending; reload")
	check(_disk_flag("RESOLUTION_7"), "the retry wrote the resolution")
	check(not SaveManager.autosaves_held(), "autosaves released")
	await _stop()


func test_r9_03_title_without_saving_keeps_the_last_good_save() -> void:
	for delay in [0.0, 3.0]:
		_titled = false
		await _isolate_until_bolt([])
		bot.auto_answer = false
		for i in 600:
			if bot.world.dialogue._mode == "choice":
				break
			await bot._frames(1)
		await bot._frames(3)  # let the prompt start listening before answering it
		await _hold_prompt(delay)
		bot.world.dialogue._choice_made.emit(1)  # title without saving
		bot.auto_answer = true
		await bot._frames(5)
		check(_titled, "title requested (delay %.0f s)" % delay)
		await _hold_prompt(3.0)  # long enough for any old queued autosave
		check(not _disk_flag("RESOLUTION_7"), "abandoned: the disk keeps the last good save (delay %.0f s)" % delay)
		GameState.new_game()
		check(SaveManager.load_game()["ok"] and not GameState.has_flag("RESOLUTION_7"), "loading it: not resolved (delay %.0f s)" % delay)
		await _stop()


## The shared victory boundary: a queued autosave cannot write the victory
## behind a failed decisive save either.
func test_r9_03_boss_victory_with_autosave_on() -> void:
	await _after_victory()
	GameState.data["world"]["boss_defeated"] = false
	GameState.data["world"]["fast_travel_unlocked"] = false
	GameState.data["world"]["flags"].erase("BOSS_DEFEATED")
	GameState.data["world"]["flags"].erase("FAST_TRAVEL_UNLOCKED")
	await bot.start_world()
	await bot.wait_idle()
	check(SaveManager.save_game("baseline"), "baseline before the fight")
	SaveManager.autosave_enabled = true
	check(await bot.use_id("core_console", [0]), "fight (queues an autosave)")
	var b: WardenBoss = bot.world.boss
	b.phase = 2  # rule setup: the last phase, exposed, almost done
	b.hp = 5
	b.exposed = true
	SaveManager.fail_next = "write"
	bot.auto_answer = false
	b.receive_hit(Hit.make(500.0, null))
	for i in 600:
		if bot.world.dialogue._mode == "choice":
			break
		await bot._frames(1)
	await bot._frames(3)  # let the prompt start listening before answering it
	await _hold_prompt(3.0)
	check(not _disk_flag("BOSS_DEFEATED"), "victory not written behind the failure prompt")
	bot.world.dialogue._choice_made.emit(0)
	bot.auto_answer = true
	await bot.wait_idle()
	check(_disk_flag("BOSS_DEFEATED"), "the retry wrote the victory")
	await _stop()
