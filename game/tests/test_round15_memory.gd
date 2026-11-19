extends "res://tests/epilogue_case.gd"
## Round 15: a model memory is stored only with a basis the game can check,
## and "ask Qi" and "tell Qi" are different, verifiable behaviours.
## Offline replay of the real Round 14 Chrome sample (fixtures/
## r14_refusal_call.json): Ling refused the deepest-mine request, yet the
## Round 14 game stored "答应璃安去矿坑最深处找阿澈（还没做）" as her memory.
## Rule setup (labelled): the early town of the Round 14 loops.

const RF := "res://tests/fixtures/r14_refusal_call.json"


func _sample() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(RF))


func _early_town() -> void:
	SaveManager.delete_all()
	GameState.new_game()
	var ops: Array = [{"op": "set_flag", "key": "CLASS_2"}, {"op": "set_player", "key": "class_id", "value": "WARRIOR"},
		{"op": "set_flag", "key": "MEET_LING"}, {"op": "meet_npc", "npc": "NPC_LING"}, {"op": "meet_npc", "npc": "NPC_QI"},
		{"op": "set_flag", "key": "ARRIVAL_NOTICE_SEEN"}, {"op": "set_flag", "key": "C01_STALL_SEEN"},
		{"op": "set_flag", "key": "QUEST_INVESTIGATIONS_OPEN"}, {"op": "set_flag", "key": "S04_INVITED"}, {"op": "set_flag", "key": "S04_DECLINED"},
		{"op": "npc_location", "npc": "NPC_LING", "location": "TOWN_NOTICE_BOARD"}]
	check(GameState.commit("SETUP", ops, "story", false), "rule setup: early town")


## The recorded request/response, re-addressed to this state (same request
## id and text; the revision the state really has). Optionally the recorded
## proposal is replaced, to replay the other bases a model could have sent.
func _replay(proposals: Variant = null) -> Dictionary:
	var smp := _sample()
	var req: Dictionary = AiClient.build_request("NPC_LING", String(smp["request"]["player_text"]))
	req["request_id"] = String(smp["request"]["request_id"])
	var resp: Dictionary = (smp["response"] as Dictionary).duplicate(true)
	resp["reference_revision"] = int(GameState.data["story_revision"])
	if proposals != null:
		resp["proposals"] = proposals
	return GameState.apply_ai_response("NPC_LING", req, resp)


func _mems() -> Array:
	return GameState.npc("NPC_LING")["memories"]


func _reload() -> void:
	var t := SaveManager.export_text()
	GameState.new_game()
	check(SaveManager.import_text(t)["ok"], "save and load")


func test_recorded_refusal_leaves_no_promise() -> void:
	_early_town()
	var r := _replay()
	check(r["accepted"], "the response itself is accepted (speech shown)")
	eq(r["speech"], String(_sample()["response"]["speech"]), "her refusal is shown as said")
	eq(r["rejected"].map(func(x: Dictionary) -> String: return String(x["reason"])), ["memory_basis_missing"], "the memory without a basis is refused")
	eq(_mems().size(), 0, "no memory stored (Round 14 stored the promise)")
	eq(GameState.npc("NPC_LING").get("action_plan"), null, "no plan")
	_reload()
	eq(_mems().size(), 0, "after save/load: still none")
	var nxt: Dictionary = AiClient.build_request("NPC_LING", "你还记得刚才的事吗？")
	eq(nxt["context"]["memory_summaries"], [], "the next turn's context carries no promise")


