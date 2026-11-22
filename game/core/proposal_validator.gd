class_name ProposalValidator
extends RefCounted
## Deterministic validation of AI NPC responses (AI_NPC_Contract §3, §5, §6).
## The model only proposes; this decides what may be committed. Never trusts
## Worker-side filtering. Pure function of (state, registry, request, response).
##
## Result:
## {
##   accepted: bool            # false = whole response rejected (no side effects)
##   reason: String            # whole-response rejection reason
##   speech: String            # "" if blocked
##   speech_blocked: bool
##   commits: Array[{event_id, kind, ops}]
##   rejected: Array[{index, kind, reason}]
## }

const PROPOSAL_KINDS := ["trust_delta", "remember_event", "action_plan"]
const DECISIONS := ["accept", "decline", "counter", "none"]
const ACTIVE_PLAN_STATES := ["planned", "in_progress"]


static func validate(state: Dictionary, npc_id: String, request: Dictionary, response: Variant) -> Dictionary:
	var result := {"accepted": false, "reason": "", "speech": "", "speech_blocked": false, "commits": [], "rejected": []}
	var reg := WorldRegistry.data()
	if typeof(response) != TYPE_DICTIONARY:
		result["reason"] = "not_object"
		return result
	var resp: Dictionary = response
	var schema_err := _check_envelope(resp)
	if schema_err != "":
		result["reason"] = schema_err
		return result
	if String(resp["request_id"]) != String(request.get("request_id", "")):
		result["reason"] = "request_id_mismatch"
		return result
	if state["event_ledger"]["processed_request_ids"].has(resp["request_id"]):
		result["reason"] = "duplicate_request"
		return result
	var req_rev := int(request.get("context", {}).get("story_revision", -1))
	if int(resp["reference_revision"]) != req_rev:
		result["reason"] = "stale_revision"  # not an answer to the request we sent
		return result
	# R20 (user decision): the story moved on while the model was thinking
	# (usually an unrelated NPC step). The reply is still shown; every proposal
	# below is checked against the CURRENT state, as always, and whatever is no
	# longer legal is dropped. Previously the whole reply was refused.
	result["stale"] = req_rev != int(state["story_revision"])
	if not reg["npcs"].has(npc_id) or npc_id != String(request.get("npc_id", "")):
		result["reason"] = "npc_mismatch"
		return result

	var npc_state: Dictionary = state["npcs"][npc_id]
	result["accepted"] = true
	# R17: what she decided about Lian's request, stated in structure. Only
	# "accept" lets a plan run or a promise be kept; "counter" holds them for
	# the player to choose; "decline", "none" and a missing decision (older
	# replies, contradictory combinations) commit neither.
	var decision := "none"
	if resp.has("decision"):
		decision = String(resp["decision"]["kind"])
	result["decision"] = decision
	result["decision_given"] = resp.has("decision")
	result["counter"] = []
	var speech := String(resp["speech"])
	if leaks_unknown_secret(npc_state, speech):
		result["speech_blocked"] = true
	else:
		result["speech"] = speech

	var seen_events := {}
	var trust_seen := false
	var plan_seen := false
	var applied: Array = state["event_ledger"]["applied_event_ids"]
	var proposals: Array = resp["proposals"]
	result["confirm"] = []
	var accepted_plan := {}  # R16: the plan accepted in THIS response (a promise binds to it)
	var order: Array = []
	for i in proposals.size():
		var pk := String(proposals[i].get("kind", "")) if typeof(proposals[i]) == TYPE_DICTIONARY else ""
		if pk != "remember_event":
			order.append(i)
	for i in proposals.size():
		if not order.has(i):
			order.append(i)
	for i in order:
		var p: Variant = proposals[i]
		var kind := String(p.get("kind", "")) if typeof(p) == TYPE_DICTIONARY else ""
		var reason := ""
		var ops: Array = []
		if not PROPOSAL_KINDS.has(kind):
			reason = "unknown_kind"
		else:
			var eid := String(p.get("event_id", ""))
			if eid == "" or eid.length() > 96:
				reason = "bad_event_id"
			elif applied.has(eid) or seen_events.has(eid):
				reason = "duplicate_event"
			else:
				match kind:
					"trust_delta":
						var r := _trust(npc_id, npc_state, state, p, trust_seen)
						reason = r["reason"]
						ops = r["ops"]
						trust_seen = true
					"remember_event":
						var r := _memory(state, npc_id, npc_state, request, p, eid, accepted_plan)
						reason = r["reason"]
						ops = r["ops"]
						if r.has("confirm"):
							if decision == "accept":
								result["confirm"].append(r["confirm"])  # the player decides; nothing committed here
							elif decision == "counter":
								result["counter"].append({"event_id": eid, "kind": "remember_event", "ops": confirmed_promise_ops(r["confirm"]), "appointment": r["confirm"]})
							else:
								reason = "declined" if decision == "decline" else "no_decision"
					"action_plan":
						# One active plan per NPC: a second plan in the same
						# response is refused explicitly, never silently overwritten.
						if plan_seen:
							reason = "multiple_action_plans"
						else:
							var r := validate_plan(state, npc_id, p)
							reason = r["reason"]
							ops = r["ops"]
							plan_seen = reason == ""
							if plan_seen:
								accepted_plan = ops[0]["plan"]
			var commits_to: Array = result["commits"]
			if reason == "" and _needs_acceptance(kind, ops):
				if decision == "counter":
					commits_to = result["counter"]  # held: the player chooses
				elif decision != "accept":
					reason = "declined" if decision == "decline" else "no_decision"
			if reason == "" and not ops.is_empty():
				seen_events[eid] = true
				commits_to.append({"event_id": eid, "kind": kind, "ops": ops})
		if reason != "":
			result["rejected"].append({"index": i, "kind": kind, "reason": reason})
	_bind_errand(npc_id, request, accepted_plan, result)
	return result


