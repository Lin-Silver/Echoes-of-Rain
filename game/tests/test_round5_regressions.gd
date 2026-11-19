extends TestCase
## Regression tests for independent review R5-02, R5-05..R5-09 (0141da6).
## Each asserts the CORRECT behaviour, not that a defect reproduces.

const OLD_SAVE := "res://tests/fixtures/save_forest_milestone_4f0e540.json"


func _read(path: String) -> String:
	var f := FileAccess.open(path, FileAccess.READ)
	return "" if f == null else f.get_as_text()


func _sha(path: String) -> String:
	return _read(path).sha256_text() if FileAccess.file_exists(path) else ""


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


# --- R5-02: import / migration -------------------------------------------------

func test_r5_02_decode_rejects_malformed_without_errors() -> void:
	var cases := {
		"not json at all": "not_json",
		"[1, 2, 3]": "not_json",
		"{\"save_version\": 0, \"trust\": []}": "bad_v0_trust",
		"{\"save_version\": 0, \"flags\": \"x\"}": "bad_v0_flags",
		"{\"save_version\": 0, \"class\": \"ROGUE\"}": "bad_v0_class",
		"{\"save_version\": \"1\"}": "bad_save_version",
		"{\"save_version\": 99}": "save_from_newer_version",
	}
	for text in cases.keys():
		var d := SaveCodec.decode(text)
		check(not d["ok"], "rejected: " + text)
		eq(d["error"], cases[text], text)
	# The legal 4f0e540 save and an equivalent v0 container still migrate.
	check(SaveCodec.decode(_read(OLD_SAVE))["ok"], "legal old save still loads")
	var v0 := SaveCodec.decode("{\"save_version\": 0, \"class\": \"MAGE\", \"trust\": {\"NPC_LING\": 70}, \"flags\": [\"MEET_LING\"]}")
	check(v0["ok"], "well-formed v0 migrates")


## A valid hash does not make a save runnable: consumed fields are validated.
func test_r5_02_v1_field_validation_after_valid_hash() -> void:
	var base: Dictionary = SaveCodec.decode(_read(OLD_SAVE))["state"]
	var mutations := {
		"bad_player_position": func(s: Dictionary) -> void: s["player"]["position"] = "here",
		"bad_player_area": func(s: Dictionary) -> void: s["player"]["area"] = "moon",
		"bad_player_location": func(s: Dictionary) -> void: s["player"]["location_id"] = "NOWHERE",
		"bad_equipment": func(s: Dictionary) -> void: s["player"]["equipment"]["weapon"] = "no-such-uid",
		"bad_loadout": func(s: Dictionary) -> void: s["player"]["loadout"] = ["M_A01"],
		"bad_learned_skills": func(s: Dictionary) -> void: s["player"]["learned_skills"].append("NOPE"),
		"bad_npc_NPC_LING": func(s: Dictionary) -> void: s["npcs"]["NPC_LING"]["action_plan"] = {"event_id": "x", "status": "planned", "steps": "go"},
		"bad_flags": func(s: Dictionary) -> void: s["world"]["flags"]["X"] = "yes",
		"bad_ledger": func(s: Dictionary) -> void: s["event_ledger"]["applied_event_ids"] = {},
		"bad_player_inventory": func(s: Dictionary) -> void: s["player"]["inventory"]["MAT_FIBER"] = -3,
	}
	for expected in mutations.keys():
		var s: Dictionary = base.duplicate(true)
		mutations[expected].call(s)
		var text := SaveCodec.encode(s)  # production encoder -> valid hash
		var d := SaveCodec.decode(text)
		check(not d["ok"], "rejected despite valid hash: " + expected)
		eq(d["error"], expected)


func test_r5_02_bad_import_changes_nothing() -> void:
	SaveManager.delete_all()
	var old_text := _read(OLD_SAVE)
	check(SaveManager.import_text(old_text)["ok"], "valid old save imported")
	check(SaveManager.save_game("second"), "second save -> backup exists")
	var main_sha := _sha(SaveManager.main_path)
	var bak_sha := _sha(SaveManager.backup_path)
	var mem := JSON.stringify(GameState.data, "", true)
	for bad in ["{\"save_version\":0,\"trust\":[]}", "garbage", "{\"save_version\": 99}"]:
		var r := SaveManager.import_text(bad)
		check(not r["ok"] and String(r["error"]) != "", "bad import refused with an error: " + bad)
		eq(JSON.stringify(GameState.data, "", true), mem, "memory unchanged: " + bad)
		eq(_sha(SaveManager.main_path), main_sha, "main slot unchanged")
		eq(_sha(SaveManager.backup_path), bak_sha, "backup unchanged")
	eq(GameState.data["player"]["class_id"], "WARRIOR")
	check(GameState.has_flag("E_F_VERIFIED"), "E_F still present")
	SaveManager.delete_all()


