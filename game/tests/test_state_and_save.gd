extends TestCase
## GameState commit semantics, AI response application, save integrity.

func test_commit_is_idempotent_and_atomic() -> void:
	GameState.new_game()
	var r0 := GameState.story_revision()
	check(GameState.commit("E1", [{"op": "set_flag", "key": "A"}], "story", false), "first commit ok")
	check(not GameState.commit("E1", [{"op": "set_flag", "key": "B"}], "story", false), "same id rejected")
	check(not GameState.has_flag("B"), "replay changed nothing")
	eq(GameState.story_revision(), r0 + 1, "revision bumped once")
	# A bad op aborts the whole transaction.
	check(not GameState.commit("E2", [{"op": "set_flag", "key": "C"}, {"op": "bogus"}], "story", false), "bad op rejected")
	check(not GameState.has_flag("C"), "no partial application")
	check(not GameState.has_event("E2"), "event not recorded")


func test_class_locked_after_choice() -> void:
	GameState.new_game()
	check(GameState.commit("CLS", [{"op": "set_player", "key": "class_id", "value": "MAGE"}], "story", false), "choose mage")
	check(not GameState.commit("CLS2", [{"op": "set_player", "key": "class_id", "value": "WARRIOR"}], "story", false), "no class switching in chapter 1")
	eq(GameState.data["player"]["class_id"], "MAGE")


func test_reported_claim_is_not_fact() -> void:
	GameState.new_game()
	GameState.commit("RUMOR", [{"op": "learn_claim", "npc": "NPC_QI", "claim": "CLAIM_MINE_READINGS_ODD",
		"claim_type": "reported_claim", "origin": "NPC_CHE", "sender": "NPC_YAN"}], "story", false)
	var qi := GameState.npc("NPC_QI")
	check(not qi["known_claims"].has("CLAIM_MINE_READINGS_ODD"), "Qi does not 'know' it first-hand")
	eq(qi["received_claims"][0]["sender"], "NPC_YAN", "source kept")
	eq(qi["received_claims"][0]["claim_type"], "reported_claim")
	check(not ProposalValidator.can_disclose(GameState.data, "NPC_QI", "CLAIM_MINE_READINGS_ODD"), "cannot share a rumour as known fact")


func test_apply_ai_response_end_to_end_and_replay() -> void:
	GameState.new_game()
	GameState.commit("SETUP", [{"op": "set_flag", "key": "MEET_LING"}, {"op": "meet_npc", "npc": "NPC_LING"}], "story", false)
	var fx := fixture()
	var req: Dictionary = fx["dialogue_request"].duplicate(true)
	req["context"]["story_revision"] = GameState.story_revision()
	var resp: Dictionary = fx["model_response_proposal"].duplicate(true)
	resp["reference_revision"] = GameState.story_revision()
	var trust0 := int(GameState.npc("NPC_LING")["trust_hidden"])
	var r := GameState.apply_ai_response("NPC_LING", req, resp)
	eq(r["committed"].size(), 3, "plan, trust and the promise memory committed (R15 fixture)")
	eq(int(GameState.npc("NPC_LING")["trust_hidden"]), trust0 + 2, "trust +2")
	eq(GameState.npc("NPC_LING")["action_plan"]["status"], "planned")
	check(GameState.data["event_ledger"]["processed_request_ids"].has(req["request_id"]), "request recorded")
	# Network retry delivers the same response again: nothing changes.
	resp["reference_revision"] = GameState.story_revision()
	req["context"]["story_revision"] = GameState.story_revision()
	var r2 := GameState.apply_ai_response("NPC_LING", req, resp)
	check(not r2["accepted"], "replay refused")
	eq(int(GameState.npc("NPC_LING")["trust_hidden"]), trust0 + 2, "no double trust")