## R24 (real-model eval 2026-11-22): an errand she agreed to is remembered as
## a promise bound to its plan even when the model wrote no promise, so what
## became of it (kept / failed) outlives the plan once a later one replaces it.
## Committed with the plan itself (same event), to wherever the plan went.
static func _bind_errand(npc_id: String, request: Dictionary, plan: Dictionary, result: Dictionary) -> void:
	if plan.is_empty():
		return
	var pid := String(plan["event_id"])
	var holder: Dictionary = {}
	for c in result["commits"] + result["counter"]:
		for op in c.get("ops", []):
			if op.get("op") == "remember" and typeof(op.get("promise")) == TYPE_DICTIONARY and String(op["promise"].get("plan_event_id", "")) == pid:
				return  # the model's own promise already binds it
			if op.get("op") == "set_plan" and String(op["plan"]["event_id"]) == pid:
				holder = c
	if holder.is_empty():
		return
	var frozen: Array = []
	for st in plan["steps"]:
		frozen.append({"action_id": st["action_id"], "target_id": st["target_id"], "claim_id": String(st.get("claim_id", ""))})
	holder["ops"].append({"op": "remember", "npc": npc_id, "event_id": pid + ":errand", "summary": "", "kind": "promise",
		"source": String(request.get("request_id", "")), "promise": {"binding": "plan", "plan_event_id": pid, "steps": frozen}})


## Proposals that only an accepted request may carry: a plan, a promise.
static func _needs_acceptance(kind: String, ops: Array) -> bool:
	if kind == "action_plan":
		return true
	if kind == "remember_event" and not ops.is_empty():
		return String(ops[0].get("kind", "")) == "promise"
	return false


## A model memory is kept only for what the game itself can stand behind.
## The model's free text is never stored as fact (R16: a legal action or a
## real event id must not vouch for an unrelated summary):
##   player_said - Lian's own words from the request (kind player_request).
##   promise     - the structured action must be a step of the action_plan
##                 accepted in THIS response: the promise is then bound to
##                 that whole plan (its steps frozen) and is kept or failed
##                 by that plan's own events. Without a plan nothing is
##                 committed: a plain appointment (MOVE to a place she can
##                 go) is offered to the player to confirm ("confirm"), shown
##                 as the game's own text; anything else needs a plan.
##   event       - an event id proves only itself: one of her own memories is
##                 already remembered (refused); a known world event is
##                 stored as that id, without the model's text.
## Anything else (including no basis) is refused.
const MEMORY_BASES := ["player_said", "promise", "event"]
const PROMISE_ACTIONS := ["MOVE_TO_KNOWN_LOCATION", "ASK_KNOWN_NPC", "SHARE_CLAIM", "LEAVE_NOTE"]


