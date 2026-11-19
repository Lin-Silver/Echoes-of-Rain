extends "res://tests/test_round16_ui_loop.gd"
## Round 17 through the real game UI against the local MOCK gateway (a
## deterministic stand-in, not a model). What the player sees (Ling's line +
## the game's decision line + any choice), what runs, what is remembered and
## what the next request carries all come from the one structured decision.
## Runs only with EOR_GATEWAY_E2E=1 (mock on 127.0.0.1:8787).


## Like _talk, but answers the choice with `answer`: "no" (first option),
## "esc" (Esc), "yes" (second option). Returns the exchange and every line shown.
func _talk17(text: String, answer: String) -> Dictionary:
	var ling: Npc = bot.world.area.npcs["NPC_LING"]
	check(await bot.walk_to(ling.position.x + 10.0), "beside Ling")
	bot.world.player.input_override = null
	await bot._frames(2)
	await _key(KEY_E)
	check(await _raw_until(func() -> bool: return _box()._mode == "choice" and _box().awaiting_choice, 600), "her talk menu")
	await _key(KEY_DOWN)
	await _key(KEY_ENTER)
	check(await _raw_until(func() -> bool: return _box()._mode == "input", 600), "the text box")
	await _type(text)
	await _key(KEY_ENTER)
	var out := {"lines": [], "offer": ""}
	check(await _raw_until(func() -> bool: return _box()._mode == "line", 60 * 20), "a reply line")
	for i in 900:
		await get_tree().physics_frame
		if not _box().active:
			break
		if _box()._mode == "line":
			if out["lines"].is_empty() or out["lines"][-1] != _box()._text.text:
				out["lines"].append(_box()._text.text)
			_box()._advance.emit()
		elif _box()._mode == "choice" and _box().awaiting_choice:
			out["offer"] = _box()._text.text
			match answer:
				"esc":
					await _key(KEY_ESCAPE)
				"yes":
					await _key(KEY_DOWN)
					await _key(KEY_ENTER)
				_:
					await _key(KEY_ENTER)
			answer = "no"
		elif _box()._mode == "input":
			await _key(KEY_ESCAPE)
	check(await _raw_until(func() -> bool: return not _box().active, 600), "the talk is over")
	out["last"] = _box().last_ai.duplicate(true)
	print("  [ui17] ", text, " -> lines=", out["lines"], " offer=", out["offer"], " decision_line=", out["last"].get("decision_line", ""))
	return out


func _promises() -> Array:
	return GameState.npc("NPC_LING")["memories"].filter(func(m: Dictionary) -> bool: return m["kind"] == "promise")


func test_ui_refusal_ends_it() -> void:
	if not _enabled():
		return
	await _town()
	var ex := await _talk17("go into the mine and bring him back", "yes")
	eq(ex["offer"], "", "a refusal offers nothing to confirm")
	check(ex["lines"].has(ex["last"]["decision_line"]), "the decision line was shown to the player")
	eq(ex["last"]["decision_line"], tr("AI_DECISION_DECLINE") % tr(WorldRegistry.npc("NPC_LING")["name_key"]), "decision line: did not agree")
	eq(GameState.npc("NPC_LING").get("action_plan"), null, "no plan")
	eq(_promises(), [], "no promise")
	bot.auto_answer = true
	check(await bot.use_id("to_archive"), "the fixed story goes on: the archive door")
	check(await bot.wait_area("archive"), "in the archive")
	await _stop()


func test_ui_counter_no_esc_yes() -> void:
	if not _enabled():
		return
	await _town()
	var ex := await _talk17("go to the forest and find him", "no")
	check(ex["offer"] != "", "the other suggestion is offered, in the game's words: %s" % ex["offer"])
	eq(GameState.npc("NPC_LING").get("action_plan"), null, "No: nothing runs")
	eq(_promises(), [], "No: nothing remembered as a promise")
	ex = await _talk17("go to the forest and find him", "esc")
	eq(GameState.npc("NPC_LING").get("action_plan"), null, "Esc: nothing runs")
	eq(_promises(), [], "Esc: nothing remembered")
	ex = await _talk17("go to the forest and find him", "yes")
	check(ex["last"]["counter_taken"], "Yes: the suggestion is taken")
	var plan: Dictionary = GameState.npc("NPC_LING")["action_plan"]
	eq(plan["steps"].map(func(s: Dictionary) -> String: return String(s["action_id"]) + ":" + String(s["target_id"])),
		["MOVE_TO_KNOWN_LOCATION:TOWN_LIBRARY", "ASK_KNOWN_NPC:NPC_QI"], "her plan is the suggestion, not the forest request")
	check(await _until(func() -> bool: return String(GameState.npc("NPC_LING")["action_plan"]["status"]) == "completed", 60 * 60), "she carries it out")
	await _stop()


func test_ui_appointment_esc_then_yes_and_reload() -> void:
	if not _enabled():
		return
	await _town()
	var ex := await _talk17("tomorrow morning the bell tower road together", "esc")
	check(ex["offer"] != "", "an accepted appointment is offered")
	eq(_promises(), [], "Esc: not recorded")
	ex = await _talk17("tomorrow morning the bell tower road together", "yes")
	eq(_promises().size(), 1, "Yes: recorded once")
	await _restart()
	ex = await _talk17("hello", "no")
	var sent: Array = ex["last"]["request"]["context"]["memory_summaries"]
	check(sent.any(func(m: Dictionary) -> bool: return m["kind"] == "promise" and m["summary"] == AiClient.promise_text(_promises()[0]["promise"]["steps"])),
		"after reload the next request carries it, in the confirmed scope only")
	await _stop()