func test_refusal_as_promise_is_refused_and_as_her_words_is_her_request() -> void:
	_early_town()
	var rid := String(_sample()["request"]["request_id"])
	var as_promise := [{"kind": "remember_event", "event_id": rid + ":p0", "basis": "promise", "summary": "答应璃安去矿坑最深处找阿澈（还没做）",
		"promise": {"action_id": "MOVE_TO_KNOWN_LOCATION", "target_id": "MINE_CAMP"}}]
	var r := _replay(as_promise)
	eq(r["rejected"][0]["reason"], "promise_location_not_allowed", "a promise to go where she cannot go is refused")
	eq(_mems().size(), 0, "nothing stored")
	_early_town()
	var as_words := [{"kind": "remember_event", "event_id": rid + ":p0", "basis": "player_said", "summary": "答应璃安去矿坑最深处找阿澈（还没做）"}]
	r = _replay(as_words)
	eq(r["committed"].size(), 1, "her words are kept")
	var m: Dictionary = _mems()[0]
	eq(m["kind"], "player_request", "kind: Lian's request")
	eq(m["summary"], String(_sample()["request"]["player_text"]), "the stored text is Lian's own words, not the model's 'promised' paraphrase")
	eq(m["source"], rid, "traceable to the request")
	_reload()
	var nxt: Dictionary = AiClient.build_request("NPC_LING", "你答应过我什么？")
	eq(nxt["context"]["memory_summaries"].map(func(x: Dictionary) -> String: return String(x["kind"])), ["player_request"], "next turn: a request, not a promise")


func test_a_real_promise_is_kept_and_recalled() -> void:
	_early_town()
	var req: Dictionary = AiClient.build_request("NPC_LING", "我们说好了，明天早上一起去钟塔路看看，好吗？")
	var resp := {"schema_version": 1, "request_id": req["request_id"], "reference_revision": int(GameState.data["story_revision"]), "decision": {"kind": "accept"},
		"speech": "好。明天早上，钟塔路，我记下来了。",
		"proposals": [{"kind": "remember_event", "event_id": String(req["request_id"]) + ":p0", "basis": "promise",
			"summary": "答应了明天早上和璃安一起去钟塔路（还没做）", "promise": {"action_id": "MOVE_TO_KNOWN_LOCATION", "target_id": "TOWN_BELL_TOWER_ROAD"}}]}
	var r := GameState.apply_ai_response("NPC_LING", req, resp)
	# R16: without a plan an appointment is the player's to confirm (the
	# dialogue box asks); nothing is stored by the model alone.
	eq(r["committed"].size(), 0, "not stored by the model alone (R16)")
	eq(r["confirm"].size(), 1, "offered to the player to confirm")
	check(GameState.confirm_promise(r["confirm"][0]), "the player confirms it")
	eq(_mems()[0]["kind"], "promise", "kind: promise")
	eq(_mems()[0]["promise"]["steps"][0]["target_id"], "TOWN_BELL_TOWER_ROAD", "with the checked action")
	_reload()
	var nxt: Dictionary = AiClient.build_request("NPC_LING", "你还记得刚才我们约好了什么吗？")
	eq(nxt["context"]["memory_summaries"][0]["kind"], "promise", "turn 2: recalled as her promise")
	eq(nxt["context"]["memory_summaries"][0]["summary"], AiClient.promise_text(_mems()[0]["promise"]["steps"]), "in the game's own words (R16), not the model's text")


## Superseded in Round 16 (QA: a step-matching rule let an older plan, or a
## mere arrival, mark a promise kept). An R15-shaped promise without a binding
## is now judged only by the plan of its own request; with any other plan it
## is unverified ("legacy"). The full lifecycle is in test_round16_memory.gd.
func test_a_kept_promise_is_sent_as_kept() -> void:
	_early_town()
	var m := {"event_id": "x:p1", "summary": "答应去图书馆告诉祈（还没做）", "kind": "promise", "source": "x",
		"promise": {"action_id": "MOVE_TO_KNOWN_LOCATION", "target_id": "TOWN_LIBRARY", "claim_id": ""}}
	GameState.data["npcs"]["NPC_LING"]["memories"].append(m)
	GameState.data["npcs"]["NPC_LING"]["action_plan"] = {"event_id": "older:p0", "status": "completed",
		"steps": [{"action_id": "MOVE_TO_KNOWN_LOCATION", "target_id": "TOWN_LIBRARY", "claim_id": "", "status": "committed"}]}
	eq(AiClient.memory_kind(GameState.data, "NPC_LING", m), "legacy", "another request's plan cannot keep it (was promise_kept)")
	GameState.data["npcs"]["NPC_LING"]["action_plan"] = null
	eq(AiClient.memory_kind(GameState.data, "NPC_LING", m), "legacy", "no plan: unverified")