static func _memory(state: Dictionary, npc_id: String, npc_state: Dictionary, request: Dictionary, p: Dictionary, eid: String, plan: Dictionary = {}) -> Dictionary:
	var fail := func(r: String) -> Dictionary: return {"reason": r, "ops": []}
	var basis := String(p.get("basis", ""))
	if not MEMORY_BASES.has(basis):
		return fail.call("memory_basis_missing")
	var rid := String(request.get("request_id", ""))
	if basis == "player_said":
		var said := String(request.get("player_text", "")).strip_edges().left(200)
		if said == "":
			return fail.call("bad_summary")
		return {"reason": "", "ops": [{"op": "remember", "npc": npc_id, "event_id": eid, "summary": said, "kind": "player_request", "source": rid}]}
	if basis == "promise":
		var pr: Variant = p.get("promise")
		if typeof(pr) != TYPE_DICTIONARY:
			return fail.call("promise_without_action")
		var step := {"action_id": String(pr.get("action_id", "")), "target_id": String(pr.get("target_id", "")), "claim_id": String(pr.get("claim_id", ""))}
		if not PROMISE_ACTIONS.has(step["action_id"]):
			return fail.call("promise_action_not_allowed")
		if not plan.is_empty():
			var in_plan := false
			for st in plan["steps"]:
				if st["action_id"] == step["action_id"] and st["target_id"] == step["target_id"] and String(st.get("claim_id", "")) == step["claim_id"]:
					in_plan = true
			if not in_plan:
				return fail.call("promise_not_in_plan")
			var frozen: Array = []
			for st in plan["steps"]:
				frozen.append({"action_id": st["action_id"], "target_id": st["target_id"], "claim_id": String(st.get("claim_id", ""))})
			return {"reason": "", "ops": [{"op": "remember", "npc": npc_id, "event_id": eid, "summary": "", "kind": "promise", "source": rid,
				"promise": {"binding": "plan", "plan_event_id": String(plan["event_id"]), "steps": frozen}}]}
		if step["action_id"] != "MOVE_TO_KNOWN_LOCATION":
			return fail.call("promise_needs_plan")
		var err := check_step_target(state, npc_id, step["action_id"], step["target_id"], "")
		if err != "":
			return fail.call("promise_" + err)
		return {"reason": "", "ops": [], "confirm": {"event_id": eid, "npc": npc_id, "source": rid,
			"promise": {"binding": "confirmed", "steps": [step]}}}
	var src := String(p.get("source_event_id", ""))
	if src != "" and npc_state["memory_event_ids"].has(src):
		return fail.call("already_remembered")
	if src == "" or not (state["event_ledger"]["applied_event_ids"].has(src) and KnowledgeFilter.known_events(state, npc_id).has(src)):
		return fail.call("event_not_known")
	return {"reason": "", "ops": [{"op": "remember", "npc": npc_id, "event_id": eid, "summary": src, "kind": "event_ref", "source": src}]}


## Ops that store an appointment the player confirmed (see "confirm" above).
static func confirmed_promise_ops(c: Dictionary) -> Array:
	var pr: Dictionary = (c["promise"] as Dictionary).duplicate(true)
	return [{"op": "remember", "npc": String(c["npc"]), "event_id": String(c["event_id"]), "summary": "", "kind": "promise",
		"source": String(c["source"]), "promise": pr}]


## What became of a promise, from the game's own records (R16). Bound to a
## plan: "failed" once that plan has a failure event; "kept" only when every
## step of THAT plan was committed with its own evidence (a move: its step
## event; an ask: her contact memory; a tell: the step event AND the
## receiver holding the report from her; a note: its step event); else
## "pending". A confirmed appointment: "kept" when she has arrived there
## after it (recorded by the move itself). Old promises without a binding:
## "unverified" unless the current plan is the one from the same request.
static func promise_status(state: Dictionary, npc_id: String, m: Dictionary) -> String:
	var pr: Variant = m.get("promise")
	if typeof(pr) != TYPE_DICTIONARY:
		return "unverified"
	var binding := String(pr.get("binding", ""))
	var npc_state: Dictionary = state["npcs"][npc_id]
	if binding == "confirmed":
		return "kept" if String(pr.get("kept_by", "")) != "" else "pending"
	var plan_id := String(pr.get("plan_event_id", ""))
	var steps: Array = pr.get("steps", [])
	if binding == "":
		# Round 15 promise: only the plan of the same request may speak for it.
		var cur: Variant = npc_state.get("action_plan")
		if typeof(cur) != TYPE_DICTIONARY or not String(cur["event_id"]).begins_with(String(m.get("source", "?")) + ":"):
			return "unverified"
		plan_id = String(cur["event_id"])
		steps = cur["steps"]
	if plan_id == "" or steps.is_empty():
		return "unverified"
	var applied: Array = state["event_ledger"]["applied_event_ids"]
	for e in applied:
		if String(e).begins_with(plan_id + ":fail"):
			return "failed"
	for i in steps.size():
		var st: Dictionary = steps[i]
		var ev := "%s:s%d" % [plan_id, i]
		if not applied.has(ev):
			return "pending"
		match String(st["action_id"]):
			"ASK_KNOWN_NPC":
				if not npc_state["memory_event_ids"].has(ev + ":a"):
					return "pending"
			"SHARE_CLAIM":
				var to := String(st["target_id"])
				if to != "PLAYER":
					var got := false
					for rc in state["npcs"].get(to, {}).get("received_claims", []):
						if String(rc.get("claim", "")) == String(st.get("claim_id", "")) and String(rc.get("sender", "")) == npc_id:
							got = true
					if not got:
						return "pending"
	return "kept"


