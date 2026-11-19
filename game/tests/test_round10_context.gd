extends TestCase
## AI request context is limited to what the receiving NPC knows (pure request
## construction; no HTTP and no model call). The real-model behaviour is NOT
## tested here: only that private events never reach the request.

const QA_SAVE := "res://tests/fixtures/save_epilogue_r_free_c98ec37.json"


func _load_qa_save() -> void:
	var text := FileAccess.open(QA_SAVE, FileAccess.READ).get_as_text()
	check(SaveManager.import_text(text)["ok"], "the QA probe's browser save imports")


func _ctx(npc: String) -> Dictionary:
	return AiClient.build_request(npc, "你好")["context"]


## The QA case: Qi's request held PENDANT_8 and PROMISE_9 with no source.
func test_qi_request_holds_no_private_epilogue_events() -> void:
	_load_qa_save()
	var c := _ctx("NPC_QI")
	for private in ["PENDANT_8", "PENDANT_NOT_TOUCHED", "PROMISE_9", "PROMISE_PATH_R", "FREE_EXPLORE_10", "C28_ATTENDED", "LING_LIBRARY_NIGHT", "REUNION_WAIT_1"]:
		check(not c["world_event_ids"].has(private), "Qi's request does not carry " + private)
	for public in ["EV_CHE_REUNION", "C30_DONE", "RESOLUTION_7", "RESOLUTION_ISOLATE", "GATHER_3"]:
		check(c["world_event_ids"].has(public), "Qi has a source for " + public)
	check(c["evidence_ids"].has("E_S") and not c["evidence_ids"].has("E_F"), "Qi watched E_S verified, not E_F: " + str(c["evidence_ids"]))
	for m in c["memory_summaries"]:
		check(not ["C29:PENDANT", "C31:PROMISE"].has(String(m["event_id"])), "no foreign memory")


func test_every_npc_gets_only_sourced_events() -> void:
	_load_qa_save()
	for npc in SaveCodec.NPC_IDS:
		var c := _ctx(npc)
		check(not c["world_event_ids"].has("PENDANT_8"), npc + ": the pendant moment is the player's alone")
		for e in c["world_event_ids"]:
			check(KnowledgeFilter.knows(GameState.data, npc, String(e)), "%s: %s has a source" % [npc, e])
		for t in c["allowed_template_ids"]:
			for f in WorldRegistry.template(String(t))["requires_flags"]:
				check(c["world_event_ids"].has(f), "%s: template %s only with known conditions" % [npc, t])
	var ling := _ctx("NPC_LING")
	check(ling["world_event_ids"].has("PROMISE_9") and ling["world_event_ids"].has("LING_LIBRARY_NIGHT"), "Ling was there for her own scenes")
	check(not _ctx("NPC_CHE")["world_event_ids"].has("PROMISE_9"), "A-Che was not at the gate")
	check(not _ctx("NPC_YAN")["world_event_ids"].has("RESCUE_5"), "Yan has no source for the rescue")


## Sources change knowledge: a public record, an in-person account, a memory.
func test_knowledge_follows_sources() -> void:
	GameState.new_game()
	GameState.commit("T", [{"op": "milestone", "id": "RESOLUTION_7"}, {"op": "set_flag", "key": "RESOLUTION_STABILIZE"}], "story", false)
	check(not KnowledgeFilter.knows(GameState.data, "NPC_YAN", "RESOLUTION_7"), "nobody told Yan yet")
	GameState.commit("T2", [{"op": "set_flag", "key": "END_HEARD_NPC_YAN"}], "story", false)
	check(KnowledgeFilter.knows(GameState.data, "NPC_YAN", "RESOLUTION_STABILIZE"), "Lian told Yan in person")
	check(not KnowledgeFilter.knows(GameState.data, "NPC_LI", "RESOLUTION_7"), "Li still does not know")
	GameState.commit("T3", [{"op": "set_flag", "key": "C30_DONE"}], "story", false)
	check(KnowledgeFilter.knows(GameState.data, "NPC_LI", "RESOLUTION_7"), "after the public record everyone can know")
	check(not KnowledgeFilter.knows(GameState.data, "NPC_LI", "RESOLUTION_PRESERVE"), "never a resolution that did not happen")


