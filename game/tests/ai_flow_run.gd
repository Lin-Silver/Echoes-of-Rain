extends SceneTree
## Launcher for the Round 20 full-flow AI evaluation (ai_flow_eval.gd).
##   tools/godot_isolated.sh --headless --path game --script res://tests/ai_flow_run.gd -- \
##     --gateway=http://127.0.0.1:8790 --script=<abs flow json> --label=<run label> --out=<abs jsonl>
## Real time (never --fixed-fps). Sandboxed saves and settings; nothing real is touched.

var args := {}


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		if kv.size() == 2:
			args[kv[0]] = kv[1]
	_run.call_deferred()


func _run() -> void:
	create_timer(float(args.get("limit_sec", "14400"))).timeout.connect(func() -> void:
		print("FLOW: time limit reached")
		quit(2))
	var sm := root.get_node("SaveManager")
	var settings := root.get_node("Settings")
	sm.use_sandbox()
	sm.autosave_enabled = false
	settings.use_sandbox()
	var flow: Node = load("res://tests/ai_flow_eval.gd").new()
	root.add_child(flow)
	flow.setup(args["script"], args["out"], args.get("label", "run"), args.get("seed", ""))
	await flow.run_flow(args.get("gateway", "http://127.0.0.1:8790"))
	print("FLOW: done, route check failures=%d" % flow.failures.size())
	for f in flow.failures:
		print("  [route] ", f)
	sm.delete_all()
	TestSandbox.cleanup()
	quit(0)
