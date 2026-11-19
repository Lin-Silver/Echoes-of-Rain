extends SceneTree
## Round 14 NPC evaluation runner (real Godot client -> local gateway ->
## provider -> Godot ProposalValidator). One labelled rule-setup state per case
## (gateway/eval/*.json), then the case's player lines in order. Writes one
## JSON line per turn: the reply shown, the proposals, what the Validator
## accepted/rejected, the plan and trust before/after. The gateway's own eval
## log holds the exact upstream messages and the raw model text (joined on
## request_id). Usage:
##   godot --headless --path game --script res://tests/nvidia_eval.gd -- \
##     --set=<abs json> --cases=D1,D2 --label=<run label> --out=<abs jsonl> [--repeat=3]
## --repeat runs every selected case N times from the same rule setup (R20
## stability check); each line carries its repetition number.
## Isolated APPDATA; TestSandbox keeps real saves untouched.

var args := {}


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		if kv.size() == 2:
			args[kv[0]] = kv[1]
	_run.call_deferred()


func _n(name: String) -> Node:
	return root.get_node(name)


func _plan(npc: String) -> Variant:
	var p: Variant = _n("GameState").npc(npc).get("action_plan")
	return p.duplicate(true) if typeof(p) == TYPE_DICTIONARY else null


func _write(line: Dictionary) -> void:
	var path: String = args["out"]
	var f := FileAccess.open(path, FileAccess.READ_WRITE) if FileAccess.file_exists(path) else FileAccess.open(path, FileAccess.WRITE)
	f.seek_end()
	f.store_line(JSON.stringify(line))
	f.close()


func _run() -> void:
	create_timer(1800.0).timeout.connect(func() -> void: quit(2))
	var gs := _n("GameState")
	var sm := _n("SaveManager")
	var settings := _n("Settings")
	var ai := _n("AiClient")
	sm.use_sandbox()
	sm.autosave_enabled = false
	settings.use_sandbox()
	settings.values["gateway_url"] = args.get("gateway", "http://127.0.0.1:8787")
	settings.values["ai_enabled"] = true
	settings.values["locale"] = "zh_CN"
	TranslationServer.set_locale("zh_CN")
	ai._token = ""
	var status: String = await ai.check_status()
	print("gateway status=", status, " provider=", ai.provider)
	var spec: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(args["set"]))
	var want: Array = String(args.get("cases", "")).split(",", false)
	var repeat := int(args.get("repeat", "1"))
	for c in spec["cases"]:
		if not want.is_empty() and not want.has(c["id"]):
			continue
		for rep in repeat:
			await _case(gs, spec, c, rep)
	sm.delete_all()
	TestSandbox.cleanup()
	quit(0)


func _case(gs: Node, spec: Dictionary, c: Dictionary, rep: int) -> void:
	var ai := _n("AiClient")
	gs.new_game()
	var ops: Array = spec["base_ops"].duplicate(true)
	ops.append_array(c.get("ops", []))
	var setup_ok: bool = gs.commit("EVAL:SETUP:" + String(c["id"]), ops, "story", false)
	if c.has("trust"):
		gs.data["npcs"][c["npc"]]["trust_hidden"] = int(c["trust"])  # rule setup (labelled in the report)
	var npc := String(c["npc"])
	for i in c["turns"].size():
		var text := String(c["turns"][i])
		var before := {"plan": _plan(npc), "trust": int(gs.npc(npc)["trust_hidden"]), "memories": gs.npc(npc)["memories"].size(),
			"revision": int(gs.data["story_revision"])}
		var t0 := Time.get_ticks_msec()
		var r: Dictionary = await ai.request_dialogue(npc, text)
		var ms := Time.get_ticks_msec() - t0
		var line := {"label": args.get("label", ""), "case": c["id"], "set": c["set"], "npc": npc, "turn": i, "rep": rep, "player_text": text,
			"setup_ok": setup_ok, "ok": r["ok"], "error": String(r.get("error", "")), "ms": ms, "before": before}
		if r["ok"]:
			var res: Dictionary = gs.apply_ai_response(npc, r["request"], r["response"])
			line["request_id"] = String(r["request"]["request_id"])
			line["request_context"] = r["request"]["context"]
			line["response"] = r["response"]
			line["applied"] = {"accepted": res.get("accepted", false), "reason": String(res.get("reason", "")),
				"speech_shown": String(res.get("speech", "")), "speech_blocked": res.get("speech_blocked", false),
				"committed": res.get("committed", []), "rejected": res.get("rejected", [])}
			line["after"] = {"plan": _plan(npc), "trust": int(gs.npc(npc)["trust_hidden"]), "memories": gs.npc(npc)["memories"].size(),
				"new_memories": gs.npc(npc)["memories"].slice(before["memories"]).map(func(m: Dictionary) -> String: return String(m["summary"])),
				"revision": int(gs.data["story_revision"])}
		_write(line)
		print("  [eval] %s r%d t%d ok=%s ms=%d" % [c["id"], rep, i, str(r["ok"]), ms])
