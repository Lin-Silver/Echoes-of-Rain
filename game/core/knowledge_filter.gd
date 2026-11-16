class_name KnowledgeFilter
extends RefCounted
## What one NPC actually knows about world events, for the AI request context.
## Default deny: an event is known only if the registry's `event_knowledge`
## table gives this NPC a source for it (public record, took part in the scene,
## holds the memory, was told in person). Everything else stays with the player
## (e.g. the pendant moment, the promise at the gate for anyone but Ling).
## The table says who can know; the save says what actually happened.


static func _table() -> Dictionary:
	return WorldRegistry.data().get("event_knowledge", {})


static func _on(state: Dictionary, flag: String) -> bool:
	return bool(state["world"]["flags"].get(flag, false))


## Every event id this NPC has a source for and that is true in this save.
static func known_events(state: Dictionary, npc_id: String) -> Array:
	var t := _table()
	var out: Array = []
	var add := func(ids: Array) -> void:
		for id in ids:
			if _on(state, String(id)) and not out.has(String(id)):
				out.append(String(id))
	add.call(t.get("public", []))
	var after: Dictionary = t.get("public_after", {})
	for gate in after.keys():
		if _on(state, String(gate)):
			add.call(after[gate])
	var witnesses: Dictionary = t.get("witnesses", {})
	for flag in witnesses.keys():
		if witnesses[flag].has(npc_id):
			add.call([flag])
	var told: Dictionary = t.get("told", {})
	for gate in told.keys():
		if _on(state, String(gate)) and told[gate].has(npc_id):
			add.call(told[gate][npc_id])
	if _on(state, "END_HEARD_" + npc_id):  # Lian told this NPC the outcome in person
		add.call(t.get("heard_ending", []))
	var npc_state: Dictionary = state["npcs"][npc_id]
	var by_memory: Dictionary = t.get("by_memory", {})
	for mem in by_memory.keys():
		if npc_state["memory_event_ids"].has(mem):
			add.call(by_memory[mem])
	for e in known_evidence(state, npc_id):
		add.call([String(e) + "_VERIFIED"])
	return out


static func knows(state: Dictionary, npc_id: String, event_id: String) -> bool:
	return known_events(state, npc_id).has(event_id)


## Evidence this NPC watched being verified, or was shown: a memory listed in
## `shown_evidence_memories` covers what was verified by the time of that memory.
static func known_evidence(state: Dictionary, npc_id: String) -> Array:
	var t := _table()
	var npc_state: Dictionary = state["npcs"][npc_id]
	var out: Array = []
	var by_memory: Dictionary = t.get("evidence_by_memory", {})
	var shown: Array = t.get("shown_evidence_memories", [])
	var shown_revision := -1
	for m in npc_state["memories"]:
		if shown.has(String(m["event_id"])):
			shown_revision = maxi(shown_revision, int(m.get("revision", 0)))
	for e in state["world"]["evidence_ids"]:
		var known := false
		for mem in by_memory.keys():
			if by_memory[mem].has(e) and npc_state["memory_event_ids"].has(mem):
				known = true
		var rec: Dictionary = state["world"]["evidence"].get(e, {})
		if shown_revision >= 0 and int(rec.get("revision", 1 << 30)) <= shown_revision:
			known = true
		if known:
			out.append(String(e))
	return out
