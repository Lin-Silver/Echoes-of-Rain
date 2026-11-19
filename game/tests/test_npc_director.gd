extends TestCase
## B2 multi-step execution: step-wise commits, propagation with source,
## failure/cancel, and replay safety.

func _tick(seconds: float) -> void:
	var dt := 1.0 / 60.0
	for i in int(seconds * 60.0):
		NpcDirector._physics_process(dt)


func _setup() -> void:
	GameState.new_game()
	GameState.commit("SETUP", [{"op": "set_flag", "key": "MEET_LING"}, {"op": "set_flag", "key": "QUEST_INVESTIGATIONS_OPEN"},
		{"op": "meet_npc", "npc": "NPC_LING"}, {"op": "meet_npc", "npc": "NPC_QI"}], "story", false)
	NpcDirector.reset()
	NpcDirector.present_npcs = {}
	NpcDirector.active = true


func _plan(npc: String, tpl: String, steps: Array, eid: String) -> Dictionary:
	var rev := GameState.story_revision()
	var req := {"request_id": "req-" + eid, "npc_id": npc, "context": {"story_revision": rev}}
	var resp := {"schema_version": 1, "request_id": "req-" + eid, "reference_revision": rev, "decision": {"kind": "accept"}, "speech": "...",
		"proposals": [{"kind": "action_plan", "event_id": eid, "template_id": tpl, "steps": steps}]}
	return GameState.apply_ai_response(npc, req, resp)


func test_plan_executes_step_by_step_and_propagates_with_source() -> void:
	_setup()
	var r := _plan("NPC_LING", "EV_LING_NOTE", [
		{"action_id": "MOVE_TO_KNOWN_LOCATION", "target_id": "TOWN_LIBRARY"},
		{"action_id": "ASK_KNOWN_NPC", "target_id": "NPC_QI"},
		{"action_id": "SHARE_CLAIM", "target_id": "NPC_QI", "claim_id": "CLAIM_CHE_SAID_OLD_TOWER"},
		{"action_id": "LEAVE_NOTE", "target_id": "TOWN_LIBRARY"}], "EV_PLAN_1")
	eq(r["committed"], ["EV_PLAN_1"], "plan accepted")
	_tick(1.0)
	eq(GameState.npc("NPC_LING")["location_id"], "TOWN_NOTICE_BOARD", "not teleported instantly")
	_tick(7.0)
	eq(GameState.npc("NPC_LING")["location_id"], "TOWN_LIBRARY", "arrived after travel")
	_tick(1.0)
	var plan: Dictionary = GameState.npc("NPC_LING")["action_plan"]
	eq(plan["status"], "completed", "all steps done: " + str(plan["steps"]))
	var qi := GameState.npc("NPC_QI")
	check(qi["memory_event_ids"].has("EV_PLAN_1:s1:b"), "Qi remembers the visit")
	eq(qi["received_claims"][0]["claim_type"], "reported_claim", "Qi received a claim, not a fact")
	eq(qi["received_claims"][0]["sender"], "NPC_LING", "sender recorded")
	check(not qi["known_claims"].has("CLAIM_CHE_SAID_OLD_TOWER"), "not promoted to fact")
	eq(GameState.data["world"]["notes"].size(), 1, "note left once")
	# Replaying the director produces no duplicate effects.
	_tick(10.0)
	eq(GameState.data["world"]["notes"].size(), 1, "no duplicate note")


func test_step_fails_and_cancels_rest_when_target_absent() -> void:
	_setup()
	# Yan stays at the smithy; Ling waits, times out, fails; the note step is cancelled.
	var r := _plan("NPC_LING", "EV_LING_NOTE", [
		{"action_id": "ASK_KNOWN_NPC", "target_id": "NPC_YAN"},
		{"action_id": "LEAVE_NOTE", "target_id": "TOWN_NOTICE_BOARD"}], "EV_PLAN_2")
	eq(r["committed"], ["EV_PLAN_2"])
	_tick(31.0)
	var plan: Dictionary = GameState.npc("NPC_LING")["action_plan"]
	eq(plan["status"], "failed")
	eq(plan["steps"][0]["status"], "failed")
	eq(plan["steps"][1]["status"], "cancelled", "no ghost execution")
	eq(GameState.data["world"]["notes"].size(), 0, "cancelled step had no effect")


func test_item_offer_cannot_repeat() -> void:
	_setup()
	GameState.commit("CLASS", [{"op": "set_flag", "key": "CLASS_2"}, {"op": "meet_npc", "npc": "NPC_YAN"}], "story", false)
	var r := _plan("NPC_YAN", "EV_YAN_REPAIR", [{"action_id": "OFFER_EXISTING_ITEM", "target_id": "ITEM_REPAIR_KIT"}], "EV_Y1")
	eq(r["committed"], ["EV_Y1"])
	_tick(0.5)
	eq(int(GameState.data["player"]["inventory"].get("ITEM_REPAIR_KIT", 0)), 1, "received kit")
	r = _plan("NPC_YAN", "EV_YAN_REPAIR", [{"action_id": "OFFER_EXISTING_ITEM", "target_id": "ITEM_REPAIR_KIT"}], "EV_Y2")
	eq(r["rejected"][0]["reason"], "item_not_in_inventory", "second offer of his only kit refused")
	eq(int(GameState.data["player"]["inventory"].get("ITEM_REPAIR_KIT", 0)), 1, "still one")