func test_r5_02_write_failures_roll_back() -> void:
	SaveManager.delete_all()
	GameState.new_game()
	GameState.commit("A", [{"op": "set_flag", "key": "FIRST"}], "story", false)
	check(SaveManager.save_game("one"), "first save")
	GameState.commit("B", [{"op": "set_flag", "key": "SECOND"}], "story", false)
	check(SaveManager.save_game("two"), "second save")
	var main_sha := _sha(SaveManager.main_path)
	var bak_sha := _sha(SaveManager.backup_path)
	var mem := JSON.stringify(GameState.data, "", true)
	var valid := _read(OLD_SAVE)
	for fault in ["write", "rename"]:
		SaveManager.fail_next = fault
		var r := SaveManager.import_text(valid)
		check(not r["ok"], fault + " failure reported")
		eq(JSON.stringify(GameState.data, "", true), mem, fault + ": memory unchanged")
		eq(_sha(SaveManager.main_path), main_sha, fault + ": main unchanged")
		eq(_sha(SaveManager.backup_path), bak_sha, fault + ": backup unchanged")
		check(not FileAccess.file_exists(SaveManager.tmp_path), fault + ": no stray temp file")
	SaveManager.fail_next = "write"
	check(not SaveManager.save_game("fail"), "plain save failure reported")
	eq(_sha(SaveManager.main_path), main_sha, "failed save leaves the slot")
	SaveManager.delete_all()


# --- R5-05 / R5-06 / R5-07: NPC execution ------------------------------------------

func _tick(seconds: float) -> void:
	for i in int(seconds * 60.0):
		NpcDirector._physics_process(1.0 / 60.0)


func _apply(npc: String, proposals: Array, rid: String) -> Dictionary:
	var rev := GameState.story_revision()
	return GameState.apply_ai_response(npc, {"request_id": rid, "npc_id": npc, "context": {"story_revision": rev}},
		{"schema_version": 1, "request_id": rid, "reference_revision": rev, "decision": {"kind": "accept"}, "speech": "...", "proposals": proposals})


func _director_setup(flags: Array) -> void:
	GameState.new_game()
	var ops: Array = []
	for f in flags:
		ops.append({"op": "set_flag", "key": f})
	for n in ["NPC_LING", "NPC_QI", "NPC_GU", "NPC_YAN"]:
		ops.append({"op": "meet_npc", "npc": n})
	GameState.commit("SETUP", ops, "story", false)
	NpcDirector.reset()
	NpcDirector.present_npcs = {}
	NpcDirector.active = true


func test_r5_05_disclosure_rechecked_before_side_effect() -> void:
	_director_setup(["E_S_VERIFIED", "QUEST_INVESTIGATIONS_OPEN"])
	GameState.commit("TRUST", [{"op": "trust", "npc": "NPC_GU", "delta": 40}], "story", false)  # 30 -> 70
	GameState.commit("QI_AWAY", [{"op": "npc_location", "npc": "NPC_QI", "location": "TOWN_LIBRARY"}], "story", false)
	var r := _apply("NPC_GU", [{"kind": "action_plan", "event_id": "GU_P", "template_id": "EV_GU_CONFESS",
		"steps": [{"action_id": "SHARE_CLAIM", "target_id": "NPC_QI", "claim_id": "CLAIM_GU_SIMPLIFIED_CIRCUIT"}]}], "req-r505")
	eq(r["committed"], ["GU_P"], "plan accepted while disclosure was allowed")
	_tick(2.0)  # waiting: Qi is not with Gu
	GameState.commit("TRUST_DROP", [{"op": "trust", "npc": "NPC_GU", "delta": -100}], "story", false)
	GameState.commit("QI_ARRIVES", [{"op": "npc_location", "npc": "NPC_QI", "location": "TOWN_SQUARE"}], "story", false)
	_tick(1.0)
	var qi := GameState.npc("NPC_QI")
	eq(qi["received_claims"].size(), 0, "nothing leaked once disclosure became invalid")
	eq(GameState.npc("NPC_GU")["action_plan"]["status"], "failed", "step failed")


