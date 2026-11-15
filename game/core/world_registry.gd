class_name WorldRegistry
extends RefCounted
## Read-only access to res://data/world/registry.json (cached).

const PATH := "res://data/world/registry.json"

static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		var f := FileAccess.open(PATH, FileAccess.READ)
		assert(f != null, "registry.json missing")
		var parsed: Variant = JSON.parse_string(f.get_as_text())
		assert(typeof(parsed) == TYPE_DICTIONARY, "registry.json invalid")
		# JSON numbers parse as floats; keep counts/thresholds as ints.
		_data = SaveCodec.normalize(parsed)
	return _data


static func npc_ids() -> Array:
	var ids: Array = data()["npcs"].keys()
	ids.sort()
	return ids


static func npc(npc_id: String) -> Dictionary:
	return data()["npcs"].get(npc_id, {})


static func location(location_id: String) -> Dictionary:
	return data()["locations"].get(location_id, {})


static func claim(claim_id: String) -> Dictionary:
	return data()["claims"].get(claim_id, {})


static func template(template_id: String) -> Dictionary:
	return data()["templates"].get(template_id, {})


static func limit(key: String) -> int:
	return int(data()["ai_limits"][key])


static func area_implemented(area_id: String) -> bool:
	return bool(data()["areas"].get(area_id, {}).get("implemented", false))
