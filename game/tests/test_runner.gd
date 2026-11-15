extends Node
## Headless test runner. Usage (from repo root):
##   godot --headless [--fixed-fps 60] --path game res://tests/test_runner.tscn [-- --filter=name]
## Runs every test_*.gd in res://tests and each test_* method (awaitable).
## Each test is PASS, FAIL or SKIP. A test FAILS on any failed assertion and
## on any engine/script error logged while it runs (unless it declared that
## error with expect_error()). The run exits non-zero if anything failed, a
## suite failed to load, the filter matched nothing, or the watchdog fired.
## Saves and settings go to a per-process sandbox (TestSandbox).

class ErrorTap extends Logger:
	var _mutex := Mutex.new()
	var entries: Array[String] = []

	func _log_error(function: String, file: String, line: int, code: String, rationale: String,
			_editor_notify: bool, error_type: int, _script_backtraces: Array) -> void:
		if error_type == Logger.ERROR_TYPE_WARNING:
			return
		_mutex.lock()
		entries.append("%s:%d %s %s %s" % [file, line, function, code, rationale])
		_mutex.unlock()

	func take() -> Array[String]:
		_mutex.lock()
		var out := entries.duplicate()
		entries.clear()
		_mutex.unlock()
		return out


var _tap := ErrorTap.new()


func _ready() -> void:
	SaveManager.use_sandbox()
	Settings.use_sandbox()
	SaveManager.autosave_enabled = false
	OS.add_logger(_tap)
	get_tree().create_timer(1800.0).timeout.connect(func() -> void:
		print("TESTS: watchdog timeout -> FAIL")
		_finish(2))
	var filter := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--filter="):
			filter = a.trim_prefix("--filter=")
	await get_tree().process_frame  # leave _ready so tests may add nodes to the root
	_tap.take()  # startup noise is not attributed to a test
	var counts := {"PASS": 0, "FAIL": 0, "SKIP": 0}
	var failures: Array[String] = []
	var files := DirAccess.get_files_at("res://tests")
	for f in files:
		if not (f.begins_with("test_") and f.ends_with(".gd")) or f == "test_runner.gd" or f == "test_case.gd":
			continue
		var script: GDScript = load("res://tests/" + f)
		if script == null or not script.can_instantiate():
			counts["FAIL"] += 1
			failures.append("%s: failed to load (parse error)" % f)
			print("[FAIL] %s (load)" % f)
			continue
		var suite: TestCase = script.new()
		add_child(suite)
		for m in suite.get_method_list():
			var name: String = m["name"]
			if not name.begins_with("test_") or (filter != "" and not name.contains(filter) and not f.contains(filter)):
				continue
			suite.current = "%s::%s" % [f, name]
			suite.skipped_reason = ""
			suite.expected_errors.clear()
			var before := suite.failures.size()
			GameState.new_game()
			_tap.take()
			await suite.call(name)
			await get_tree().process_frame  # let deferred calls/frees report errors
			for e in _tap.take():
				var expected := false
				for frag in suite.expected_errors:
					if e.contains(frag):
						expected = true
				if not expected:
					suite.failures.append("%s: unexpected engine/script error: %s" % [suite.current, e])
			var status := "PASS"
			if suite.failures.size() > before:
				status = "FAIL"
			elif suite.skipped_reason != "":
				status = "SKIP"
			counts[status] += 1
			print("[%s] %s%s" % [status, suite.current, (" (" + suite.skipped_reason + ")") if status == "SKIP" else ""])
		failures.append_array(suite.failures)
		suite.queue_free()
	var total: int = counts["PASS"] + counts["FAIL"] + counts["SKIP"]
	print("----")
	for msg in failures:
		print("FAILURE ", msg)
	print("TESTS: %d run, %d passed, %d failed, %d skipped, %d failure messages" % [total, counts["PASS"], counts["FAIL"], counts["SKIP"], failures.size()])
	if total == 0:
		print("TESTS: filter matched no tests -> FAIL")
	_finish(0 if counts["FAIL"] == 0 and failures.is_empty() and total > 0 else 1)


func _finish(code: int) -> void:
	OS.remove_logger(_tap)
	TestSandbox.cleanup()
	get_tree().quit(code)