func test_save_roundtrip_and_tamper_detection() -> void:
	GameState.new_game()
	GameState.commit("E1", [{"op": "set_flag", "key": "A"}, {"op": "trust", "npc": "NPC_LING", "delta": 3}], "story", false)
	var text := SaveCodec.encode(GameState.data)
	var d := SaveCodec.decode(text)
	check(d["ok"], "roundtrip ok: " + String(d["error"]))
	eq(d["state"]["story_revision"], GameState.story_revision(), "revision preserved as int")
	eq(d["state"]["npcs"]["NPC_LING"]["trust_hidden"], 43)
	var tampered := text.replace("\"trust_hidden\": 43", "\"trust_hidden\": 100")
	check(tampered != text, "tamper applied")
	eq(SaveCodec.decode(tampered)["error"], "hash_mismatch", "tamper detected")
	eq(SaveCodec.decode("{broken")["error"], "not_json")
	var future: Dictionary = JSON.parse_string(text)
	future["save_version"] = 99
	eq(SaveCodec.decode(JSON.stringify(future))["error"], "save_from_newer_version")


func test_invalid_structure_rejected() -> void:
	var s := SaveCodec.fresh_state()
	s["world"]["fast_travel_unlocked"] = true
	var d := SaveCodec.decode(SaveCodec.encode(s))
	eq(d["error"], "fast_travel_without_boss", "fast travel requires boss victory")
	s = SaveCodec.fresh_state()
	s["npcs"]["NPC_QI"]["trust_hidden"] = 101
	eq(SaveCodec.decode(SaveCodec.encode(s))["error"], "bad_trust_NPC_QI")


func test_migration_from_v0() -> void:
	var v0 := {"save_version": 0, "revision": 7, "class": "WARRIOR", "flags": ["MEET_LING"], "evidence": ["E_F", "E_X"],
		"events": ["C02:MEET_LING"], "trust": {"NPC_LING": 55, "NPC_QI": 300}}
	var d := SaveCodec.decode(JSON.stringify(v0))
	check(d["ok"], "migrated: " + String(d["error"]))
	eq(d["migrated_from"], 0)
	eq(d["state"]["player"]["class_id"], "WARRIOR")
	eq(d["state"]["world"]["evidence_ids"], ["E_F"], "unknown evidence dropped")
	eq(d["state"]["npcs"]["NPC_QI"]["trust_hidden"], 100, "trust clamped")
	eq(d["state"]["story_revision"], 7)


func test_save_manager_backup_recovery() -> void:
	SaveManager.delete_all()
	GameState.new_game()
	GameState.commit("S1", [{"op": "set_flag", "key": "FIRST"}], "story", false)
	check(SaveManager.save_game("test"), "first save")
	GameState.commit("S2", [{"op": "set_flag", "key": "SECOND"}], "story", false)
	check(SaveManager.save_game("test"), "second save (first becomes backup)")
	# Corrupt the main slot on disk.
	var f := FileAccess.open(SaveManager.main_path, FileAccess.WRITE)
	f.store_string("{\"save_version\": 1, garbage")
	f.close()
	GameState.new_game()
	var r := SaveManager.load_game()
	check(r["ok"], "loaded from backup")
	check(r["used_backup"], "backup used")
	check(GameState.has_flag("FIRST") and not GameState.has_flag("SECOND"), "backup content restored")
	# Export -> import round trip.
	var exported := SaveManager.export_text()
	GameState.new_game()
	var imp := SaveManager.import_text(exported)
	check(imp["ok"], "import ok")
	check(GameState.has_flag("FIRST"), "imported state active")
	eq(SaveManager.import_text("not a save")["error"], "not_json")
	# Write a sample for the external JSON-Schema contract check.
	var sample := FileAccess.open("user://contract_sample_save.json", FileAccess.WRITE)
	sample.store_string(exported)
	sample.close()
	print("CONTRACT_SAMPLE ", ProjectSettings.globalize_path("user://contract_sample_save.json"))
	SaveManager.delete_all()
