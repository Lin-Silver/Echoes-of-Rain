extends Node
## Produces a save from a REAL scripted route (no injected evidence) for Web
## import tests: Warrior, C01-C04 -> Forest (bridge) -> S04 -> Archive with Qi.
## The save stands in town at the archive door with E_F + E_S verified and the
## C20 linkage done, ready for the archive and the tower forecourt.
##   godot --headless --fixed-fps 60 --path game res://tests/make_route_fixture.tscn -- --out=<file.json>

func _ready() -> void:
	SaveManager.use_sandbox()  # never touch the player's slot or settings
	Settings.use_sandbox()
	var out := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	await get_tree().process_frame
	var t: Node = load("res://tests/test_playthrough.gd").new()
	add_child(t)
	await t._new_run(false)
	await t._town_intro("WARRIOR", false)
	await t._forest(false, "bridge")
	await t._s04_library([0, 0])
	await t._archive(true)
	var ok: bool = t.failures.is_empty() and GameState.has_flag("C20_LINKED")
	for f in t.failures:
		print("FAILURE ", f)
	if ok:
		var w := FileAccess.open(out, FileAccess.WRITE)
		w.store_string(SaveManager.export_text())
		w.close()
		print("FIXTURE WRITTEN ", out, " area=", GameState.data["player"]["area"], " pos=", GameState.data["player"]["position"],
			" evidence=", GameState.data["world"]["evidence_ids"])
	SaveManager.delete_all()
	TestSandbox.cleanup()
	get_tree().quit(0 if ok else 1)
