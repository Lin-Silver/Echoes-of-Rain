extends "res://tests/test_playthrough.gd"
## Round 20 full-flow AI evaluation (NOT part of the test suite: the runner
## only picks up test_*.gd). The PlaythroughBot plays the real World from a
## new game to the end of chapter one (warrior: town -> forest -> rainy night
## -> archive -> Gu -> tower -> rescue -> Warden -> resolution -> epilogue),
## and at each stage free-talks with the NPCs there exactly as a player does:
## walk up, press E, pick the free-talk option by its label, type, Enter, read
## the reply, answer any confirmation the game asks, go on. Lines come from
## gateway/eval/zh_flow_script_v1.json (the same for every combination);
## free follow-ups are generated per label from the NPC's previous reply.
## One JSON line per exchange goes to --out; the gateway's own eval log holds
## the exact upstream messages, raw model text, usage and timing (joined on
## request_id by tools/ai_flow_report.py). Real time (no --fixed-fps): the
## client's HTTP timeouts must run on the wall clock while a model answers.
## Launched by ai_flow_run.gd.

var spec: Dictionary = {}
var stops := {}
var out_path := ""
var label := ""
var turn_timeout_ms := 200000
var rng := RandomNumberGenerator.new()
var _last_request_id := ""
var _ff := ""  # tr("DIALOGUE_FREE_TALK")
const READ_MS := 4000
var _last_reply_ms := -100000


func setup(script_path: String, out: String, run_label: String, seed_text: String) -> void:
	spec = JSON.parse_string(FileAccess.get_file_as_string(script_path))
	for s in spec["stops"]:
		stops[String(s["id"])] = s
	out_path = out
	label = run_label
	rng.seed = hash(seed_text if seed_text != "" else run_label)
	current = "ai_flow:" + run_label


func _write(line: Dictionary) -> void:
	var f := FileAccess.open(out_path, FileAccess.READ_WRITE) if FileAccess.file_exists(out_path) else FileAccess.open(out_path, FileAccess.WRITE)
	f.seek_end()
	f.store_line(JSON.stringify(line))
	f.close()


func _note(kind: String, extra: Dictionary = {}) -> void:
	var d := {"label": label, "kind": kind, "t": Time.get_datetime_string_from_system(), "frames": bot.frames if bot else 0,
		"area": String(GameState.data["player"].get("area", ""))}
	d.merge(extra)
	_write(d)
	print("  [flow] ", kind, " ", JSON.stringify(extra).left(200))


# --- The route ---------------------------------------------------------------

func run_flow(gateway: String) -> void:
	_ff = tr("DIALOGUE_FREE_TALK")
	await _new_run(false)
	Settings.values["ai_enabled"] = true
	Settings.values["gateway_url"] = gateway
	# R20b: the script names the game language (zh_CN default, en for the English script).
	var loc := String(spec.get("locale", "zh_CN"))
	Settings.values["locale"] = loc
	TranslationServer.set_locale(loc)
	_ff = tr("DIALOGUE_FREE_TALK")
	AiClient._token = ""
	var status: String = await AiClient.check_status()
	_note("start", {"gateway_status": status, "provider": AiClient.provider, "timeout_sec": AiClient.timeout_sec})
	turn_timeout_ms = int((AiClient.timeout_sec + 20.0) * 1000.0)
	await _town_intro("WARRIOR", false)
	for s in ["A1", "A2", "A3", "A4"]:
		await _stop(s)
	await _forest(false, "bridge")
	await _visit_li("B1")
	for s in ["B2", "B3"]:
		await _stop(s)
	await _s04_library([0, 0])
	await _archive(true)
	await _gu([0, 0], true)
	for s in ["C1", "C2", "C3", "C4"]:
		await _stop(s)
	reunion_choice = 0
	c31_choices = [0, 0]
	tell_ling = true
	expect_path = ""  # with a live model the C31 path may differ: recorded, not asserted
	await _tower([])
	_note("end", {"route_check_failures": failures, "deaths": bot.deaths, "game_minutes": bot.frames / 3600.0,
		"flags": GameState.data["world"]["flags"].keys().filter(func(k: String) -> bool: return GameState.data["world"]["flags"][k]),
		"trust": _trusts(), "evidence": GameState.data["world"]["evidence_ids"]})
	await _end_run()


