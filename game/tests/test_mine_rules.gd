extends TestCase
## Old Mine rules, route independence and save compatibility.

const OLD_SAVE := "res://tests/fixtures/save_forest_milestone_4f0e540.json"


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func test_forest_milestone_save_from_4f0e540_still_loads() -> void:
	var f := FileAccess.open(OLD_SAVE, FileAccess.READ)
	check(f != null, "fixture present (written by the 4f0e540 build)")
	var text := f.get_as_text()
	var d := SaveCodec.decode(text)
	check(d["ok"], "old save decodes: " + String(d["error"]))
	var s: Dictionary = d["state"]
	eq(s["world"]["evidence"]["E_F"]["status"], "verified", "E_F kept")
	eq(s["player"]["class_id"], "WARRIOR")
	check(s["player"]["loadout"].has("W_A06"), "learned forest skill kept")
	eq(int(s["npcs"]["NPC_YAN"]["inventory"].get("MAT_ORE_COMMON", 0)), 3, "Yan's ore migrated to the smith material id")
	check(not s["npcs"]["NPC_YAN"]["inventory"].has("ITEM_ORE_COMMON"), "old id removed")
	check(not s["world"]["flags"].has("E_M_VERIFIED"), "no mine progress invented")
	# Load through the real SaveManager path and continue into the mine.
	SaveManager.delete_all()
	var w := FileAccess.open(SaveManager.main_path, FileAccess.WRITE)
	w.store_string(text)
	w.close()
	var l := SaveManager.load_game()
	check(l["ok"], "SaveManager loads the old slot")
	await get_tree().process_frame  # the root may still be adding children
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	get_tree().root.add_child(world)
	await _frames(5)
	eq(String(world.area.def["id"]), "town", "old save resumes in town")
	check(world.area.interactables.has("to_mine"), "the new mine exit is available to an old save")
	world.queue_free()
	await get_tree().process_frame
	GameState.data["player"]["area"] = "mine"
	GameState.data["player"]["spawn_tag"] = "from_town"
	world = load("res://scenes/world/world.tscn").instantiate()
	get_tree().root.add_child(world)
	await _frames(5)
	eq(String(world.area.def["id"]), "mine", "old save can enter the mine")
	check(absf(world.player.position.y - 320.0) < 2.0, "spawned on the mine's upper floor, not in the ceiling")
	world.queue_free()
	await get_tree().process_frame
	check(SaveManager.save_game("resave"), "re-saves in the current format")
	var again := SaveCodec.decode(FileAccess.open(SaveManager.main_path, FileAccess.READ).get_as_text())
	check(again["ok"], "re-saved file decodes")
	SaveManager.delete_all()


func test_any_two_distinct_routes_qualify() -> void:
	var combos := [[["E_F"], false], [["E_M"], false], [["E_S"], false],
		[["E_F", "E_M"], true], [["E_M", "E_F"], true], [["E_F", "E_S"], true], [["E_M", "E_S"], true], [["E_F", "E_M", "E_S"], true],
		[["E_T"], false], [["E_F", "E_T"], false]]
	for c in combos:
		GameState.new_game()
		var i := 0
		for e in c[0]:
			GameState.commit("EV_%s_%d" % [e, i], [{"op": "add_evidence", "id": e, "source": "test"}], "story", false)
			i += 1
		eq(GameState.has_flag("GATHER_3"), c[1], "GATHER_3 for %s" % str(c[0]))
		eq(ConvergenceRules.tower_ready(GameState.data), c[1])


func test_e_m_cannot_be_duplicated() -> void:
	GameState.new_game()
	var ops := [{"op": "add_evidence", "id": "E_M", "source": "physical"}, {"op": "material", "id": "MAT_ORE_COMMON", "amount": 1}]
	check(GameState.commit("M03:E_M", ops, "story", false), "first grant")
	check(not GameState.commit("M03:E_M", ops, "story", false), "same event refused")
	eq(GameState.data["world"]["evidence_ids"].count("E_M"), 1)
	eq(int(GameState.data["player"]["inventory"]["MAT_ORE_COMMON"]), 1, "material once")
	# AI proposals have no way to add evidence at all.
	var r := ProposalValidator.validate(GameState.data, "NPC_YAN", {"request_id": "req-x", "npc_id": "NPC_YAN", "context": {"story_revision": GameState.story_revision()}},
		{"schema_version": 1, "request_id": "req-x", "reference_revision": GameState.story_revision(), "decision": {"kind": "accept"}, "speech": "ok",
		"proposals": [{"kind": "add_evidence", "event_id": "X", "id": "E_S"}]})
	eq(r["rejected"][0]["reason"], "unknown_kind", "model cannot grant evidence")


func test_journal_lists_both_routes_cleanly() -> void:
	GameState.new_game()
	GameState.commit("A", [{"op": "add_evidence", "id": "E_F", "source": "t"}, {"op": "journal_hint", "id": "NOTE_M02_CHE_NOTE"}], "story", false)
	GameState.commit("B", [{"op": "add_evidence", "id": "E_M", "source": "t"}], "story", false)
	var hud := Hud.new()
	add_child(hud)
	TranslationServer.set_locale("en")
	var text := hud.journal_text()
	check(text.contains(tr("E_F")) and text.contains(tr("E_M")), "both verified routes listed by name")
	check(not text.contains("\n\n\n"), "no runs of blank lines")
	check(text.contains(tr("NOTE_M02_CHE_NOTE")), "A-Che's note filed as a field note")
	hud.queue_free()
	await get_tree().process_frame


func test_heavy_guard_frontal_armor() -> void:
	GameState.new_game()
	var area := GameArea.new()
	add_child(area)
	area.load_area("mine")
	var g := EnemyTypes.create("MINE_HEAVY_GUARD")
	g.position = Vector2(80 * 32, 800)
	area.add_child(g)
	await _frames(2)
	g.facing = 1
	var front := Node2D.new()
	area.add_child(front)
	front.global_position = g.global_position + Vector2(60, 0)
	var back := Node2D.new()
	area.add_child(back)
	back.global_position = g.global_position + Vector2(-60, 0)
	eq(g.receive_hit(Hit.make(23, front)), 9, "front: round(23*0.5 - 3)")
	eq(g.receive_hit(Hit.make(23, back)), 20, "behind: 23-3, no armour")
	g.apply_armor_break(0.5, 5.0)
	eq(g.receive_hit(Hit.make(23, front)), 22, "armour broken: full hit, defence halved")
	area.queue_free()
	await get_tree().process_frame


func test_drop_through_one_way_plank() -> void:
	GameState.new_game()
	var area := GameArea.new()
	add_child(area)
	area.load_area("forest")
	var p := Player.new()
	area.add_child(p)
	p.input_override = {}
	p.position = Vector2(17 * 32 + 16, 14 * 32 - 1)  # creek plank bridge (row 14)
	await _frames(10)
	check(p.is_on_floor() and absf(p.position.y - 448.0) < 2.0, "standing on the creek plank")
	p.input_override = {"jump": true, "jump_held": true}
	await _frames(3)
	check(p.position.y < 448.0, "plain jump still jumps")
	await _frames(60)
	p.input_override = {"jump": true, "down": true}
	await _frames(40)
	check(p.position.y > 470.0, "down + jump drops through the plank (y=%.0f)" % p.position.y)
	area.queue_free()
	await get_tree().process_frame
