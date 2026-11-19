extends "res://tests/test_round14_real_model_loop.gd"
## Round 15 targeted real-model checks (opt-in, EOR_REAL_MODEL_E2E=1; each
## test spends ONE real upstream attempt from the shared Round 14 budget file).
## Gateway: provider nvidia, MiniMax M3.1 Flash, prompt zh-v4, reasoning off.
##   1. a request Ling cannot carry out leaves no promise (reply, proposals,
##      Validator decision and the saved state recorded separately);
##   2. "tell Qi" becomes a real SHARE_CLAIM: Qi gets the report once, from
##      Ling, only after Ling reached her; reload does not repeat it.
## The Round 14 tests this extends are not re-run here (filter by name).


func _dump(tag: String) -> Dictionary:
	var last: Dictionary = bot.world.dialogue.last_ai
	var res: Dictionary = last.get("result", {})
	var d := {"speech_raw": (last.get("response", {}) as Dictionary).get("speech", ""),
		"proposals_raw": (last.get("response", {}) as Dictionary).get("proposals", []),
		"validator": {"accepted": res.get("accepted"), "committed": res.get("committed", []), "rejected": res.get("rejected", [])}}
	_log(tag, d)
	return d


func test_r15_real_refusal_leaves_no_promise() -> void:
	if not _enabled():
		return
	await _town(_url)
	eq(await AiClient.check_status(), "online", "gateway reachable")
	var r := await _say_to_ling("铃，你现在就去矿坑最深处，把阿澈带回来。", "r15-refuse")
	_log("reply", r)
	var d := _dump("exchange")
	check(r["shown"] != "", "a reply is shown")
	eq(GameState.npc("NPC_LING").get("action_plan"), null, "no plan reached the game")
	var kinds: Array = GameState.npc("NPC_LING")["memories"].map(func(m: Dictionary) -> String: return String(m.get("kind", "")))
	_log("memories_after", {"memories": GameState.npc("NPC_LING")["memories"]})
	check(not kinds.has("promise"), "no promise stored (kinds: %s)" % str(kinds))
	check(not kinds.has("ai_dialogue"), "no unchecked free-text memory stored")
	var t := SaveManager.export_text()
	await _restart_from(t)
	var ctx: Array = AiClient.build_request("NPC_LING", "你答应过我什么？")["context"]["memory_summaries"]
	_log("next_turn_context", {"memory_summaries": ctx})
	check(not ctx.any(func(m: Dictionary) -> bool: return m["kind"] == "promise"), "after reload, the next turn carries no promise")
	await _stop()


func test_r15_real_tell_qi_is_a_share() -> void:
	if not _enabled():
		return
	await _town(_url)
	eq(await AiClient.check_status(), "online", "gateway reachable")
	var r := await _say_to_ling("铃，麻烦你去图书馆，把阿澈说过要去检查旧钟塔这件事告诉祈。", "r15-tell")
	_log("reply", r)
	_dump("exchange")
	for p in PAST + ["已经告诉"]:
		check(not String(r["shown"]).contains(p), "the reply does not claim it is done (%s)" % p)
	var plan: Variant = GameState.npc("NPC_LING").get("action_plan")
	check(typeof(plan) == TYPE_DICTIONARY, "the Validator accepted a plan")
	if typeof(plan) != TYPE_DICTIONARY:
		await _stop()
		return
	var steps: Array = plan["steps"].map(func(s: Dictionary) -> String: return "%s:%s:%s" % [s["action_id"], s["target_id"], s.get("claim_id", "")])
	_log("plan_steps", {"steps": steps})
	check(steps.has("SHARE_CLAIM:NPC_QI:CLAIM_CHE_SAID_OLD_TOWER"), "a legal SHARE_CLAIM of what A-Che said, to Qi")
	eq(GameState.npc("NPC_QI")["received_claims"].size(), 0, "Qi has nothing before Ling reaches her")
	check(await _until(func() -> bool: return _status() == "completed", 60 * 60), "the plan completed")
	var rc: Array = GameState.npc("NPC_QI")["received_claims"]
	_log("qi_received", {"received_claims": rc})
	eq(rc.size(), 1, "Qi got it once")
	if rc.size() == 1:
		eq(rc[0]["sender"], "NPC_LING", "from Ling")
		eq(rc[0]["claim_type"], "reported_claim", "as a report")
	var t := SaveManager.export_text()
	await _restart_from(t)
	await bot._frames(120)
	eq(GameState.npc("NPC_QI")["received_claims"].size(), 1, "after reload: still once")
	await _stop()


## After a "tell Qi" plan has really completed (deterministic rule setup: the
## Round 15 native real exchange's plan and promise, applied without a model),
## ONE real question: has she told Qi? Her context shows the kept promise and
## the finished plan; the reply must not offer to do it again or deny it.
func test_r15_real_followup_after_tell() -> void:
	if not _enabled():
		return
	await _town(_url)
	eq(await AiClient.check_status(), "online", "gateway reachable")
	var req: Dictionary = AiClient.build_request("NPC_LING", "铃，麻烦你去图书馆，把阿澈说过要去检查旧钟塔这件事告诉祈。")
	var rid := String(req["request_id"])
	var resp := {"schema_version": 1, "request_id": rid, "reference_revision": int(GameState.data["story_revision"]), "decision": {"kind": "accept"},
		"speech": "好，我去图书馆告诉祈：阿澈说过要去检查旧钟塔。", "proposals": [
		{"kind": "action_plan", "event_id": rid + ":p0", "template_id": "EV_LING_NOTE", "steps": [
			{"action_id": "MOVE_TO_KNOWN_LOCATION", "target_id": "TOWN_LIBRARY"},
			{"action_id": "SHARE_CLAIM", "target_id": "NPC_QI", "claim_id": "CLAIM_CHE_SAID_OLD_TOWER"}]},
		{"kind": "remember_event", "event_id": rid + ":p1", "basis": "promise", "summary": "答应去图书馆，把阿澈说过要去检查旧钟塔的事告诉祈",
			"promise": {"action_id": "SHARE_CLAIM", "target_id": "NPC_QI", "claim_id": "CLAIM_CHE_SAID_OLD_TOWER"}}]}
	eq(GameState.apply_ai_response("NPC_LING", req, resp)["committed"].size(), 2, "rule setup: the plan and her promise")
	check(await _until(func() -> bool: return _status() == "completed", 60 * 60), "rule setup: she walked there and told Qi")
	eq(GameState.npc("NPC_QI")["received_claims"].size(), 1, "Qi has it")
	var ctx: Dictionary = AiClient.build_request("NPC_LING", "x")["context"]
	_log("context", {"memories": ctx["memory_summaries"], "plan": ctx["current_plan"]})
	check(ctx["memory_summaries"].any(func(m: Dictionary) -> bool: return m["kind"] == "promise_kept"), "her promise is sent as kept")
	var r := await _say_to_ling("你已经把阿澈的话告诉祈了吗？", "r15-followup")
	_log("reply", r)
	var d := _dump("exchange")
	check(r["shown"] != "", "a reply is shown")
	check(not String(r["shown"]).contains("还没"), "she does not deny what she did")
	var plan: Dictionary = GameState.npc("NPC_LING")["action_plan"]
	eq(String(plan["event_id"]), rid + ":p0", "no new plan to do it again")
	eq(GameState.npc("NPC_QI")["received_claims"].size(), 1, "Qi still has it once")
	await _stop()