func test_r5_06_note_requires_presence() -> void:
	_director_setup(["MEET_LING", "QUEST_INVESTIGATIONS_OPEN"])
	var r := _apply("NPC_LING", [{"kind": "action_plan", "event_id": "N1", "template_id": "EV_LING_NOTE",
		"steps": [{"action_id": "LEAVE_NOTE", "target_id": "TOWN_LIBRARY"}]}], "req-r506a")
	eq(r["rejected"][0]["reason"], "note_not_at_location", "remote note refused at proposal time")
	_tick(10.0)
	eq(GameState.data["world"]["notes"].size(), 0, "no note appeared")
	r = _apply("NPC_LING", [{"kind": "action_plan", "event_id": "N2", "template_id": "EV_LING_NOTE",
		"steps": [{"action_id": "MOVE_TO_KNOWN_LOCATION", "target_id": "TOWN_LIBRARY"}, {"action_id": "LEAVE_NOTE", "target_id": "TOWN_LIBRARY"}]}], "req-r506b")
	eq(r["committed"], ["N2"])
	_tick(1.0)
	eq(GameState.data["world"]["notes"].size(), 0, "no note before arrival")
	_tick(8.0)
	eq(GameState.npc("NPC_LING")["location_id"], "TOWN_LIBRARY", "arrived")
	eq(GameState.data["world"]["notes"].size(), 1, "note after arrival")
	# Runtime guard: a stored plan whose NPC was moved away fails instead of leaving a note.
	GameState.data["npcs"]["NPC_LING"]["action_plan"] = {"event_id": "N3", "template_id": "EV_LING_NOTE", "status": "planned",
		"steps": [{"action_id": "LEAVE_NOTE", "target_id": "TOWN_NOTICE_BOARD", "claim_id": "", "status": "planned"}], "created_revision": 0}
	NpcDirector.reset()
	_tick(1.0)
	eq(GameState.npc("NPC_LING")["action_plan"]["status"], "failed", "loaded/replayed remote note fails")
	eq(GameState.data["world"]["notes"].size(), 1, "no ghost note")


func test_r5_07_second_plan_refused() -> void:
	_director_setup(["MEET_LING", "QUEST_INVESTIGATIONS_OPEN"])
	var r := _apply("NPC_LING", [
		{"kind": "action_plan", "event_id": "P1", "template_id": "EV_LING_NOTE", "steps": [{"action_id": "MOVE_TO_KNOWN_LOCATION", "target_id": "TOWN_LIBRARY"}]},
		{"kind": "action_plan", "event_id": "P2", "template_id": "EV_LING_NOTE", "steps": [{"action_id": "MOVE_TO_KNOWN_LOCATION", "target_id": "TOWN_SQUARE"}]}], "req-r507")
	eq(r["committed"], ["P1"], "only the first plan is committed")
	eq(r["rejected"][0]["reason"], "multiple_action_plans")
	eq(GameState.npc("NPC_LING")["action_plan"]["event_id"], "P1", "active plan is the accepted one")
	check(not GameState.has_event("P2"), "rejected plan not recorded as applied")


# --- R5-08: per-target hit payloads --------------------------------------------------

func _arena() -> GameArea:
	GameState.new_game()
	var area := GameArea.new()
	add_child(area)
	area.load_area("mine")
	return area


func _enemy(area: GameArea, kind: String, x: float) -> Enemy:
	var e := EnemyTypes.create(kind)
	e.position = Vector2(x, 800)
	area.add_child(e)
	return e


func test_r5_08_targets_do_not_mutate_shared_hit() -> void:
	var area := _arena()
	var guard := _enemy(area, "MINE_HEAVY_GUARD", 2400)
	var wolf := _enemy(area, "RAIN_WOLF", 2600)
	var src := Node2D.new()
	area.add_child(src)
	await _frames(2)
	guard.facing = 1
	src.global_position = guard.global_position + Vector2(60, 0)  # in front of the guard
	var hit := Hit.make(23, src)
	eq(guard.receive_hit(hit), 9, "guard front armour")
	eq(wolf.receive_hit(hit), 23, "wolf after guard still takes 23")
	eq(hit.damage, 23.0, "shared hit untouched")
	var hit2 := Hit.make(23, src)
	eq(wolf.receive_hit(hit2), 23, "wolf first")
	eq(guard.receive_hit(hit2), 9, "guard after wolf unchanged")
	var sentinel := _enemy(area, "CRYSTAL_SENTINEL", 2800)
	await _frames(1)
	sentinel.state = "recover"
	var hit3 := Hit.make(10, src)
	eq(sentinel.receive_hit(hit3), 20, "sentinel exposed core doubles its own copy")
	eq(hit3.damage, 10.0, "not the shared hit")
	area.queue_free()
	await get_tree().process_frame


