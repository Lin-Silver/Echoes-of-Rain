class_name ConvergenceRules
extends RefCounted
## GATHER_3 (Chapter_01_Story.md §4): any TWO distinct verified evidence
## classes among E_F / E_M / E_S qualify for the tower convergence. Order does
## not matter and the third route stays optional.

const ROUTE_EVIDENCE := ["E_F", "E_M", "E_S"]


static func verified_routes(state: Dictionary) -> Array:
	var out: Array = []
	for e in ROUTE_EVIDENCE:
		var ev: Dictionary = state["world"]["evidence"].get(e, {})
		if ev.get("status", "") == "verified":
			out.append(e)
	return out


static func tower_ready(state: Dictionary) -> bool:
	return verified_routes(state).size() >= 2