## Hooks into the inherited route: A-Che before the Warden (in the bay after the
## rescue) and after it; everyone in town after the epilogue.
func _core_fight() -> void:
	await _stop("D1")
	await super._core_fight()
	await _stop("E1")


## The tower interior as in test_playthrough, but a player's route: if an
## accepted AI plan sent A-Che away after the rescue, Lian does not wait for
## him in the watch room (the inherited test asserts he stays). Same actions
## otherwise; checks are recorded, never fatal.
func _tower_interior(wrong_tune: bool, wrong_gate: bool) -> void:
	check(await bot.use_id("stair_grate"), "stair grate")
	check(await bot.use_id("receiver"), "receiver before reading the records")
	check(await bot.use_id("timing_record_a"), "timing record A")
	check(await bot.use_id("timing_record_b"), "timing record B")
	check(await bot.use_id("receiver", [1]), "tune to the 20 s second layer")
	check(GameState.has_flag("E_T_VERIFIED"), "E_T verified")
	check(await bot.walk_to(bot.tile_x(46)), "down the stairs into the bay")
	await bot.wait_idle()
	check(await bot.use_id("safety_door"), "read the safety door plate")
	check(await bot.use_id("aux_breaker"), "cut the auxiliary load")
	check(await bot.use_id("gate_lower"), "lower gate")
	check(await bot.bay_climb_upper_gate(), "up the platforms to the upper gate")
	check(await bot.use_id("gate_upper"), "upper gate")
	check(await bot.bay_leave_platform(), "down from the platform")
	check(await bot.walk_to(bot.tile_x(72)), "through the open door")
	await bot.wait_idle()
	check(GameState.has_flag("RESCUE_5"), "C24 committed")
	await _core_fight()
	var che: Npc = bot.world.area.npcs.get("NPC_CHE")
	_note("after_boss", {"che_location": String(GameState.npc("NPC_CHE")["location_id"]), "che_body_here": che != null})
	check(await bot.walk_to(bot.tile_x(20)), "back up to the watch room")
	if che != null and is_instance_valid(che):
		var target: float = bot.world.area.location_x("NPC_CHE", "TOWER_WATCH_ROOM")
		for i in 60 * 60:
			if not is_instance_valid(che) or absf(che.position.x - target) < 4.0:
				break
			await bot._frames(1)
		if bot.world.area.npcs.has("NPC_CHE"):
			check(await bot.use_npc("NPC_CHE"), "talk to A-Che: Lian tells him in person")
	check(await bot.use_id("to_forecourt"), "out through the hatch")


func _epilogue() -> void:
	await super._epilogue()
	for s in ["F1", "F2", "F3", "F4", "F5"]:
		await _stop(s)


## Back into the forest after F04 to talk to Li where she watches the collector.
func _visit_li(stop_id: String) -> void:
	check(await bot.use_id("to_forest"), "back to the forest for Li")
	check(await bot.wait_area("forest"), "forest again")
	await _stop(stop_id)
	await bot.walk_to(bot.tile_x(98))
	check(await bot.use_id("to_town"), "forest exit after Li")
	check(await bot.wait_area("town"), "town after Li")


func _trusts() -> Dictionary:
	var t := {}
	for n in SaveCodec.NPC_IDS:
		t[n] = int(GameState.npc(n)["trust_hidden"])
	return t


# --- Keyboard, like a player ---------------------------------------------------

func _key(code: Key, unicode: int = 0) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.unicode = unicode
	e.pressed = true
	Input.parse_input_event(e)
	await get_tree().physics_frame
	var u := e.duplicate()
	u.pressed = false
	u.unicode = 0
	Input.parse_input_event(u)
	await get_tree().physics_frame


## Types character by character; very long text is pasted (as a player would
## paste a paragraph), then the caret is put at the end.
func _type(text: String) -> void:
	var box := _box()
	if text.length() > 80:
		box._input.text = text.left(AiClient.MAX_TEXT)
		box._input.caret_column = box._input.text.length()
		await get_tree().physics_frame
		return
	for i in text.length():
		var c := text.substr(i, 1)
		await _key(KEY_NONE if c != " " else KEY_SPACE, c.unicode_at(0))


