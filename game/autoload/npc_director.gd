extends Node
## Executes validated NPC action plans (B2 bounded multi-step autonomy).
## Each step is re-validated when it starts, commits under its own idempotent
## event id (<plan_event>:s<index>), and failure cancels the remaining steps.
## Time only advances while the world is active (no background cloud agent).

signal npc_move_requested(npc_id: String, location_id: String)
signal plan_updated(npc_id: String)
signal toast(text: String)
## A visible NPC body reached a location anchor (any walk, not only plans).
signal arrived(npc_id: String, location_id: String)

const OFFSCREEN_TRAVEL_SEC := 6.0
const AWAIT_TIMEOUT_SEC := 30.0

var active := false
## npc_id -> { index, started_at, kind }
var _running := {}
var _clock := 0.0
## npc_id -> location_id reported by in-scene NPC nodes on arrival
var _arrivals := {}
## npc ids that currently have a visible node in the loaded area
var present_npcs := {}


func _physics_process(delta: float) -> void:
	if not active or get_tree().paused:
		return
	_clock += delta
	for npc_id in SaveCodec.NPC_IDS:
		_tick_npc(npc_id)


func reset() -> void:
	_running.clear()
	_arrivals.clear()


func report_arrived(npc_id: String, location_id: String) -> void:
	_arrivals[npc_id] = location_id
	arrived.emit(npc_id, location_id)


func _tick_npc(npc_id: String) -> void:
	var plan: Variant = GameState.npc(npc_id).get("action_plan")
	if typeof(plan) != TYPE_DICTIONARY or not ["planned", "in_progress"].has(plan["status"]):
		_running.erase(npc_id)
		return
	var idx := _current_index(plan)
	if idx < 0:
		return
	var step: Dictionary = plan["steps"][idx]
	if not _running.has(npc_id) or _running[npc_id]["index"] != idx:
		_start_step(npc_id, plan, idx, step)
		return
	_continue_step(npc_id, plan, idx, step)


func _current_index(plan: Dictionary) -> int:
	for i in plan["steps"].size():
		if plan["steps"][i]["status"] != "committed":
			return i
	return -1


func _start_step(npc_id: String, plan: Dictionary, idx: int, step: Dictionary) -> void:
	var err := ProposalValidator.check_step_target(GameState.data, npc_id, step["action_id"], step["target_id"], step.get("claim_id", ""))
	if err != "":
		_fail(npc_id, plan, idx, err)
		return
	_running[npc_id] = {"index": idx, "started_at": _clock}
	if step["action_id"] == "MOVE_TO_KNOWN_LOCATION":
		_arrivals.erase(npc_id)
		if GameState.npc(npc_id)["location_id"] == step["target_id"]:
			_arrivals[npc_id] = step["target_id"]
		else:
			npc_move_requested.emit(npc_id, step["target_id"])
	_continue_step(npc_id, plan, idx, step)


