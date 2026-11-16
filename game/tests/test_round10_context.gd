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