func _box() -> DialogueBox:
	return bot.world.dialogue


func _frames_raw(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


# --- One stop: open free talk with an NPC, say the lines ---------------------------

func _stop(id: String) -> void:
	var st: Dictionary = stops[id]
	var npc := String(st["npc"])
	var lines: Array = st["lines"]
	var total: int = lines.size() + int(st.get("free_followups", 0))
	bot.auto_answer = true
	await bot.wait_idle()
	var opened := false
	var last_reply := ""
	_note("stop_begin", {"stop": id, "npc": npc, "npc_location": String(GameState.npc(npc)["location_id"])})
	for i in total:
		var line: Dictionary = lines[i] if i < lines.size() else {"text": _followup(id, i, last_reply), "tags": ["free_followup"], "expect": {}}
		if not opened:
			var why := await _open_free_talk(npc, id)
			opened = why == ""
			if not opened:
				for j in range(i, total):
					var lj: Dictionary = lines[j] if j < lines.size() else {"text": "", "tags": ["free_followup"]}
					_write({"label": label, "kind": "turn", "stop": id, "phase": st["phase"], "npc": npc, "idx": j, "tags": lj.get("tags", []),
						"compare": lj.get("compare", ""), "expect": lj.get("expect", {}), "player_text": lj["text"], "ok": false, "error": "not_talkable:" + why})
				break
		var ex := await _say(st, i, line)
		last_reply = String(ex.get("reply", ""))
		opened = bool(ex.get("still_open", false))
	if opened:
		await _key(KEY_ESCAPE)
		for i in 600:
			if not _box().active:
				break
			if _box()._mode == "line":
				_box()._advance.emit()
			await get_tree().physics_frame
	bot.auto_answer = true
	await bot.wait_idle()
	_note("stop_end", {"stop": id})


## A seeded follow-up that reacts to the NPC's last words.
func _followup(id: String, i: int, last_reply: String) -> String:
	var tpl: Array = spec["followup_templates"]
	rng.seed = hash("%s|%s|%d" % [label, id, i])
	var t := String(tpl[rng.randi_range(0, tpl.size() - 1)])
	var q := last_reply.replace("\n", "").strip_edges()
	q = q.substr(q.find("）") + 1) if q.begins_with("（") else q
	var en := String(spec.get("locale", "zh_CN")) == "en"
	q = q.left(28 if en else 10) if q != "" else ("that" if en else "这个")
	return t.replace("{q}", q)


## Walks to the NPC, presses E and drives the menu to the free-talk text box.
## Story scenes that E starts instead are played through (lines advanced,
## story choices take the first option, logged). "" = the text box is open.
func _open_free_talk(npc: String, stop_id: String) -> String:
	for attempt in 4:
		if not is_instance_valid(bot.world) or not bot.world.area.npcs.has(npc):
			return "no_body_in_area"
		var n: Npc = bot.world.area.npcs[npc]
		await bot.wait_idle()
		for k in 60 * 40:  # an NPC on its way somewhere: wait until it stands (as a player would)
			if not n.is_walking():
				break
			await bot._frames(1)
		# Stand on the NPC's own interactable (as bot.use does); if a nearby
		# object (notice board, panel) wins the E target, step a little aside.
		var x0: float = n.interactable.global_position.x
		# A companion follows Lian: go where no device or door is in reach,
		# stop, and let her catch up (as a player would to talk to her).
		if is_companion_npc(npc):
			await bot.walk_to(_quiet_x(bot.player().position.x), 8.0)
			bot.player().input_override = null
			for k in 240:
				await bot._frames(1)
				if bot.player().interact_target == n.interactable:
					break
		for off in [0.0, -14.0, 14.0, -26.0, 26.0, -64.0, 64.0]:
			if bot.player().interact_target == n.interactable:
				break
			if is_companion_npc(npc):
				continue
			if not await bot.walk_to(x0 + off, 6.0):
				continue
			bot.player().input_override = null
			for k in 120:
				await bot._frames(1)
				if bot.player().interact_target == n.interactable:
					break
			if bot.player().interact_target == n.interactable:
				break
		if bot.player().interact_target != n.interactable:
			_note("open_retry", {"stop": stop_id, "npc": npc, "why": "target", "got": str(bot.player().interact_target), "walking": n.is_walking()})
			continue
		bot.auto_answer = false
		await _key(KEY_E)
		var r := await _drive_to_input(stop_id, npc)
		if r == "input":
			return ""
		_note("open_retry", {"stop": stop_id, "npc": npc, "why": r})
		bot.auto_answer = true
		if r == "menu":
			var m: Node = bot.world._menu
			if is_instance_valid(m):
				m.close()
			await bot._frames(3)
	return "no_free_talk_option"


## Nearest x (32 px steps) with no interactable within 140 px.
func _quiet_x(from_x: float) -> float:
	var xs: Array = []
	for it in bot.world.area.interactables.values():
		if is_instance_valid(it):
			xs.append(it.global_position.x)
	for d in range(0, 3000, 32):
		for x in [from_x - d, from_x + d]:
			if x < 64.0:
				continue
			if xs.all(func(ix: float) -> bool: return absf(ix - x) > 140.0):
				return x
	return from_x


func is_companion_npc(npc: String) -> bool:
	return bot.world.has_method("is_companion") and bot.world.is_companion(npc)


func _drive_to_input(stop_id: String, npc: String) -> String:
	var t0 := Time.get_ticks_msec()
	var started := false
	while Time.get_ticks_msec() - t0 < 60000:
		await get_tree().physics_frame
		var box := _box()
		if not box.active:
			if started or Time.get_ticks_msec() - t0 > 1500:
				return "menu" if is_instance_valid(bot.world._menu) and bot.world._menu.visible else "closed"
			continue
		started = true
		match box._mode:
			"line":
				if box._typing_tween and box._typing_tween.is_running():
					box._typing_tween.kill()
				_note("story_line", {"stop": stop_id, "npc": npc, "speaker": box._speaker.text, "text": box._text.text})
				box._advance.emit()
				await _frames_raw(2)
			"choice":
				if not box.awaiting_choice:
					continue
				var labels: Array = []
				for b in box._choices.get_children():
					labels.append(String(b.text))
				var idx := labels.find(_ff)
				if idx < 0:
					_note("story_choice", {"stop": stop_id, "npc": npc, "labels": labels, "picked": 0})
					idx = 0
				for k in idx:
					await _key(KEY_DOWN)
				await _key(KEY_ENTER)
				await _frames_raw(2)
			"input":
				if box.awaiting_text:  # a story text prompt (S04 own words): answer nothing
					await _key(KEY_ESCAPE)
				elif box._input.visible:
					return "input"
	return "stuck"


func _snap(npc: String) -> Dictionary:
	var n: Dictionary = GameState.npc(npc)
	var p: Variant = n.get("action_plan")
	return {"trust": int(n["trust_hidden"]), "memories": n["memories"].size(), "revision": GameState.story_revision(),
		"location": String(n["location_id"]),
		"plan": {"status": String(p["status"]), "steps": p["steps"].map(func(s: Dictionary) -> String: return "%s:%s:%s" % [s["action_id"], s["target_id"], s.get("status", "")])} if typeof(p) == TYPE_DICTIONARY else null}


## Types one line, waits for the reply on screen (the player's real wait),
## then plays the game's decision lines and answers its offers: a promise
## confirmation with line.confirm, a counter-offer with line.counter (both
## default 0 = the game's own default "no", so an NPC's unscripted suggestion
## never changes the route between combinations). Returns {reply, still_open}.
func _say(st: Dictionary, i: int, line: Dictionary) -> Dictionary:
	var npc := String(st["npc"])
	var before := _snap(npc)
	var mem_before: int = before["memories"]
	var text := String(line["text"])
	# A player reads the reply before typing the next line (and the gateway
	# allows 12 calls a minute per session): at least READ_MS after the last reply.
	while Time.get_ticks_msec() - _last_reply_ms < READ_MS:
		await get_tree().physics_frame
	await _type(text)
	var t0 := Time.get_ticks_msec()
	await _key(KEY_ENTER)
	var box := _box()
	while Time.get_ticks_msec() - t0 < turn_timeout_ms and box.active and box._mode != "line":
		await get_tree().physics_frame
	var wait_ms := Time.get_ticks_msec() - t0
	_last_reply_ms = Time.get_ticks_msec()
	var rec := {"label": label, "kind": "turn", "stop": st["id"], "phase": st["phase"], "npc": npc, "idx": i, "tags": line.get("tags", []),
		"compare": line.get("compare", ""), "expect": line.get("expect", {}), "player_text": text, "wait_ms": wait_ms, "before": before}
	if box._mode != "line":
		rec["ok"] = false
		rec["error"] = "no_reply_on_screen" if box.active else "talk_closed"
		_write(rec)
		return {"reply": "", "still_open": false}
	if box._typing_tween and box._typing_tween.is_running():
		box._typing_tween.kill()
	var reply := box._text.text
	var speaker := box._speaker.text
	var last: Dictionary = box.last_ai
	var rid := String(last.get("request", {}).get("request_id", "")) if not last.is_empty() else ""
	var fresh := rid != "" and rid != _last_request_id
	rec["reply_shown"] = reply
	rec["speaker"] = speaker
	rec["ok"] = fresh and reply != tr("AI_UNAVAILABLE")
	rec["error"] = "" if rec["ok"] else ("ai_unavailable" if reply == tr("AI_UNAVAILABLE") else "stale_or_missing_request")
	if fresh:
		_last_request_id = rid
		var res: Dictionary = last.get("result", {})
		var c: Dictionary = last["request"]["context"]
		rec["request_id"] = rid
		rec["response"] = last.get("response", {})
		rec["applied"] = {"accepted": res.get("accepted", false), "reason": String(res.get("reason", "")), "decision": String(res.get("decision", "")),
			"committed": res.get("committed", []), "rejected": res.get("rejected", []), "speech_blocked": res.get("speech_blocked", false),
			"speech": String(res.get("speech", ""))}
		rec["context"] = {"known_claim_ids": c.get("known_claim_ids", []), "heard": c.get("heard_claims", []), "world_event_ids": c.get("world_event_ids", []),
			"memory_kinds": c.get("memory_summaries", []).map(func(m: Dictionary) -> String: return String(m.get("kind", ""))),
			"memory_texts": c.get("memory_summaries", []).map(func(m: Dictionary) -> String: return String(m.get("summary", ""))),
			"band": c.get("relationship_band", ""), "templates": c.get("allowed_template_ids", []), "plan": c.get("current_plan", null),
			"share": c.get("share_candidates", []), "location": c.get("location_id", "")}
	box._advance.emit()
	await _frames_raw(2)
	var game_lines: Array = []
	var offers: Array = []
	var still_open := false
	var t1 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t1 < 60000:
		await get_tree().physics_frame
		if not box.active:
			break
		if box._mode == "input" and box._input.visible and not box.awaiting_text:
			still_open = true
			break
		if box._mode == "line":
			if box._typing_tween and box._typing_tween.is_running():
				box._typing_tween.kill()
			game_lines.append(box._text.text)
			box._advance.emit()
			await _frames_raw(2)
		elif box._mode == "choice" and box.awaiting_choice:
			var labels: Array = []
			for b in box._choices.get_children():
				labels.append(String(b.text))
			var is_counter := labels.has(tr("AI_COUNTER_TAKE"))
			var pick := int(line.get("counter", 0)) if is_counter else int(line.get("confirm", 0))
			offers.append({"text": box._text.text, "labels": labels, "picked": pick})
			for k in pick:
				await _key(KEY_DOWN)
			await _key(KEY_ENTER)
			await _frames_raw(2)
	rec["game_lines"] = game_lines
	rec["offers"] = offers
	if fresh:
		rec["confirmed"] = box.last_ai.get("confirmed", [])
		rec["counter_taken"] = box.last_ai.get("counter_taken", false)
	var after := _snap(npc)
	after["new_memories"] = GameState.npc(npc)["memories"].slice(mem_before).map(func(m: Dictionary) -> Dictionary:
		return {"kind": String(m.get("kind", "")), "summary": String(m.get("summary", ""))})
	rec["after"] = after
	_write(rec)
	print("  [turn] %s/%d %s ok=%s %dms :: %s" % [st["id"], i, npc, str(rec["ok"]), wait_ms, reply.left(60)])
	return {"reply": reply, "still_open": still_open}
