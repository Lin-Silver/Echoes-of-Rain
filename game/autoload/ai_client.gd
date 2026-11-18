extends Node
## Client for the game-specific Cloudflare Worker API (never a generic LLM
## proxy). Sends only whitelisted context; auth is a short-lived bearer token
## from /v1/session. Any failure -> caller falls back to offline presets and
## shows "free AI dialogue unavailable" instead of pretending.

signal status_changed(status: String)
## A dialogue started with begin_dialogue() has its answer (R15). The ticket
## says which request it belongs to: a reply nobody waits for any more (the
## player cancelled, left, loaded another save) is simply not used.
signal reply_ready(ticket: int, result: Dictionary)

const TIMEOUT_SEC := 15.0  # status / session, and the dialogue default
## Dialogue only: a real-provider gateway sends timeout_hint_sec in /v1/status
## (model latency). Status and session keep the short limit, so a lost network
## is reported quickly instead of after a model-length wait.
var timeout_sec := TIMEOUT_SEC
const MAX_TEXT := 1200

## "disabled" | "unknown" | "online" | "offline"
var status := "unknown"
## Provider label reported by the gateway, e.g. "mock". Shown in UI so a mock
## response is never presented as a real model.
var provider := ""
var _token := ""
var _token_expiry_ms := 0


func _ready() -> void:
	Settings.changed.connect(func(key: String) -> void:
		if key == "ai_enabled" or key == "gateway_url":
			_token = ""
			_set_status("unknown" if Settings.get_value("ai_enabled", true) else "disabled"))
	if not Settings.get_value("ai_enabled", true):
		status = "disabled"


func enabled() -> bool:
	return bool(Settings.get_value("ai_enabled", true))


func base_url() -> String:
	return String(Settings.get_value("gateway_url", "")).trim_suffix("/")


func check_status() -> String:
	if not enabled():
		_set_status("disabled")
		return status
	var r := await _http(HTTPClient.METHOD_GET, "/v1/status", null, false)
	if r["code"] == 200 and typeof(r["json"]) == TYPE_DICTIONARY and r["json"].get("available", false):
		provider = String(r["json"].get("provider", ""))
		timeout_sec = clampf(float(r["json"].get("timeout_hint_sec", TIMEOUT_SEC)), 10.0, 180.0)
		_set_status("online")
	else:
		_set_status("offline")
	return status


## Builds the whitelisted request body (contracts/npc_dialogue_request v1).
func build_request(npc_id: String, player_text: String) -> Dictionary:
	var s: Dictionary = GameState.data
	var npc_state: Dictionary = s["npcs"][npc_id]
	var memories: Array = []
	for m in npc_state["memories"].slice(-12):
		memories.append({"event_id": String(m["event_id"]).left(96), "summary": String(m["summary"]).left(360), "kind": memory_kind(m, npc_state.get("action_plan"))})
	# Every context field is limited to what THIS NPC has a source for
	# (KnowledgeFilter, default deny): world events, evidence, and templates
	# whose conditions it could know about. Its own memories and disclosable
	# claims are its own knowledge; the location is where it meets Lian.
	var world_events: Array = []
	for e in KnowledgeFilter.known_events(s, npc_id):
		if String(e).length() <= 96:
			world_events.append(e)
	var templates: Array = []
	var tpls: Dictionary = WorldRegistry.data()["templates"]
	for tid in tpls.keys():
		if not tpls[tid]["npcs"].has(npc_id):
			continue
		var ok := true
		for f in tpls[tid]["requires_flags"]:
			if not s["world"]["flags"].get(f, false) or not world_events.has(f):
				ok = false
		if ok:
			templates.append(tid)
	var known: Array = []
	for c in npc_state["known_claims"]:
		if ProposalValidator.can_disclose(s, npc_id, c):
			known.append(c)
	# Reports the NPC only heard, with who told it (never presented as fact).
	var heard: Array = []
	var seen := {}
	for rc in npc_state.get("received_claims", []):
		var cid := String(rc.get("claim", ""))
		if cid == "" or known.has(cid) or seen.has(cid) or String(rc.get("claim_type", "")) == "fact":
			continue
		var from := String(rc.get("sender", ""))
		if not (WorldRegistry.data()["npcs"].has(from) or from == "PLAYER"):
			continue
		seen[cid] = true
		heard.append({"claim_id": cid, "from": from})
	var out := {
		"schema_version": 1,
		"request_id": "req-" + _random_hex(16),
		"npc_id": npc_id,
		"player_text": player_text.strip_edges().left(MAX_TEXT),
		"context": {
			"story_revision": int(s["story_revision"]),
			"location_id": String(s["player"]["location_id"]),
			"evidence_ids": KnowledgeFilter.known_evidence(s, npc_id),
			"memory_summaries": memories,
			"allowed_template_ids": templates.slice(0, 15),
			"relationship_band": StateOps.relationship_band(npc_state),
			"world_event_ids": world_events.slice(0, 48),
			"known_claim_ids": known.slice(0, 32),
			"heard_claims": heard.slice(0, 16),
			"share_candidates": share_candidates(s, npc_id),
			"locale": Loc.current_locale(),
		},
	}
	var plan: Variant = current_plan(s, npc_id)
	if plan != null:
		out["context"]["current_plan"] = plan
	return out


