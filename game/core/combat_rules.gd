class_name CombatRules
extends RefCounted
## Deterministic combat math shared by player, enemies and tests.
## All numbers are first-pass tuning values (GDD §15: not user-confirmed).

const ELEMENTS := ["fire", "frost", "lightning"]
## Candidate reactions from GDD §4.3 (both orders trigger).
const REACTIONS := {
	"fire+frost": {"id": "melt", "mult": 1.6},
	"fire+lightning": {"id": "overload", "mult": 1.4, "aoe": 64.0},
	"frost+lightning": {"id": "shatter", "mult": 1.3, "res_down": 0.2},
}
const AURA_DURATION := 6.0

const WARRIOR := {
	"max_hp": 120, "defense": 4,
	"combo": [
		{"damage": 10, "windup": 0.08, "active": 0.10, "recover": 0.16, "reach": Vector2(40, 30), "knockback": 80.0},
		{"damage": 12, "windup": 0.07, "active": 0.10, "recover": 0.18, "reach": Vector2(44, 30), "knockback": 90.0},
		{"damage": 18, "windup": 0.12, "active": 0.12, "recover": 0.30, "reach": Vector2(52, 34), "knockback": 220.0},
	],
	"combo_window": 0.35,
	"parry_window": 0.15,
	"guard_reduction": 0.7,
	"rage_per_hit": 6, "rage_per_parry": 20, "rage_max": 100,
}
const MAGE := {
	"max_hp": 90, "defense": 2,
	"bolt": {"damage": 8, "speed": 380.0, "cooldown": 0.28, "mana": 0},
	"charged_bolt": {"damage": 22, "speed": 460.0, "mana": 12, "charge_time": 0.45, "pierce": true},
	"mana_max": 100, "mana_regen": 9.0,
}


static func class_def(class_id: String) -> Dictionary:
	return WARRIOR if class_id == "WARRIOR" else MAGE


## Final damage after defense and guard; never below 1 for a landed hit.
static func damage(base: float, defense: float, guard_reduction: float = 0.0) -> int:
	var d := maxf(base - defense, 1.0) * (1.0 - clampf(guard_reduction, 0.0, 1.0))
	return maxi(int(round(d)), 0 if guard_reduction >= 1.0 else 1)


## Applies an element to a target's aura. Returns {aura, reaction (or {}), mult}.
static func apply_element(current_aura: String, element: String) -> Dictionary:
	if element == "" or not ELEMENTS.has(element):
		return {"aura": current_aura, "reaction": {}, "mult": 1.0}
	if current_aura == "" or current_aura == element:
		return {"aura": element, "reaction": {}, "mult": 1.0}
	var pair := [current_aura, element]
	pair.sort()
	var key := "%s+%s" % pair
	var r: Dictionary = REACTIONS.get(key, {})
	# A reaction consumes the existing aura.
	return {"aura": "", "reaction": r, "mult": float(r.get("mult", 1.0))}


## Parry succeeds only inside the window measured from the block press.
static func is_parry(block_held_time: float, window: float) -> bool:
	return block_held_time >= 0.0 and block_held_time <= window