func _continue_step(npc_id: String, plan: Dictionary, idx: int, step: Dictionary) -> void:
	var started: float = _running[npc_id]["started_at"]
	var step_event := "%s:s%d" % [plan["event_id"], idx]
	var done_op := {"op": "plan_step", "npc": npc_id, "plan_event_id": plan["event_id"], "index": idx, "status": "committed"}
	var target: String = step["target_id"]
	var npc_name := tr(WorldRegistry.npc(npc_id)["name_key"])
	# Re-validate against the LATEST state on every tick, i.e. immediately
	# before any side effect: knowledge, disclosure (trust/story), location,
	# receiver availability and stock may all have changed while waiting.
	var err := ProposalValidator.check_step_target(GameState.data, npc_id, step["action_id"], target, step.get("claim_id", ""))
	if err != "":
		_fail(npc_id, plan, idx, err)
		return
	match step["action_id"]:
		"MOVE_TO_KNOWN_LOCATION":
			var arrived: bool = _arrivals.get(npc_id, "") == target
			if not arrived and not present_npcs.has(npc_id) and _clock - started >= OFFSCREEN_TRAVEL_SEC:
				arrived = true
			if arrived:
				_commit(npc_id, plan, idx, step_event, [{"op": "npc_location", "npc": npc_id, "location": target}, done_op],
					tr("TOAST_NPC_MOVED") % [npc_name, tr(WorldRegistry.location(target)["name_key"])])
		"ASK_KNOWN_NPC":
			if _co_located(npc_id, target):
				var other := tr(WorldRegistry.npc(target)["name_key"])
				_commit(npc_id, plan, idx, step_event, [
					{"op": "remember", "npc": npc_id, "event_id": step_event + ":a", "summary": "Talked with %s." % target, "kind": "npc_contact"},
					{"op": "remember", "npc": target, "event_id": step_event + ":b", "summary": "%s came to talk." % npc_id, "kind": "npc_contact"},
					done_op], tr("TOAST_NPC_TALKED") % [npc_name, other])
			elif _clock - started >= AWAIT_TIMEOUT_SEC:
				_fail(npc_id, plan, idx, "target_not_present")
		"SHARE_CLAIM":
			var claim_id: String = step.get("claim_id", "")
			if target == "PLAYER":
				_commit(npc_id, plan, idx, step_event, [{"op": "journal_hint", "id": "CLAIM:%s:%s" % [npc_id, claim_id]}, done_op],
					tr("TOAST_NPC_SHARED_PLAYER") % npc_name)
			elif _co_located(npc_id, target):
				# The receiver learns "npc says X" - never a first-hand fact.
				_commit(npc_id, plan, idx, step_event, [{"op": "learn_claim", "npc": target, "claim": claim_id,
					"claim_type": "reported_claim", "origin": npc_id, "sender": npc_id, "scope": "private"}, done_op],
					tr("TOAST_NPC_TALKED") % [npc_name, tr(WorldRegistry.npc(target)["name_key"])])
			elif _clock - started >= AWAIT_TIMEOUT_SEC:
				_fail(npc_id, plan, idx, "target_not_present")
		"LEAVE_NOTE":
			# A note needs the NPC physically there (normally via a preceding
			# MOVE step); there is no remote-note channel, so no timed fallback.
			if GameState.npc(npc_id)["location_id"] == target:
				_commit(npc_id, plan, idx, step_event, [{"op": "leave_note", "id": step_event, "npc": npc_id, "location": target}, done_op],
					tr("TOAST_NPC_NOTE") % [npc_name, tr(WorldRegistry.location(target)["name_key"])])
			else:
				_fail(npc_id, plan, idx, "not_at_location")
		"OFFER_EXISTING_ITEM":
			_commit(npc_id, plan, idx, step_event, [{"op": "give_item", "npc": npc_id, "item": target}, done_op],
				tr("TOAST_NPC_ITEM") % [npc_name, tr(WorldRegistry.data()["items"][target]["name_key"])])
		"START_TEMPLATE_EVENT":
			_commit(npc_id, plan, idx, step_event, [{"op": "set_flag", "key": "TEMPLATE_%s_STARTED" % target}, done_op], "")
		"REQUEST_PLAYER_HELP":
			_commit(npc_id, plan, idx, step_event, [{"op": "journal_hint", "id": target}, done_op],
				tr("TOAST_NPC_REQUEST") % npc_name)


func _co_located(a: String, b: String) -> bool:
	return GameState.npc(a)["location_id"] == GameState.npc(b)["location_id"] \
		and not ProposalValidator.en_route(GameState.data, a) and not ProposalValidator.en_route(GameState.data, b)


func _commit(npc_id: String, plan: Dictionary, idx: int, event_id: String, ops: Array, toast_text: String) -> void:
	_running.erase(npc_id)
	if GameState.commit(event_id, ops, "npc_action"):
		if toast_text != "":
			toast.emit(toast_text)
	else:
		# Ops invalid at execution time (e.g. item already gone): fail the step.
		_fail(npc_id, plan, idx, "execution_rejected")
		return
	plan_updated.emit(npc_id)


## A failed step ends the plan: that step "failed", the rest "cancelled", the
## reason recorded on each. A body still walking for a cancelled MOVE goes back
## to its recorded location (authored story movement keeps its own walk).
func _fail(npc_id: String, plan: Dictionary, idx: int, reason: String) -> void:
	var was_moving: bool = _running.has(npc_id) and plan["steps"][idx]["action_id"] == "MOVE_TO_KNOWN_LOCATION"
	_running.erase(npc_id)
	var ops: Array = []
	for i in range(idx, plan["steps"].size()):
		ops.append({"op": "plan_step", "npc": npc_id, "plan_event_id": plan["event_id"], "index": i,
			"status": "failed" if i == idx else "cancelled", "note": reason})
	GameState.commit("%s:fail%d" % [plan["event_id"], idx], ops, "npc_action")
	if was_moving:
		npc_move_requested.emit(npc_id, String(GameState.npc(npc_id)["location_id"]))
	plan_updated.emit(npc_id)