## The memory's basis as the model sees it (R15). Free-text model memories
## from saves made before Round 15 ("ai_dialogue") were never checked: they
## stay in the save untouched and are sent as "legacy" (labelled unverified).
## A promise whose exact action is a committed step of her plan is sent as
## kept ("promise_kept"), so it is never read back as still to do.
static func memory_kind(m: Dictionary, plan: Variant = null) -> String:
	var k := String(m.get("kind", "event"))
	if k == "ai_dialogue":
		return "legacy"
	if k == "promise" and typeof(m.get("promise")) == TYPE_DICTIONARY and typeof(plan) == TYPE_DICTIONARY:
		var pr: Dictionary = m["promise"]
		for st in plan.get("steps", []):
			if String(st.get("status", "")) == "committed" and String(st["action_id"]) == String(pr.get("action_id", "")) 					and String(st["target_id"]) == String(pr.get("target_id", "")) and String(st.get("claim_id", "")) == String(pr.get("claim_id", "")):
				return "promise_kept"
	return k if k.length() <= 24 and k == k.to_lower() and not k.contains(" ") else "event"


## Messages this NPC may pass on right now, and to whom: the same knowledge,
## disclosure and reachability checks as a SHARE_CLAIM plan step (R15).
static func share_candidates(s: Dictionary, npc_id: String) -> Array:
	var out: Array = []
	var npc_state: Dictionary = s["npcs"][npc_id]
	for claim in npc_state["known_claims"]:
		for to in WorldRegistry.npc(npc_id).get("acquaintances", []):
			if ProposalValidator.check_step_target(s, npc_id, "SHARE_CLAIM", String(to), String(claim)) == "":
				out.append({"claim_id": String(claim), "to": String(to)})
	return out.slice(0, 16)


## The NPC's own plan as the game holds it (planned / under way / done).
static func current_plan(s: Dictionary, npc_id: String) -> Variant:
	var p: Variant = s["npcs"][npc_id].get("action_plan")
	if typeof(p) != TYPE_DICTIONARY:
		return null
	var steps: Array = []
	for st in p.get("steps", []).slice(0, 6):
		var e := {"action_id": String(st["action_id"]), "target_id": String(st["target_id"]), "status": String(st.get("status", "planned"))}
		if String(st.get("claim_id", "")) != "":
			e["claim_id"] = String(st["claim_id"])
		steps.append(e)
	return {"status": String(p.get("status", "planned")), "steps": steps}


var _ticket := 0


## Starts a dialogue request and returns its ticket; the result arrives with
## reply_ready(ticket, result). Never mutates game state.
func begin_dialogue(npc_id: String, player_text: String) -> int:
	_ticket += 1
	_deliver(_ticket, npc_id, player_text)
	return _ticket


func _deliver(ticket: int, npc_id: String, player_text: String) -> void:
	var r := await request_dialogue(npc_id, player_text)
	reply_ready.emit(ticket, r)


## Returns { ok, error, request, response }. Never mutates game state.
func request_dialogue(npc_id: String, player_text: String) -> Dictionary:
	var request := build_request(npc_id, player_text)
	if not enabled():
		return {"ok": false, "error": "disabled", "request": request, "response": null}
	if request["player_text"] == "":
		return {"ok": false, "error": "empty_text", "request": request, "response": null}
	if not await _ensure_session():
		_set_status("offline")
		return {"ok": false, "error": "no_session", "request": request, "response": null}
	var r := await _http(HTTPClient.METHOD_POST, "/v1/npc/dialogue", request, true, timeout_sec)
	if r["code"] == 401:
		_token = ""
	if r["code"] != 200 or typeof(r["json"]) != TYPE_DICTIONARY:
		if r["code"] == 0 or r["code"] >= 500:
			_set_status("offline")
		return {"ok": false, "error": "http_%d" % r["code"], "request": request, "response": null}
	_set_status("online")
	return {"ok": true, "error": "", "request": request, "response": SaveCodec.normalize(r["json"])}


func _ensure_session() -> bool:
	if _token != "" and Time.get_ticks_msec() < _token_expiry_ms:
		return true
	var r := await _http(HTTPClient.METHOD_POST, "/v1/session", {"nonce": _random_hex(16)}, false)
	if r["code"] != 200 or typeof(r["json"]) != TYPE_DICTIONARY or not r["json"].has("token"):
		return false
	_token = String(r["json"]["token"])
	var ttl := int(r["json"].get("expires_in", 600))
	_token_expiry_ms = Time.get_ticks_msec() + maxi(ttl - 30, 30) * 1000
	return true


func _http(method: int, path: String, body: Variant, auth: bool, limit: float = TIMEOUT_SEC) -> Dictionary:
	var req := HTTPRequest.new()
	req.timeout = limit
	add_child(req)
	var headers := PackedStringArray(["Content-Type: application/json"])
	if auth:
		headers.append("Authorization: Bearer " + _token)
	var payload := "" if body == null else JSON.stringify(body)
	var err := req.request(base_url() + path, headers, method, payload)
	if err != OK:
		req.queue_free()
		return {"code": 0, "json": null}
	var res: Array = await req.request_completed
	req.queue_free()
	var code: int = res[1]
	var text: String = (res[3] as PackedByteArray).get_string_from_utf8()
	return {"code": code, "json": JSON.parse_string(text) if text != "" else null}


func _set_status(s: String) -> void:
	if s != status:
		status = s
		status_changed.emit(s)


static func _random_hex(n: int) -> String:
	var crypto := Crypto.new()
	return crypto.generate_random_bytes(n / 2).hex_encode()
