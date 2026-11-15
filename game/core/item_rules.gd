class_name ItemRules
extends RefCounted
## Deterministic equipment generation, upgrades and stat aggregation.
## Randomness is seeded from the (unique) event id that grants the item, so
## replaying the same event can never produce a different or second item.

const PATH := "res://data/items.json"
static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		var f := FileAccess.open(PATH, FileAccess.READ)
		_data = SaveCodec.normalize(JSON.parse_string(f.get_as_text()))
	return _data


static func rng_for(seed_text: String) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = hash(seed_text)
	return r


static func pool_for(base_id: String) -> Array:
	var base: Dictionary = data()["bases"][base_id]
	var slot := String(base["slot"])
	var pool: Array = data()["affix_pools"]["accessory" if slot == "accessory" else slot]
	# Class weapons never roll the other class's attack stat.
	if base["class"] == "WARRIOR":
		pool = pool.filter(func(s: String) -> bool: return s != "elem_atk")
	elif base["class"] == "MAGE":
		pool = pool.filter(func(s: String) -> bool: return s != "atk")
	return pool


## Creates an equipment instance. uid is derived from the seed (stable).
static func generate(base_id: String, quality: String, seed_text: String) -> Dictionary:
	var d := data()
	assert(d["bases"].has(base_id) and d["qualities"].has(quality))
	var r := rng_for(seed_text)
	var q: Dictionary = d["qualities"][quality]
	var pool: Array = pool_for(base_id).duplicate()
	var affixes: Array = []
	for i in mini(int(q["affixes"]), pool.size()):
		var stat: String = pool.pop_at(r.randi_range(0, pool.size() - 1))
		affixes.append({"stat": stat, "value": _roll(stat, float(q["mult"]), r)})
	return {"uid": "it_" + seed_text.sha256_text().left(12), "base": base_id, "quality": quality, "level": 0, "affixes": affixes}


static func _roll(stat: String, mult: float, r: RandomNumberGenerator) -> int:
	var rng: Array = data()["affix_ranges"][stat]
	return maxi(1, int(round(r.randi_range(int(rng[0]), int(rng[1])) * mult)))


static func roll_quality(table: Dictionary, r: RandomNumberGenerator) -> String:
	var x := r.randf()
	var acc := 0.0
	for qname in ["common", "fine", "rare", "unique"]:
		acc += float(table.get(qname, 0.0))
		if x < acc:
			return qname
	return "common"


## Loot for one kill/chest, fully determined by the event id.
static func roll_loot(table_id: String, event_id: String) -> Dictionary:
	var t: Dictionary = data()["loot_tables"][table_id]
	var r := rng_for(event_id)
	var out := {"coins": r.randi_range(int(t["coins"][0]), int(t["coins"][1])), "materials": {}, "equipment": []}
	for m in t["materials"].keys():
		if r.randf() < float(t["materials"][m]):
			out["materials"][m] = 1
	if r.randf() < float(t["equipment_chance"]):
		var pool: Array = t["equipment_pool"]
		var base: String = pool[r.randi_range(0, pool.size() - 1)]
		out["equipment"].append(generate(base, roll_quality(t["qualities"], r), event_id + ":eq"))
	return out


## Upgrade cost for the item's next level, or {} at max level.
static func upgrade_cost(item: Dictionary) -> Dictionary:
	var u: Dictionary = data()["upgrade"]
	var lvl := int(item["level"])
	if lvl >= int(u["max_level"]):
		return {}
	return {"coins": int(u["coin_cost"][lvl]), "material": String(u["material"]), "amount": int(u["material_cost"][lvl])}


## Returns the upgraded copy. Existing affixes are only ever strengthened,
## never rerolled; unlock levels add one new affix if below the quality cap.
static func upgraded(item: Dictionary) -> Dictionary:
	var u: Dictionary = data()["upgrade"]
	var out: Dictionary = item.duplicate(true)
	out["level"] = int(item["level"]) + 1
	for a in out["affixes"]:
		a["value"] = int(a["value"]) + maxi(1, int(round(float(a["value"]) * float(u["affix_growth"]))))
	var cap := int(data()["qualities"][item["quality"]]["cap"])
	if u["unlock_levels"].has(out["level"]) and out["affixes"].size() < cap:
		var have: Array = out["affixes"].map(func(a: Dictionary) -> String: return a["stat"])
		var pool: Array = pool_for(item["base"]).filter(func(s: String) -> bool: return not have.has(s))
		if not pool.is_empty():
			var r := rng_for(String(item["uid"]) + ":lv" + str(out["level"]))
			var stat: String = pool[r.randi_range(0, pool.size() - 1)]
			out["affixes"].append({"stat": stat, "value": _roll(stat, float(data()["qualities"][item["quality"]]["mult"]), r)})
	return out


## Sum of base + affix stats over equipped items.
static func equipment_stats(player_state: Dictionary) -> Dictionary:
	var total := {"atk": 0, "elem_atk": 0, "def": 0, "hp": 0, "crit": 0, "resource_eff": 0}
	var by_uid := {}
	for it in player_state.get("items", []):
		by_uid[it["uid"]] = it
	for slot in player_state.get("equipment", {}).keys():
		var it: Variant = by_uid.get(player_state["equipment"][slot])
		if it == null:
			continue
		var base: Dictionary = data()["bases"][it["base"]]["base"]
		for s in base.keys():
			total[s] += int(base[s])
		for a in it["affixes"]:
			total[a["stat"]] += int(a["value"])
	return total


static func slot_accepts(slot: String, base_id: String) -> bool:
	var bslot := String(data()["bases"][base_id]["slot"])
	return slot == bslot or (bslot == "accessory" and slot.begins_with("accessory"))