static func _check_envelope(r: Dictionary) -> String:
	for k in r.keys():
		if not ["schema_version", "request_id", "reference_revision", "speech", "proposals", "decision"].has(k):
			return "unexpected_field"
	if int(r.get("schema_version", 0)) != 1:
		return "bad_schema_version"
	if typeof(r.get("request_id")) != TYPE_STRING:
		return "bad_request_id"
	if not (typeof(r.get("reference_revision")) in [TYPE_INT, TYPE_FLOAT]):
		return "bad_revision"
	var sp: Variant = r.get("speech")
	if typeof(sp) != TYPE_STRING or sp.length() < 1 or sp.length() > 800:
		return "bad_speech"
	var pr: Variant = r.get("proposals")
	if typeof(pr) != TYPE_ARRAY or pr.size() > 4:
		return "bad_proposals"
	if r.has("decision"):
		var d: Variant = r["decision"]
		if typeof(d) != TYPE_DICTIONARY or d.size() != 1 or not DECISIONS.has(String(d.get("kind", ""))):
			return "bad_decision"
	return ""


static func _trust(npc_id: String, npc_state: Dictionary, state: Dictionary, p: Dictionary, already: bool) -> Dictionary:
	if already:
		return {"reason": "multiple_trust_deltas", "ops": []}
	if not (typeof(p.get("delta")) in [TYPE_INT, TYPE_FLOAT]) or float(p["delta"]) != floorf(float(p["delta"])):
		return {"reason": "bad_delta", "ops": []}
	var delta := int(p["delta"])
	var max_d := WorldRegistry.limit("max_trust_delta_per_proposal")
	if delta == 0 or absi(delta) > max_d:
		return {"reason": "delta_out_of_range", "ops": []}
	if String(p.get("reason", "")).length() > 200:
		return {"reason": "bad_reason", "ops": []}
	if not npc_state.get("met", false):
		return {"reason": "npc_not_met", "ops": []}
	# Anti-farming budget per story beat (resets when a scripted event commits).
	var w: Dictionary = npc_state["ai_trust_window"]
	var beat := int(state["world"]["story_beat"])
	var gained := int(w["gained"]) if int(w["beat"]) == beat else 0
	var lost := int(w["lost"]) if int(w["beat"]) == beat else 0
	if delta > 0:
		var room := WorldRegistry.limit("max_ai_trust_gain_per_story_beat") - gained
		if room <= 0:
			return {"reason": "trust_budget_exhausted", "ops": []}
		delta = mini(delta, room)
	else:
		var room := WorldRegistry.limit("max_ai_trust_loss_per_story_beat") - lost
		if room <= 0:
			return {"reason": "trust_budget_exhausted", "ops": []}
		delta = -mini(-delta, room)
	return {"reason": "", "ops": [{"op": "trust", "npc": npc_id, "delta": delta, "ai": true}]}


