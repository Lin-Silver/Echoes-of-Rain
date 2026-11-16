extends TestCase
## Shared helpers for the epilogue suites (C28-C32). State is set up by labelled
## commits (rule setup) after a resolution; every step after that uses the real
## World: area changes through change_area, real triggers and NPC talks.

const W := preload("res://scenes/world/world.gd")

var bot: PlaythroughBot
var _seen: Array = []


func _stop() -> void:
	if bot != null and is_instance_valid(bot.world):
		bot.world.queue_free()
	if bot != null:
		bot.queue_free()
	SaveManager.delete_all()
	Settings.values["ai_enabled"] = true
	await get_tree().process_frame


## After a saved resolution, in the core (rule setup). trust = Ling's hidden trust.
func _resolved(res: String = "STABILIZE", ling_loc: String = "TOWN_LIBRARY", trust: int = 50, flags: Array = [], evidence: Array = ["E_F", "E_S"]) -> void:
	SaveManager.delete_all()
	GameState.new_game()
	Settings.values["gateway_url"] = "http://127.0.0.1:9"
	Settings.values["ai_enabled"] = false
	var ops: Array = [{"op": "set_flag", "key": "CLASS_2"}, {"op": "set_player", "key": "class_id", "value": "WARRIOR"},
		{"op": "set_flag", "key": "MEET_LING"}, {"op": "meet_npc", "npc": "NPC_LING"}, {"op": "set_flag", "key": "ARRIVAL_NOTICE_SEEN"},
		{"op": "set_flag", "key": "C01_STALL_SEEN"}, {"op": "set_flag", "key": "QUEST_INVESTIGATIONS_OPEN"}, {"op": "set_flag", "key": "S03_DONE"},
		{"op": "set_flag", "key": "C20_LINKED"}, {"op": "set_flag", "key": "S04_INVITED"}, {"op": "set_flag", "key": "S04_DECLINED"},
		{"op": "set_flag", "key": "S04_FALLBACK_OFFERED"}, {"op": "milestone", "id": "RESCUE_5"}, {"op": "set_flag", "key": "TOWER_MAINTENANCE_LOG"},
		{"op": "npc_location", "npc": "NPC_CHE", "location": "TOWER_WATCH_ROOM"}, {"op": "npc_location", "npc": "NPC_LING", "location": ling_loc},
		{"op": "boss_victory"}, {"op": "milestone", "id": "WARDEN_6"}, {"op": "milestone", "id": "RESOLUTION_7"},
		{"op": "set_flag", "key": "RESOLUTION_" + res}, {"op": "set_flag", "key": "C27_SEEN"}]
	for f in flags:
		ops.append({"op": "set_flag", "key": f})
	check(GameState.commit("SETUP", ops, "story", false), "setup")
	for e in evidence + ["E_T"]:
		GameState.commit("TEST:" + e, [{"op": "add_evidence", "id": e, "source": "test setup"}], "story", false)
	for id in ["FT_TOWN_GATE", "FT_FOREST_ENTRANCE", "FT_TOWER_FORECOURT"]:
		GameState.commit("T:" + id, [{"op": "activate_node", "id": id, "kind": "travel"}], "story", false)
	GameState.data["npcs"]["NPC_LING"]["trust_hidden"] = trust
	GameState.data["player"]["area"] = "tower_core"
	GameState.data["player"]["position"] = []
	GameState.data["player"]["spawn_tag"] = "x:150"  # outside the pendant trigger
	bot = PlaythroughBot.new()
	bot.shot_cb = func(n: String) -> void: _seen.append(n)
	add_child(bot)
	await bot.start_world()
	await bot.wait_idle()


## A real area change (travel time passes).
func _go(area_id: String, spawn: String) -> void:
	bot.world.change_area(area_id, spawn)
	check(await bot.wait_area(area_id), "arrived in " + area_id)
	await bot._frames(5)
	await bot.wait_idle()


func _loc(npc: String) -> String:
	return String(GameState.npc(npc)["location_id"])


func _ledger(id: String) -> int:
	return GameState.data["event_ledger"]["applied_event_ids"].count(id)


## Out of the tower and into town (rule setup leaves the pendant done).
func _walk_home(attend_choice: Array) -> void:
	await _go("tower_inner", "from_core")        # rest 2
	eq(_loc("NPC_CHE"), "TOWER_WATCH_ROOM", "A-Che still resting in the watch room")
	await _go("tower", "from_inner")             # leg 1
	eq(_loc("NPC_CHE"), "TOWER_FORECOURT", "leg 1: forecourt")
	await _go("town", "x:208")                   # leg 2 (fixed-node travel)
	eq(_loc("NPC_CHE"), "TOWN_BELL_TOWER_ROAD", "leg 2: tower road")
	await _go("forest", "from_town")       # leg 3: arrival while Lian is away (they wait)
	bot.choices = attend_choice


## Waits (dialogue autopilot running) until cond() is true; false on timeout.
func _until(cond: Callable, max_frames: int = 3600) -> bool:
	for i in max_frames:
		if cond.call():
			return true
		await bot._frames(1)
	return cond.call()


## The reunion needs both of them really at the square: wait for it, then idle.
func _await_reunion() -> void:
	check(await _until(func() -> bool: return GameState.has_flag("EV_CHE_REUNION")), "the reunion happened once both had arrived")
	await bot.wait_idle()