func test_r5_08_melee_and_piercing_hit_each_target_once() -> void:
	var area := _arena()
	var guard := _enemy(area, "MINE_HEAVY_GUARD", 2400)
	var wolf := _enemy(area, "RAIN_WOLF", 2410)
	await _frames(2)
	guard.facing = -1  # back to the attacker -> no armour
	var dmg := {"guard": [], "wolf": []}
	guard.damaged.connect(func(a: int, _r: String) -> void: dmg["guard"].append(a))
	wolf.damaged.connect(func(a: int, _r: String) -> void: dmg["wolf"].append(a))
	var attacker := Node2D.new()
	area.add_child(attacker)
	attacker.global_position = Vector2(2340, 800)
	var hb := Hitbox.new()
	hb.setup(Vector2(200, 60), Vector2(70, -30), 8)
	attacker.add_child(hb)
	await _frames(1)
	hb.activate(Hit.make(20, attacker))
	await _frames(6)
	hb.deactivate()
	eq(dmg["wolf"], [20], "melee: wolf hit once at full damage")
	eq(dmg["guard"].size(), 1, "melee: guard hit once")
	var p := Projectile.new()
	p.setup(Hit.make(15, attacker), Vector2(400, 0), Color.WHITE, 4.0, 8)
	p.pierce = true
	p.position = Vector2(2300, 770)
	area.add_child(p)
	await _frames(40)
	eq(dmg["wolf"].size(), 2, "piercing bolt hit the wolf once")
	eq(dmg["wolf"][1], 15, "full damage after passing the guard")
	area.queue_free()
	await get_tree().process_frame


# --- R5-09: pause / Esc and control hints ---------------------------------------------

func _key(code: Key) -> void:
	for pressed in [true, false]:
		var ev := InputEventKey.new()
		ev.physical_keycode = code
		ev.keycode = code
		ev.pressed = pressed
		Input.parse_input_event(ev)
		await get_tree().process_frame
		await get_tree().process_frame


func test_r5_09_escape_toggles_pause_and_closes_overlays() -> void:
	SaveManager.delete_all()
	GameState.new_game()
	await get_tree().process_frame
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	get_tree().root.add_child(world)
	await _frames(5)
	await _key(KEY_ESCAPE)
	check(get_tree().paused, "Esc pauses")
	await _key(KEY_ESCAPE)
	check(not get_tree().paused, "second Esc resumes")
	await _key(KEY_L)
	check(world.hud.journal_open(), "L opens the journal")
	await _key(KEY_ESCAPE)
	check(not world.hud.journal_open() and not get_tree().paused, "Esc closes only the journal")
	await _key(KEY_ESCAPE)
	world._open_settings()
	await get_tree().process_frame
	await _key(KEY_ESCAPE)
	check(world._settings == null and get_tree().paused, "Esc closes settings, stays paused")
	await _key(KEY_ESCAPE)
	check(not get_tree().paused, "next Esc resumes")
	for locale in ["en", "zh_CN"]:
		TranslationServer.set_locale(locale)
		await get_tree().process_frame
		var c: Label = world.hud._controls
		var r := c.get_global_rect()
		check(r.position.x >= 0.0 and r.end.x <= 960.0, "%s control hint within 960 px" % locale)
		check(c.get_line_count() <= 2, "%s control hint readable (<= 2 lines)" % locale)
	TranslationServer.set_locale("en")
	get_tree().paused = false
	world.queue_free()
	await get_tree().process_frame
	SaveManager.delete_all()


func test_r5_09_title_escape_closes_settings() -> void:
	var menu: Control = load("res://scenes/main/boot.tscn").instantiate()
	get_tree().root.add_child(menu)
	await _frames(2)
	menu._on_settings()
	await get_tree().process_frame
	check(not menu._buttons.visible, "settings open")
	await _key(KEY_ESCAPE)
	check(menu._settings == null and menu._buttons.visible, "Esc on the title screen closes settings")
	check(menu._buttons.get_child(3).has_focus(), "focus returns to the Settings button")
	menu.queue_free()
	await get_tree().process_frame
