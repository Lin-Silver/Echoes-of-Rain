class_name NpcRoutes
extends RefCounted
## The physical links between areas that an NPC body can walk through: an exit
## in one area and the spawn it leads to in the next (the same doors and roads
## Lian uses). NPCs never cross areas any other way.

## Links that are not plain "exits" in the area files (handlers of their own).
const EXTRA_LINKS := [
	{"from": "forest", "tile_x": 148, "to": "tower", "spawn": "from_forest"},  # tower road, past the forest
	{"from": "tower", "tile_x": 60, "to": "tower_inner", "spawn": "from_forecourt"},  # maintenance hatch
]

static var _links: Array = []


static func links() -> Array:
	if _links.is_empty():
		for id in WorldRegistry.data()["areas"].keys():
			var f := FileAccess.open("res://data/world/areas/%s.json" % id, FileAccess.READ)
			if f == null:
				continue
			var d: Variant = JSON.parse_string(f.get_as_text())
			if typeof(d) != TYPE_DICTIONARY:
				continue
			for e in d.get("exits", []):
				_links.append({"from": String(id), "tile_x": int(e["tile_x"]), "to": String(e["target_area"]), "spawn": String(e["target_spawn"])})
		_links.append_array(EXTRA_LINKS)
	return _links


static func direct(from_area: String, to_area: String) -> Dictionary:
	for l in links():
		if l["from"] == from_area and l["to"] == to_area:
			return l
	return {}


## Areas walked through from `from_area` to `to_area` (excluding the start);
## [] when they are the same area or not connected.
static func path(from_area: String, to_area: String) -> Array:
	if from_area == to_area:
		return []
	var prev := {from_area: ""}
	var queue: Array = [from_area]
	while not queue.is_empty():
		var a: String = queue.pop_front()
		if a == to_area:
			break
		for l in links():
			if l["from"] == a and not prev.has(l["to"]):
				prev[l["to"]] = a
				queue.append(l["to"])
	if not prev.has(to_area):
		return []
	var out: Array = []
	var cur := to_area
	while cur != from_area:
		out.push_front(cur)
		cur = prev[cur]
	return out


static func area_of(location_id: String) -> String:
	return String(WorldRegistry.location(location_id).get("area", ""))


## The link a walker uses to leave `here` toward the area of `to_location`.
static func exit_toward(here: String, to_location: String) -> Dictionary:
	var p := path(here, area_of(to_location))
	return direct(here, p[0]) if not p.is_empty() else {}


## The link a walker coming from `from_location` uses to enter `here`.
static func entry_from(here: String, from_location: String) -> Dictionary:
	var p := path(area_of(from_location), here)
	if p.is_empty():
		return {}
	var before: String = area_of(from_location) if p.size() == 1 else String(p[p.size() - 2])
	return direct(before, here)
