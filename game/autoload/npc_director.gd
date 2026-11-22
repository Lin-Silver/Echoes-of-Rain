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
## An NPC with no body here walks into the loaded area to `location_id`,
## coming from the direction of `from_location` (a cross-area MOVE arriving,
## or a cancelled one turning back).
signal npc_enter_requested(npc_id: String, location_id: String, from_location: String)

const OFFSCREEN_TRAVEL_SEC := 6.0
const AWAIT_TIMEOUT_SEC := 30.0
## Two visible bodies closer than this (px) are "together" (same anchor:
## the per-NPC offsets are under 100 px apart).
const CONTACT_PX := 128.0

var active := false
## npc_id -> { index, started_at, offscreen_since, entering }
var _running := {}
var _clock := 0.0
## npc_id -> location_id reported by in-scene NPC nodes on arrival
var _arrivals := {}
## npc ids that currently have a visible node in the loaded area
var present_npcs := {}
## The loaded area (set by the World), for physical contact and entry checks.
var area: Node = null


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
		# R24 (browser play, real model): Ling agreed, walked to the library and
		# asked Qi while the talk box was still open, then answered from there.
		# No next step starts while Lian is talking with her.
		if Enemy.held() and String(Enemy.talk_box.get("talking_to")) == npc_id:
			return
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
	_running[npc_id] = {"index": idx, "started_at": _clock, "offscreen_since": -1.0, "entering": false}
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
			# Visible: the body walks (to the anchor, or out through the exit
			# toward another area) and arrival is reported. Out of view: the
			# journey takes OFFSCREEN_TRAVEL_SEC; if it ends in the loaded area
			# the body then walks in through the right entry and arrives there.
			var arrived: bool = _arrivals.get(npc_id, "") == target
			var r: Dictionary = _running[npc_id]
			if present_npcs.has(npc_id):
				r["offscreen_since"] = -1.0
			elif not arrived:
				if float(r["offscreen_since"]) < 0.0:
					r["offscreen_since"] = _clock
				if _clock - float(r["offscreen_since"]) >= OFFSCREEN_TRAVEL_SEC:
					if _area_has(target) and not r["entering"]:
						r["entering"] = true
						npc_enter_requested.emit(npc_id, target, String(GameState.npc(npc_id)["location_id"]))
					arrived = not present_npcs.has(npc_id)  # no body could walk in: it ends out of view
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
	return in_contact(a, b)


func _area_has(location_id: String) -> bool:
	return area != null and is_instance_valid(area) and area.has_location(location_id)


## Real contact between two NPCs, checked right before anything that needs
## them together commits (ASK, SHARE, a handover, a witness memory): the same
## recorded location, neither in transit (authored walk or own plan MOVE), and
## when that place is in view both bodies are there, standing, side by side.
## Out of view, the recorded locations are the trusted offscreen state.
func in_contact(a: String, b: String) -> bool:
	var loc := String(GameState.npc(a)["location_id"])
	if loc != String(GameState.npc(b)["location_id"]):
		return false
	if ProposalValidator.moving(GameState.data, a) or ProposalValidator.moving(GameState.data, b):
		return false
	if not _area_has(loc):
		return true
	var na: Node = area.npcs.get(a)
	var nb: Node = area.npcs.get(b)
	if na == null or nb == null or not is_instance_valid(na) or not is_instance_valid(nb):
		return false
	if na.is_walking() or nb.is_walking():
		return false
	return absf(na.position.x - nb.position.x) <= CONTACT_PX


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
	var left_for: String = plan["steps"][idx]["target_id"]
	_running.erase(npc_id)
	var ops: Array = []
	for i in range(idx, plan["steps"].size()):
		ops.append({"op": "plan_step", "npc": npc_id, "plan_event_id": plan["event_id"], "index": i,
			"status": "failed" if i == idx else "cancelled", "note": reason})
	GameState.commit("%s:fail%d" % [plan["event_id"], idx], ops, "npc_action")
	# Back to where the state says it is - unless the story has taken the NPC
	# over (EN_ROUTE): then the new authored walk owns the body.
	if was_moving and not ProposalValidator.en_route(GameState.data, npc_id):
		var home := String(GameState.npc(npc_id)["location_id"])
		if present_npcs.has(npc_id):
			npc_move_requested.emit(npc_id, home)
		elif _area_has(home):
			npc_enter_requested.emit(npc_id, home, left_for)  # it turns back into view
	plan_updated.emit(npc_id)
