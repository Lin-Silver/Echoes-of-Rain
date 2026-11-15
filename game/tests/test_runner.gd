extends Node
## Headless test runner. Usage (from repo root):
##   godot --headless --path game res://tests/test_runner.tscn [-- --filter=name]
## Runs every test_*.gd in res://tests, each test_* method (awaitable),
## prints a summary and exits with code 0 (all pass) or 1.

func _ready() -> void:
	# Never touch the player's real save slot from tests.
	SaveManager.autosave_enabled = false
	# Watchdog: a hung coroutine must fail the run, not block CI forever.
	get_tree().create_timer(1800.0).timeout.connect(func() -> void:
		print("TESTS: watchdog timeout")
		get_tree().quit(2))
	var filter := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--filter="):
			filter = a.trim_prefix("--filter=")
	await get_tree().process_frame  # leave _ready so tests may add nodes to the root
	var files := DirAccess.get_files_at("res://tests")
	var total := 0
	var failed: Array[String] = []
	for f in files:
		if not (f.begins_with("test_") and f.ends_with(".gd")) or f == "test_runner.gd" or f == "test_case.gd":
			continue
		var script: GDScript = load("res://tests/" + f)
		if script == null or not script.can_instantiate():
			failed.append("%s: failed to load (parse error)" % f)
			continue
		var suite: TestCase = script.new()
		add_child(suite)
		for m in suite.get_method_list():
			var name: String = m["name"]
			if not name.begins_with("test_") or (filter != "" and not name.contains(filter) and not f.contains(filter)):
				continue
			total += 1
			suite.current = "%s::%s" % [f, name]
			var before := suite.failures.size()
			GameState.new_game()
			await suite.call(name)
			var status := "PASS" if suite.failures.size() == before else "FAIL"
			print("[%s] %s" % [status, suite.current])
		failed.append_array(suite.failures)
		suite.queue_free()
	print("----")
	for msg in failed:
		print("FAILURE ", msg)
	print("TESTS: %d run, %d assertion failures" % [total, failed.size()])
	get_tree().quit(0 if failed.is_empty() and total > 0 else 1)
