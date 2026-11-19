extends "res://tests/epilogue_case.gd"
## Round 20 regression (found by the real-model full-flow evaluation): after
## the rescue, an accepted AI plan walked A-Che to the town square before the
## Warden. His authored walk home then never marked his arrival, so the
## reunion, C30 and C31 could never happen (chapter one could not end).
## User decision 2026-11-19: if he is already in town when the walk home would
## start, he counts as arrived (and walks to the square if he is elsewhere).


func test_che_already_on_the_square_counts_as_arrived() -> void:
	await _resolved()
	GameState.commit("TEST:CHE_WENT_AHEAD", [{"op": "npc_location", "npc": "NPC_CHE", "location": "TOWN_SQUARE"}], "story", false)
	await _go("tower_inner", "from_core")  # rest 2
	check(not GameState.has_flag("CHE_ARRIVED_TOWN"), "he still rests twice after the resolution")
	await _go("tower", "from_inner")
	check(GameState.has_flag("CHE_ARRIVED_TOWN"), "already back in town: counted as arrived")
	eq(_loc("NPC_CHE"), "TOWN_SQUARE", "no walk back to the tower")
	eq(_ledger("C28:ALREADY_IN_TOWN"), 1, "committed once")
	await _go("town", "x:1300")
	await _await_reunion()
	check(GameState.has_flag("EV_CHE_REUNION"), "the reunion still happens")
	await _go("town", "x:1300")
	eq(_ledger("C28:ALREADY_IN_TOWN"), 1, "not repeated")
	await _stop()


func test_che_elsewhere_in_town_walks_to_the_square() -> void:
	await _resolved()
	GameState.commit("TEST:CHE_WENT_AHEAD", [{"op": "npc_location", "npc": "NPC_CHE", "location": "TOWN_SMITHY"}], "story", false)
	await _go("tower_inner", "from_core")
	await _go("tower", "from_inner")
	check(GameState.has_flag("CHE_ARRIVED_TOWN"), "counted as arrived")
	eq(_loc("NPC_CHE"), "TOWN_SQUARE", "he heads for the square (not back to the tower)")
	await _go("town", "x:1300")
	await _await_reunion()
	check(GameState.has_flag("EV_CHE_REUNION"), "the reunion happens")
	await _stop()
