extends SceneTree
## Browser fixtures for Round 12 (writes into the folder given by --dir=):
##   r12_ai_town.json      early town, Ling at the notice board, Qi at the
##                         library (labelled rule setup "SETUP"; AI loop start)
##   r12_forest_<cls>.json from the natural route save of that class, the bot
##                         really walks into the forest past the moss shell
##                         (real fights) and stops before wolf 4 / the thorn vine
## Run: godot --headless --fixed-fps 60 --path game --script res://tests/make_r12_fixtures.gd -- --dir=<abs dir>
## (isolated APPDATA; TestSandbox keeps the player's real saves untouched)

var _dir := ""


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--dir="):
			_dir = a.trim_prefix("--dir=")
	_run.call_deferred()


func _write(name: String, text: String) -> void:
	var f := FileAccess.open(_dir.path_join(name), FileAccess.WRITE)
	f.store_string(text)
	f.close()
	print("FIXTURE ", name, " ", text.sha256_text())


func _gs() -> Node:
	return root.get_node("GameState")


func _run() -> void:
	create_timer(600.0).timeout.connect(func() -> void: quit(2))
	var sm := root.get_node("SaveManager")
	sm.use_sandbox()
	sm.autosave_enabled = false
	root.get_node("Settings").use_sandbox()
	var gs := _gs()
	gs.new_game()
	var ops: Array = [{"op": "set_flag", "key": "CLASS_2"}, {"op": "set_player", "key": "class_id", "value": "WARRIOR"},
		{"op": "learn_skill", "skill": "W_A01"}, {"op": "learn_skill", "skill": "W_A02"}, {"op": "init_loadout", "actives": ["W_A01", "W_A02"]},
		{"op": "set_flag", "key": "MEET_LING"}, {"op": "meet_npc", "npc": "NPC_LING"}, {"op": "meet_npc", "npc": "NPC_QI"},
		{"op": "set_flag", "key": "ARRIVAL_NOTICE_SEEN"}, {"op": "set_flag", "key": "C01_STALL_SEEN"},
		{"op": "set_flag", "key": "QUEST_INVESTIGATIONS_OPEN"}, {"op": "set_flag", "key": "S04_INVITED"}, {"op": "set_flag", "key": "S04_DECLINED"},
		{"op": "set_flag", "key": "FIRST_BELL_ANOMALY"}, {"op": "npc_location", "npc": "NPC_LING", "location": "TOWN_NOTICE_BOARD"}]
	print("setup=", gs.commit("SETUP", ops, "story", false))
	gs.data["player"]["area"] = "town"
	gs.data["player"]["position"] = [1000, 448]
	_write("r12_ai_town.json", sm.export_text())
	for cls in ["warrior", "mage"]:
		await _forest(cls)
	sm.delete_all()
	TestSandbox.cleanup()
	quit(0)


func _forest(cls: String) -> void:
	var sm := root.get_node("SaveManager")
	var gs := _gs()
	gs.new_game()
	var f := FileAccess.open("res://tests/fixtures/save_route_forest_archive_%s_2a08635.json" % cls, FileAccess.READ)
	print("import ", cls, " ", sm.import_text(f.get_as_text())["ok"])
	var bot: Node = load("res://tests/playthrough_bot.gd").new()
	root.add_child(bot)
	await bot.start_world()
	await bot.wait_idle()
	await bot.walk_to(bot.tile_x(2), 6.0)
	await bot.use_id("to_forest")
	print("forest ", cls, " ", await bot.wait_area("forest"))
	print("walk ", cls, " ", await bot.walk_to(bot.tile_x(78), 6.0, 6000))
	await bot.wait_idle()
	gs.data["player"]["position"] = [roundi(bot.player().position.x), roundi(bot.player().position.y)]
	_write("r12_forest_%s.json" % cls, sm.export_text())
	bot.world.queue_free()
	bot.queue_free()
	await process_frame