## The local mock still answers with a filtered request (label: mock provider).
func test_filtered_request_passes_the_contract_shape() -> void:
	_load_qa_save()
	var req := AiClient.build_request("NPC_QI", "hello")
	check(req["context"]["world_event_ids"].size() <= 48 and req["context"]["evidence_ids"].size() <= 4, "within contract limits")
	check(req["context"].has("known_claim_ids") and req["context"].has("allowed_template_ids"), "fields present")


## --- Memory/action closure (local rules; the mock/real model is not involved) --

func _plan_response(req: Dictionary, eid: String) -> Dictionary:
	return {"schema_version": 1, "request_id": req["request_id"], "reference_revision": req["context"]["story_revision"], "decision": {"kind": "accept"}, "speech": "...",
		"proposals": [{"kind": "action_plan", "event_id": eid, "template_id": "EV_CHE_REUNION",
			"steps": [{"action_id": "MOVE_TO_KNOWN_LOCATION", "target_id": "TOWN_LIBRARY"}]}]}


## A result that arrives after the story moved on, or arrives twice, changes nothing.
func test_delayed_and_duplicate_ai_results_do_nothing() -> void:
	GameState.new_game()
	GameState.commit("T", [{"op": "milestone", "id": "RESCUE_5"}, {"op": "npc_location", "npc": "NPC_CHE", "location": "TOWER_WATCH_ROOM"}], "story", false)
	var req := AiClient.build_request("NPC_CHE", "hello")
	var resp := _plan_response(req, "T:DELAYED_PLAN")
	GameState.commit("T:RES", [{"op": "milestone", "id": "RESOLUTION_7"}], "story", false)  # the story moves on meanwhile
	var r := GameState.apply_ai_response("NPC_CHE", req, resp)
	# R20: the delayed reply is shown, but its plan is checked against the state
	# now (the story holds A-Che on his way home) and refused.
	check(r["accepted"] and r.get("stale", false), "a delayed reply is shown, marked stale")
	check(r["rejected"].size() == 1 and String(r["rejected"][0]["reason"]) != "", "its plan is refused by the current state")
	check(GameState.npc("NPC_CHE")["action_plan"] == null or typeof(GameState.npc("NPC_CHE")["action_plan"]) != TYPE_DICTIONARY, "no plan stored")
	var req2 := AiClient.build_request("NPC_QI", "hello")
	var resp2 := {"schema_version": 1, "request_id": req2["request_id"], "reference_revision": req2["context"]["story_revision"], "decision": {"kind": "accept"}, "speech": "...",
		"proposals": [{"kind": "remember_event", "event_id": "T:QI_MEM", "basis": "player_said", "summary": "Lian came by the library."}]}
	var a := GameState.apply_ai_response("NPC_QI", req2, resp2)
	check(a["accepted"], "first delivery accepted")
	var b := GameState.apply_ai_response("NPC_QI", req2, resp2)
	eq(b["reason"], "duplicate_request", "the same result again is refused")
	eq(GameState.npc("NPC_QI")["memory_event_ids"].count("T:QI_MEM"), 1, "one memory")


## Important memories, sourced claims and plan outcomes survive export/import.
func test_memories_and_sources_survive_export_import() -> void:
	_load_qa_save()
	GameState.commit("T:CLAIM", [{"op": "learn_claim", "npc": "NPC_YAN", "claim": "CLAIM_CHE_ALIVE", "claim_type": "reported_claim",
		"origin": "NPC_CHE", "sender": "NPC_LING", "scope": "private"}], "story", false)
	var before := {}
	for n in SaveCodec.NPC_IDS:
		before[n] = [GameState.npc(n)["memory_event_ids"].duplicate(), GameState.npc(n)["received_claims"].duplicate(true), GameState.npc(n)["known_claims"].duplicate()]
	var text := SaveManager.export_text()
	GameState.new_game()
	check(SaveManager.import_text(text)["ok"], "round trip")
	for n in SaveCodec.NPC_IDS:
		eq([GameState.npc(n)["memory_event_ids"], GameState.npc(n)["received_claims"], GameState.npc(n)["known_claims"]], before[n], n + ": memories and claim sources kept")
	var rc: Dictionary = GameState.npc("NPC_YAN")["received_claims"][0]
	check(rc["sender"] == "NPC_LING" and rc["origin"] == "NPC_CHE" and rc["claim_type"] == "reported_claim", "speaker, origin and claim type kept")
	check(not GameState.npc("NPC_YAN")["known_claims"].has("CLAIM_CHE_ALIVE"), "a report is never promoted to a fact")
