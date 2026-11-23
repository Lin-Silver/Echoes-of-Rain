class_name GuideRules
extends RefCounted
## Where the current objective is (R23 guide trail and map star). Pure: reads
## the saved state only. objective() names an area and a target in it:
##   {"area": id, "npc": NPC_ID} | {"area": id, "id": interactable_id}
##   | {"area": id, "anchor": anchor} | {"area": id, "tile": x} | {"area": id}
## or {} when there is nothing to point at (free exploration). The world turns
## it into a point: in that area the target itself, elsewhere the door or road
## of the first step toward that area (NpcRoutes, the same links NPCs walk).

## Investigation sites and where their next physical step is.
const SITES := {"archive": "E_S_VERIFIED", "mine": "E_M_VERIFIED", "forest": "E_F_VERIFIED"}


## Where the guide points: the tracked quest's objective (QuestRules; the main
## quest unless the player chose another in the quest log).
static func objective(s: Dictionary) -> Dictionary:
	return QuestRules.objective(s)


## The main story's next objective.
static func main_objective(s: Dictionary) -> Dictionary:
	var fl: Dictionary = s["world"]["flags"]
	var f := func(k: String) -> bool: return fl.has(k)
	var here := String(s["player"]["area"])
	if here == "dream":
		return {} if f.call("DREAM_0") else {"area": "dream", "id": "instrument"}
	if f.call("RESOLUTION_7"):
		if f.call("FREE_EXPLORE_10"):
			return {}
		if f.call("C30_DONE"):
			return {"area": "town", "anchor": "gate"}  # C31: the goodbye at the west gate
		if not f.call("PENDANT_8"):
			return {"area": "tower_core", "tile": 17}  # C29: the crystal still resonates
		if not f.call("EV_CHE_REUNION"):
			return {"area": "town", "anchor": "square"}  # C28: A-Che walks home
		return {"area": "town", "anchor": "library"}  # C30: Qi's last record
	if f.call("BOSS_DEFEATED"):
		return {"area": "tower_core", "id": "core_console"}
	if f.call("RESCUE_5"):
		return {"area": "tower_core", "tile": 23}  # the core and its Warden
	if f.call("C20_LINKED") and f.call("TOWER_ACCESS_READY"):
		return _tower_step(f)
	if f.call("GATHER_3"):
		return {"area": "tower"}  # the linkage plays in town or at the tower fence
	if not f.call("MEET_LING"):
		return {"area": "town", "npc": "NPC_LING"}
	if not f.call("QUEST_INVESTIGATIONS_OPEN"):
		return {"area": "town", "anchor": "library"}
	if not f.call("CLASS_2"):
		return {"area": "town", "id": "supply_crate"}
	if SITES.has(here) and not f.call(SITES[here]):
		return site_step(here, f)
	var open: Array = SITES.keys().filter(func(a: String) -> bool: return not f.call(SITES[a]))
	if open.is_empty():
		return {}
	if here != "town":
		return {"area": "town"}  # back the way she came; the town decides the next site
	# In town: the nearest unfinished site's door by walking distance.
	var px := float(s["player"]["position"][0]) if s["player"]["position"].size() == 2 else 0.0
	var doors := {"archive": 58, "mine": 98, "forest": 119}
	open.sort_custom(func(a: String, b: String) -> bool: return absf(doors[a] * 32.0 - px) < absf(doors[b] * 32.0 - px))
	return {"area": open[0]}


static func site_step(area: String, f: Callable) -> Dictionary:
	match area:
		"archive":
			if not f.call("S_ARCHIVE_MISSING_PAGE_FOUND"):
				return {"area": area, "id": "public_ledger"}
			return {"area": area, "id": "collation_desk"}
		"mine":
			if not f.call("M_TOOL_ACCESS"):
				return {"area": area, "id": "tool_cabinet"}
			return {"area": area, "id": "prism_view"}
		"forest":
			for n in ["1", "2", "3"]:  # the panel only compares once all three contacts are read
				if not f.call("F03_CONTACT_" + n):
					return {"area": area, "id": "contact_" + n}
			return {"area": area, "id": "collector_panel"}
	return {"area": area}


static func _tower_step(f: Callable) -> Dictionary:
	if not f.call("C22_ENTERED"):
		return {"area": "tower", "id": "maint_hatch"}
	if not f.call("E_T_VERIFIED"):
		return {"area": "tower_inner", "id": "receiver"}
	if not f.call("RESCUE_DOOR_OPEN"):
		return {"area": "tower_inner", "id": "safety_door"}
	return {"area": "tower_inner", "tile": 72}