static func validate_plan(state: Dictionary, npc_id: String, p: Dictionary) -> Dictionary:
	var fail := func(r: String) -> Dictionary: return {"reason": r, "ops": []}
	var template_id := String(p.get("template_id", ""))
	var tpl := WorldRegistry.template(template_id)
	if tpl.is_empty():
		return fail.call("unknown_template")
	if not tpl["npcs"].has(npc_id):
		return fail.call("template_not_for_npc")
	for flag in tpl["requires_flags"]:
		if not state["world"]["flags"].get(flag, false):
			return fail.call("template_conditions_unmet")
	var hold := story_hold(state, npc_id)
	if hold != "":
		return fail.call(hold)
	var npc_state: Dictionary = state["npcs"][npc_id]
	var existing: Variant = npc_state.get("action_plan")
	if typeof(existing) == TYPE_DICTIONARY and ACTIVE_PLAN_STATES.has(existing.get("status", "")):
		return fail.call("plan_in_progress")
	var steps: Variant = p.get("steps")
	if typeof(steps) != TYPE_ARRAY or steps.is_empty() or steps.size() > WorldRegistry.limit("max_plan_steps"):
		return fail.call("bad_step_count")
	var clean_steps: Array = []
	# Where the NPC will be when each step runs (moves update it).
	var here := String(npc_state["location_id"])
	for s in steps:
		if typeof(s) != TYPE_DICTIONARY:
			return fail.call("bad_step")
		if String(s.get("action_id", "")) == "LEAVE_NOTE" and String(s.get("target_id", "")) != here:
			return fail.call("note_not_at_location")
		if String(s.get("action_id", "")) == "MOVE_TO_KNOWN_LOCATION":
			here = String(s.get("target_id", ""))
		var action := String(s.get("action_id", ""))
		if not WorldRegistry.data()["action_ids"].has(action):
			return fail.call("unknown_action")
		if not tpl["actions"].has(action):
			return fail.call("action_not_in_template")
		var target := String(s.get("target_id", ""))
		var claim_id := String(s.get("claim_id", ""))
		var err := check_step_target(state, npc_id, action, target, claim_id)
		if err != "":
			return fail.call(err)
		clean_steps.append({"action_id": action, "target_id": target, "claim_id": claim_id, "status": "planned"})
	var plan := {
		"event_id": String(p["event_id"]),
		"template_id": template_id,
		"steps": clean_steps,
		"status": "planned",
		"created_revision": int(state["story_revision"]) + 1,
	}
	return {"reason": "", "ops": [{"op": "set_plan", "npc": npc_id, "plan": plan}]}


## Authored story movement owns these NPCs for a while; AI plans may not move
## or occupy them. Checked when a plan is proposed AND before every step starts
## or commits, so a plan accepted earlier (or restored from a save) is cancelled
## once the story takes the NPC over. "" = free.
static func story_hold(state: Dictionary, npc_id: String) -> String:
	var f: Dictionary = state["world"]["flags"]
	match npc_id:
		"NPC_LING":
			if f.get("COMPANION_JOINED", false):
				return "travelling_with_lian"
			if (f.get("CHE_ARRIVED_TOWN", false) or f.get("LING_ESCORTS_CHE", false)) and not f.get("PROMISE_9", false):
				return "epilogue_duty"  # meeting A-Che, the handover, the gate
		"NPC_CHE":
			if f.get("RESOLUTION_7", false) and not f.get("CHE_ARRIVED_TOWN", false):
				return "on_the_way_home"
			if f.get("CHE_ARRIVED_TOWN", false) and not f.get("EV_CHE_REUNION", false):
				return "awaiting_reunion"
		"NPC_QI":
			if c30_due(state):
				return "epilogue_record"  # the last public record: she goes back to her desk
	if en_route(state, npc_id):
		return "authored_walk"
	return ""


## C30 (Qi's last public record) is due: after the reunion and the pendant.
static func c30_due(state: Dictionary) -> bool:
	var f: Dictionary = state["world"]["flags"]
	return f.get("EV_CHE_REUNION", false) and f.get("PENDANT_8", false) and not f.get("C30_DONE", false)


## True while the NPC is between places: an authored walk (EN_ROUTE) or the
## current step of its own active plan is a MOVE that has not committed yet
## (the recorded location is still the origin, but the body has set out).
## Nobody in transit can hand over, witness, ask or be told anything.
static func moving(state: Dictionary, npc_id: String) -> bool:
	if en_route(state, npc_id):
		return true
	var plan: Variant = state["npcs"][npc_id].get("action_plan")
	if typeof(plan) != TYPE_DICTIONARY or not ACTIVE_PLAN_STATES.has(plan["status"]):
		return false
	for st in plan["steps"]:
		if st["status"] != "committed":
			return st["action_id"] == "MOVE_TO_KNOWN_LOCATION" and st["target_id"] != state["npcs"][npc_id]["location_id"]
	return false