func test_event_memory_needs_a_known_source() -> void:
	_early_town()
	# A meeting that really happened (the op NpcDirector commits after an ASK).
	check(GameState.commit("T:PLAN:s1", [{"op": "remember", "npc": "NPC_LING", "event_id": "T:PLAN:s1:a", "summary": "Talked with NPC_QI.", "kind": "npc_contact"}], "ai", false),
		"rule setup: Ling met Qi")
	var req: Dictionary = AiClient.build_request("NPC_LING", "你见过祈了吗？")
	var rev := int(GameState.data["story_revision"])
	var ok := {"schema_version": 1, "request_id": req["request_id"], "reference_revision": rev, "decision": {"kind": "accept"}, "speech": "见过了。",
		"proposals": [{"kind": "remember_event", "event_id": String(req["request_id"]) + ":p0", "basis": "event", "summary": "在图书馆见过祈。", "source_event_id": "T:PLAN:s1:a"}]}
	var r0 := GameState.apply_ai_response("NPC_LING", req, ok)
	# R16: an event id proves only itself; her meeting is already her memory,
	# so the model's text resting on it adds nothing and is not stored.
	eq(r0["committed"].size(), 0, "a model text resting on her own memory is not stored (R16)")
	eq(r0["rejected"][0]["reason"], "already_remembered", "already remembered")
	req = AiClient.build_request("NPC_LING", "你问过顾了吗？")
	var bad := {"schema_version": 1, "request_id": req["request_id"], "reference_revision": int(GameState.data["story_revision"]), "decision": {"kind": "accept"}, "speech": "嗯。",
		"proposals": [{"kind": "remember_event", "event_id": String(req["request_id"]) + ":p0", "basis": "event", "summary": "问过顾了。", "source_event_id": "T:NEVER:s1:a"}]}
	var r := GameState.apply_ai_response("NPC_LING", req, bad)
	eq(r["rejected"][0]["reason"], "event_not_known", "an event that never happened is refused")
	var kinds: Array = AiClient.build_request("NPC_LING", "x")["context"]["memory_summaries"].map(func(x: Dictionary) -> String: return String(x["kind"]))
	eq(kinds, ["npc_contact"], "the context has the meeting itself (and nothing else)")


func test_legacy_free_text_memory_in_an_old_save_is_kept_but_marked_unverified() -> void:
	_early_town()
	# What the Round 14 build stored (the old save is not changed on load).
	var old: Dictionary = _sample()["stored_memories_round14"][0]
	GameState.data["npcs"]["NPC_LING"]["memories"].append(old.duplicate())
	GameState.data["npcs"]["NPC_LING"]["memory_event_ids"].append(String(old["event_id"]))
	_reload()
	eq(_mems()[0]["kind"], "ai_dialogue", "the old memory is loaded unchanged")
	eq(_mems()[0]["summary"], String(old["summary"]), "with its text")
	var ctx: Array = AiClient.build_request("NPC_LING", "你答应过我什么？")["context"]["memory_summaries"]
	eq(ctx[0]["kind"], "legacy", "sent as an unverified old record, never as a promise")


## --- ask and tell: two verifiable behaviours ------------------------------

func _world() -> void:
	_early_town()
	Settings.values["gateway_url"] = "http://127.0.0.1:9"
	GameState.data["player"]["area"] = "town"
	GameState.data["player"]["position"] = []
	GameState.data["player"]["spawn_tag"] = "x:1000"
	bot = PlaythroughBot.new()
	bot.auto_answer = true
	add_child(bot)
	await bot.start_world()
	await bot.wait_idle()


func _plan_reply(text: String, steps: Array) -> Dictionary:
	var req: Dictionary = AiClient.build_request("NPC_LING", text)
	var resp := {"schema_version": 1, "request_id": req["request_id"], "reference_revision": int(GameState.data["story_revision"]), "decision": {"kind": "accept"},
		"speech": "好。", "proposals": [{"kind": "action_plan", "event_id": String(req["request_id"]) + ":p0", "template_id": "EV_LING_NOTE", "steps": steps}]}
	var r := GameState.apply_ai_response("NPC_LING", req, resp)
	r["request"] = req
	return r


func _status() -> String:
	var p: Variant = GameState.npc("NPC_LING").get("action_plan")
	return String(p["status"]) if typeof(p) == TYPE_DICTIONARY else ""


