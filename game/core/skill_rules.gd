class_name SkillRules
extends RefCounted
## Skill roster, learning and loadout validation (decision 22/25).

const PATH := "res://data/skills.json"
static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		var f := FileAccess.open(PATH, FileAccess.READ)
		_data = SaveCodec.normalize(JSON.parse_string(f.get_as_text()))
	return _data


static func skill(id: String) -> Dictionary:
	return data()["skills"].get(id, {})


static func can_edit_loadout(location_id: String) -> bool:
	return data()["loadout_locations"].has(location_id)


static func record_skill(record_id: String) -> String:
	return String(data()["records"].get(record_id, ""))


## "" if valid, else a reason. Loadout = up to 3 distinct learned actives of
## the player's class, edited only at an allowed location.
static func check_loadout(player_state: Dictionary, actives: Array, location_id: String) -> String:
	if not can_edit_loadout(location_id):
		return "loadout_location"
	if actives.size() > int(data()["active_slots"]):
		return "too_many_actives"
	var seen := {}
	for id in actives:
		var s := skill(String(id))
		if s.is_empty() or s["slot"] != "active":
			return "not_active_skill"
		if s["class"] != player_state["class_id"]:
			return "wrong_class"
		if not player_state["learned_skills"].has(id):
			return "not_learned"
		if seen.has(id):
			return "duplicate"
		seen[id] = true
	return ""


## Ultimate and passives are auto-slotted once learned (1 + 2 slots).
static func equipped_ultimate(player_state: Dictionary) -> String:
	for id in player_state["learned_skills"]:
		if skill(id).get("slot", "") == "ultimate":
			return id
	return ""


static func equipped_passives(player_state: Dictionary) -> Array:
	return player_state["learned_skills"].filter(func(id: String) -> bool: return skill(id).get("slot", "") == "passive").slice(0, 2)


static func passive_total(player_state: Dictionary, stat: String) -> float:
	var t := 0.0
	for id in equipped_passives(player_state):
		if skill(id)["stat"] == stat:
			t += float(skill(id)["value"])
	return t
