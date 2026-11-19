extends Node
## Single in-memory authority for the running game. All gameplay/story/NPC
## changes go through commit(), which is atomic (copy-apply-swap) and
## idempotent per event_id. AI responses go through apply_ai_response().

signal state_changed(event_id: String)
signal notification(text_key: String, args: Array)

var data: Dictionary = {}
var _play_time_accum := 0.0


func _ready() -> void:
	data = SaveCodec.fresh_state()


func _process(delta: float) -> void:
	_play_time_accum += delta
	if _play_time_accum >= 1.0:
		var whole := int(_play_time_accum)
		_play_time_accum -= whole
		data["metadata"]["play_time_sec"] = int(data["metadata"]["play_time_sec"]) + whole


## prologue: a player-started new game opens in the C00 dream; tests and
## tools that need a plain town start keep the default.
func new_game(prologue: bool = false) -> void:
	data = SaveCodec.fresh_state()
	if prologue:
		data["player"]["area"] = "dream"
		data["player"]["location_id"] = "DREAM_RECORD_ROOM"
	state_changed.emit("NEW_GAME")


func load_state(state: Dictionary) -> void:
	data = state
	state_changed.emit("LOADED")


func story_revision() -> int:
	return int(data["story_revision"])


func has_flag(flag: String) -> bool:
	return bool(data["world"]["flags"].get(flag, false))


func has_event(event_id: String) -> bool:
	return data["event_ledger"]["applied_event_ids"].has(event_id)


func npc(npc_id: String) -> Dictionary:
	return data["npcs"].get(npc_id, {})


## Atomically applies ops under a unique event_id. Returns false (and changes
## nothing) if the event was already applied or any op is invalid.
func commit(event_id: String, ops: Array, source: String = "story", autosave: bool = true) -> bool:
	if event_id == "" or has_event(event_id):
		return false
	var copy: Dictionary = data.duplicate(true)
	for op in ops:
		var err := StateOps.apply(copy, op)
		if err != "":
			push_warning("GameState.commit(%s) rejected op %s: %s" % [event_id, op.get("op"), err])
			return false
	copy["story_revision"] = int(copy["story_revision"]) + 1
	copy["event_ledger"]["applied_event_ids"].append(event_id)
	var kinds: Array = []
	for op in ops:
		kinds.append(String(op.get("op")))
	copy["event_ledger"]["event_log"].append({
		"event_id": event_id, "revision": copy["story_revision"], "source": source, "ops": kinds,
	})
	# Only authored story events open a new AI trust budget window; menu
	# actions (equip, learn, upgrade) must not let players farm trust.
	if source == "story":
		copy["world"]["story_beat"] = int(copy["world"]["story_beat"]) + 1
	data = copy
	state_changed.emit(event_id)
	if autosave:
		SaveManager.request_autosave(event_id)
	for op in ops:
		if op.get("op") == "add_evidence" and ConvergenceRules.tower_ready(data):
			commit("GATHER_3", [{"op": "milestone", "id": "GATHER_3"}, {"op": "journal_hint", "id": "QUEST_TOWER_READY"}], "story", autosave)
			break
	return true


## Validates and commits an AI response. Returns the validator result plus
## "committed": [event_id...]. The request_id is recorded as processed even
## if all proposals are rejected, so retries/replays never double-apply.
func apply_ai_response(npc_id: String, request: Dictionary, response: Variant) -> Dictionary:
	var result := ProposalValidator.validate(data, npc_id, request, response)
	result["committed"] = []
	if not result["accepted"]:
		return result
	for c in result["commits"]:
		if commit(String(c["event_id"]), c["ops"], "ai", false):
			result["committed"].append(c["event_id"])
	var ids: Array = data["event_ledger"]["processed_request_ids"]
	ids.append(String(request["request_id"]))
	var cap := WorldRegistry.limit("max_processed_request_ids")
	while ids.size() > cap:
		ids.pop_front()
	SaveManager.request_autosave("ai:" + String(request["request_id"]))
	return result


## The player confirmed an appointment the NPC offered (ProposalValidator
## "confirm"): stored as the game's own text, once (replay-safe event id).
func confirm_promise(c: Dictionary) -> bool:
	return commit(String(c["event_id"]), ProposalValidator.confirmed_promise_ops(c), "ai")


## Story helper used by scripted scenes.
func commit_story(event_id: String, ops: Array) -> bool:
	return commit(event_id, ops, "story")