func test_share_candidates_are_what_she_may_pass_on() -> void:
	_early_town()
	var c: Array = AiClient.build_request("NPC_LING", "x")["context"]["share_candidates"]
	check(c.has({"claim_id": "CLAIM_CHE_SAID_OLD_TOWER", "to": "NPC_QI"}), "Ling may tell Qi what A-Che said: %s" % str(c))
	check(not c.any(func(x: Dictionary) -> bool: return x["claim_id"] == "CLAIM_BELL_MEMORY_LINK"), "nothing she does not know")
	GameState.data["npcs"]["NPC_LING"]["known_claims"] = []
	eq(AiClient.build_request("NPC_LING", "x")["context"]["share_candidates"], [], "knowing nothing: no candidate")


func test_tell_qi_delivers_once_with_the_sender() -> void:
	await _world()
	var r := _plan_reply("铃，把阿澈说要去旧钟塔这件事告诉祈吧。", [
		{"action_id": "MOVE_TO_KNOWN_LOCATION", "target_id": "TOWN_LIBRARY"},
		{"action_id": "SHARE_CLAIM", "target_id": "NPC_QI", "claim_id": "CLAIM_CHE_SAID_OLD_TOWER"}])
	eq(r["committed"].size(), 1, "the share plan is accepted")
	eq(GameState.npc("NPC_QI")["received_claims"].size(), 0, "before contact Qi has nothing")
	check(await _until(func() -> bool: return _status() == "completed", 60 * 60), "Ling walked there and passed it on")
	var rc: Array = GameState.npc("NPC_QI")["received_claims"]
	eq(rc.size(), 1, "Qi got it once")
	eq(rc[0]["claim"], "CLAIM_CHE_SAID_OLD_TOWER", "the message")
	eq(rc[0]["sender"], "NPC_LING", "from Ling")
	eq(rc[0]["claim_type"], "reported_claim", "as a report, not a fact")
	var t := SaveManager.export_text()
	await _stop()
	GameState.new_game()
	check(SaveManager.import_text(t)["ok"], "reload")
	bot = PlaythroughBot.new()
	add_child(bot)
	await bot.start_world()
	await bot._frames(120)
	eq(GameState.npc("NPC_QI")["received_claims"].size(), 1, "after reload: still once")
	await _stop()


func test_ask_qi_is_not_a_delivery() -> void:
	await _world()
	var r := _plan_reply("铃，替我问问祈那份旧记录。", [
		{"action_id": "MOVE_TO_KNOWN_LOCATION", "target_id": "TOWN_LIBRARY"},
		{"action_id": "ASK_KNOWN_NPC", "target_id": "NPC_QI"}])
	eq(r["committed"].size(), 1, "the ask plan is accepted")
	check(await _until(func() -> bool: return _status() == "completed", 60 * 60), "Ling asked Qi in person")
	eq(GameState.npc("NPC_QI")["received_claims"].size(), 0, "asking delivered nothing")
	check(GameState.npc("NPC_QI")["memory_event_ids"].any(func(e: String) -> bool: return e.ends_with(":s1:b")), "Qi remembers Ling came to talk")
	var plan: Dictionary = AiClient.build_request("NPC_LING", "你告诉祈了吗？")["context"]["current_plan"]
	eq(plan["status"], "completed", "her context: the plan is done")
	eq(plan["steps"].map(func(s: Dictionary) -> String: return String(s["action_id"])), ["MOVE_TO_KNOWN_LOCATION", "ASK_KNOWN_NPC"], "and it was an ask, not a share")
	await _stop()


func test_share_she_may_not_make_is_refused_before_anything_happens() -> void:
	await _world()
	var r := _plan_reply("铃，把钟声和失忆的关系告诉祈。", [
		{"action_id": "MOVE_TO_KNOWN_LOCATION", "target_id": "TOWN_LIBRARY"},
		{"action_id": "SHARE_CLAIM", "target_id": "NPC_QI", "claim_id": "CLAIM_BELL_MEMORY_LINK"}])
	eq(r["committed"].size(), 0, "no plan: she does not know it")
	eq(r["rejected"][0]["reason"], "claim_not_known", "refused by the step check")
	eq(GameState.npc("NPC_LING").get("action_plan"), null, "she stays")
	await _stop()