## True while an NPC is still walking an authored route to its recorded
## location (flag EN_ROUTE:<npc>:<origin>); cleared on actual arrival.
static func en_route(state: Dictionary, npc_id: String) -> bool:
	var f: Dictionary = state["world"]["flags"]
	var prefix := "EN_ROUTE:%s:" % npc_id
	for k in f.keys():
		if String(k).begins_with(prefix) and f[k]:
			return true
	return false


## Shared by validation (proposal time) and execution (step time).
static func check_step_target(state: Dictionary, npc_id: String, action: String, target: String, claim_id: String) -> String:
	var hold := story_hold(state, npc_id)
	if hold != "":
		return hold
	var reg := WorldRegistry.data()
	var npc_def := WorldRegistry.npc(npc_id)
	var npc_state: Dictionary = state["npcs"][npc_id]
	match action:
		"MOVE_TO_KNOWN_LOCATION", "LEAVE_NOTE":
			var loc := WorldRegistry.location(target)
			if loc.is_empty():
				return "unknown_location"
			if not loc.get("npc_reachable", false):
				return "location_unreachable"
			if not WorldRegistry.area_implemented(String(loc["area"])):
				return "location_unavailable"
			if not npc_def["allowed_locations"].has(target):
				return "location_not_allowed"
			var from_area := NpcRoutes.area_of(String(npc_state["location_id"]))
			if action == "MOVE_TO_KNOWN_LOCATION" and from_area != "" and from_area != String(loc["area"]) \
					and NpcRoutes.path(from_area, String(loc["area"])).is_empty():
				return "no_route"  # bodies cross areas only through real doors and roads
		"ASK_KNOWN_NPC":
			if not reg["npcs"].has(target) or target == npc_id:
				return "unknown_npc_target"
			if not npc_def["acquaintances"].has(target):
				return "npc_not_acquainted"
			if not StateOps.npc_available(state, target):
				return "npc_unavailable"
		"SHARE_CLAIM":
			if WorldRegistry.claim(claim_id).is_empty():
				return "unknown_claim"
			if not npc_state["known_claims"].has(claim_id):
				return "claim_not_known"
			if not can_disclose(state, npc_id, claim_id):
				return "disclosure_not_allowed"
			if target != "PLAYER":
				if not reg["npcs"].has(target) or target == npc_id:
					return "unknown_npc_target"
				if not StateOps.npc_available(state, target):
					return "npc_unavailable"
		"OFFER_EXISTING_ITEM":
			if not reg["items"].has(target):
				return "unknown_item"
			if int(npc_state.get("inventory", {}).get(target, 0)) <= 0:
				return "item_not_in_inventory"
		"START_TEMPLATE_EVENT":
			var tpl := WorldRegistry.template(target)
			if tpl.is_empty() or not tpl["npcs"].has(npc_id):
				return "unknown_template"
			for flag in tpl["requires_flags"]:
				if not state["world"]["flags"].get(flag, false):
					return "template_conditions_unmet"
		"REQUEST_PLAYER_HELP":
			if not reg["help_requests"].has(target):
				return "unknown_help_request"
		_:
			return "unknown_action"
	return ""


## Knowledge AND share policy AND story condition must all hold.
static func can_disclose(state: Dictionary, npc_id: String, claim_id: String) -> bool:
	var npc_state: Dictionary = state["npcs"][npc_id]
	if not npc_state["known_claims"].has(claim_id):
		return false
	var policy: Dictionary = WorldRegistry.npc(npc_id).get("share_policy", {}).get(claim_id, {})
	if policy.is_empty():
		return false
	if int(npc_state["trust_hidden"]) < int(policy.get("min_trust", 101)):
		return false
	var any_flags: Array = policy.get("requires_any_flags", [])
	if not any_flags.is_empty():
		var ok := false
		for f in any_flags:
			if state["world"]["flags"].get(f, false):
				ok = true
		if not ok:
			return false
	return true


## True if text mentions a secret the NPC does not actually know (as fact).
static func leaks_unknown_secret(npc_state: Dictionary, text: String) -> bool:
	var lower := text.to_lower()
	var claims: Dictionary = WorldRegistry.data()["claims"]
	for claim_id in claims.keys():
		if npc_state["known_claims"].has(claim_id):
			continue
		for term in claims[claim_id].get("secret_terms", []):
			if lower.contains(String(term).to_lower()):
				return true
	return false
