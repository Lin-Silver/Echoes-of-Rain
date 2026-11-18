extends TestCase
## Round 14: heard claims reach the request with their source (contract r3).


func test_heard_claims_keep_their_source() -> void:
	GameState.new_game()
	check(GameState.commit("T", [{"op": "set_flag", "key": "MEET_LING"}, {"op": "learn_claim", "npc": "NPC_LING", "claim": "CLAIM_BELL_MEMORY_LINK",
		"claim_type": "reported_claim", "origin": "NPC_QI", "sender": "NPC_QI", "scope": "private"}], "story", false), "rule setup: Ling heard a report from Qi")
	var r := AiClient.build_request("NPC_LING", "你听说过什么吗？")
	var heard: Array = r["context"]["heard_claims"]
	eq(heard, [{"claim_id": "CLAIM_BELL_MEMORY_LINK", "from": "NPC_QI"}], "the report and who told it")
	check(not r["context"]["known_claim_ids"].has("CLAIM_BELL_MEMORY_LINK"), "not presented as a first-hand fact")
	eq(AiClient.TIMEOUT_SEC, 15.0, "status/session limit and the dialogue default; a real-provider gateway raises only the dialogue limit via timeout_hint_sec")
