class_name QuestRules
extends RefCounted
## R25 quest log: the quests Lian has taken on, read from the saved state only
## (flags, NPC locations, the player's area), plus which one she tracks. The
## guide trail, the map star, the NPC marker and the HUD line all follow the
## tracked quest (GuideRules.objective). A quest is
##   {id, kind: "main"|"site"|"side", title, desc, step, done, optional, objective}
## where title/desc/step are translation keys and objective is a GuideRules
## objective ({} when there is nothing to point at).
## world.tracked_quest holds the player's choice ("" = the main quest). A
## choice that is no longer active (finished, or never taken on) falls back to
## the main quest, so the guide can never point at a finished errand.

const SITE_ORDER := ["forest", "mine", "archive"]
const SITE_FLAG := {"forest": "E_F_VERIFIED", "mine": "E_M_VERIFIED", "archive": "E_S_VERIFIED"}

## Optional errands, in the order they can first be taken on. Each is taken on
## when `taken` is set, finished when `done` is set, and leads to `npc`.
## (S04 is dropped, not finished, when the player turns the night down.)
const SIDE := [
	{"id": "side_s04", "taken": "S04_INVITED", "done": "LING_LIBRARY_NIGHT", "dropped": "S04_DECLINED", "npc": "NPC_LING"},
	{"id": "side_n04", "taken": "N04_LETTER", "done": "N04_DELIVERED", "npc": "NPC_GU"},
	{"id": "side_n03", "taken": "N03_KIT", "done": "N03_DONE", "npc": "NPC_YAN"},
	{"id": "side_n01", "taken": "N01_BOOK_FOUND", "done": "N01_DONE", "npc": "NPC_LING"},
	{"id": "side_n05", "taken": "N05_FOR_QI", "done": "N05_RECORDED", "npc": "NPC_QI"},
	{"id": "side_n06", "taken": "N06_PLAN", "done": "N06_DONE", "npc": "NPC_YAN"},
]


## Every quest taken on so far: the active ones first (main, sites, errands),
## then the finished ones.
static func quests(s: Dictionary) -> Array:
	var fl: Dictionary = s["world"]["flags"]
	var f := func(k: String) -> bool: return fl.has(k)
	var active: Array = []
	var done: Array = []
	# The main story: one entry per part, the current one active.
	var parts := _main_parts(s)
	for i in parts.size():
		var p: Dictionary = parts[i]
		var cur: bool = i == parts.size() - 1 and not f.call("FREE_EXPLORE_10")
		var q := {"id": "main" if cur else "main_" + String(p["part"]), "kind": "main", "title": p["title"], "desc": p["desc"],
			"step": main_step_key(s) if cur else "QL_STEP_DONE", "done": not cur, "optional": false,
			"objective": GuideRules.main_objective(s) if cur else {}}
		(active if cur else done).append(q)
	# The three investigations, once they are open to her.
	if f.call("CLASS_2") and f.call("QUEST_INVESTIGATIONS_OPEN"):
		for site in SITE_ORDER:
			var finished: bool = f.call(SITE_FLAG[site])
			var q := {"id": "site_" + site, "kind": "site", "title": "QL_SITE_%s_T" % site.to_upper(),
				"desc": "QL_SITE_%s_D" % site.to_upper(), "done": finished,
				# two kinds already open the tower: a third one is extra
				"optional": f.call("GATHER_3"),
				"step": "QL_STEP_DONE" if finished else site_step_key(s, site),
				"objective": {} if finished else site_objective(s, site)}
			(done if finished else active).append(q)
	# Optional errands she has taken on.
	for d in SIDE:
		if not f.call(d["taken"]):
			continue
		var finished: bool = f.call(d["done"])
		if not finished and d.has("dropped") and f.call(d["dropped"]):
			continue
		var key := String(d["id"]).to_upper().trim_prefix("SIDE_")
		var q := {"id": d["id"], "kind": "side", "title": "QL_%s_T" % key, "desc": "QL_%s_D" % key,
			"step": "QL_STEP_DONE" if finished else "QL_%s_S" % key, "done": finished, "optional": true,
			"objective": {} if finished else npc_objective(s, String(d["npc"]))}
		(done if finished else active).append(q)
	return active + done


static func find(s: Dictionary, id: String) -> Dictionary:
	for q in quests(s):
		if q["id"] == id:
			return q
	return {}


## The quest the guide follows: the player's choice while it is still active,
## else the main quest ("" once the chapter is over and nothing is chosen).
static func tracked(s: Dictionary) -> String:
	var want := String(s["world"].get("tracked_quest", ""))
	var actives := quests(s).filter(func(q: Dictionary) -> bool: return not q["done"])
	for q in actives:
		if want != "" and q["id"] == want:
			return want
	for q in actives:
		if q["id"] == "main":
			return "main"
	return ""


## Can the player track this quest now?
static func can_track(s: Dictionary, id: String) -> bool:
	var q := find(s, id)
	return not q.is_empty() and not q["done"]


## Where the tracked quest leads now.
static func objective(s: Dictionary) -> Dictionary:
	var id := tracked(s)
	if id == "" or String(s["player"]["area"]) == "dream":
		return GuideRules.main_objective(s)
	return Dictionary(find(s, id).get("objective", {}))


## The HUD line for the tracked quest (a translation key).
static func tracked_step_key(s: Dictionary) -> String:
	var id := tracked(s)
	if id == "" or id == "main":
		return main_step_key(s)
	return String(find(s, id).get("step", ""))


## --- Main story ---------------------------------------------------------------

## The parts of the main story reached so far, oldest first.
static func _main_parts(s: Dictionary) -> Array:
	var fl: Dictionary = s["world"]["flags"]
	var out: Array = [{"part": "arrival", "title": "QL_MAIN_ARRIVAL_T", "desc": "QL_MAIN_ARRIVAL_D"}]
	if fl.has("QUEST_INVESTIGATIONS_OPEN"):
		out.append({"part": "che", "title": "QUEST_FIND_CHE", "desc": "QL_MAIN_CHE_D"})
	if fl.has("RESCUE_5"):
		out.append({"part": "core", "title": "QL_MAIN_CORE_T", "desc": "QL_MAIN_CORE_D"})
	if fl.has("RESOLUTION_7"):
		out.append({"part": "epilogue", "title": "QL_MAIN_EPILOGUE_T", "desc": "QL_MAIN_EPILOGUE_D"})
	return out


## The main story's current step (the HUD line when the main quest is tracked).
static func main_step_key(s: Dictionary) -> String:
	var fl: Dictionary = s["world"]["flags"]
	var f := func(k: String) -> bool: return fl.has(k)
	var area_id := String(s["player"]["area"])
	if area_id == "dream":
		return "QUEST_DREAM"
	if f.call("RESOLUTION_7"):
		if f.call("FREE_EXPLORE_10"):
			return "QUEST_C32"
		if f.call("C30_DONE"):
			return "QUEST_C31"
		if not f.call("PENDANT_8"):
			return "QUEST_C29"
		if not f.call("EV_CHE_REUNION"):
			return "QUEST_C28"
		return "QUEST_C30"
	if f.call("BOSS_DEFEATED"):
		for plan in ["STABILIZE", "ISOLATE", "PRESERVE"]:
			if f.call("PLAN_" + plan):
				return "QUEST_E_" + plan
		return "QUEST_C27" if area_id == "tower_core" else "QUEST_AFTER_BOSS"
	if area_id == "tower_core":
		return "QUEST_C25"
	if f.call("RESCUE_5"):
		return "QUEST_AFTER_RESCUE"
	if area_id == "tower":
		return "QUEST_TOWER_HATCH" if f.call("TOWER_INNER_PATH_FOUND") else "QUEST_TOWER_FORECOURT"
	if area_id == "tower_inner":
		if not f.call("E_T_VERIFIED"):
			return "QUEST_C22"
		return "QUEST_C24" if f.call("RESCUE_DOOR_OPEN") else "QUEST_C23"
	if not f.call("MEET_LING"):
		return "QUEST_TALK_LING"
	if not f.call("QUEST_INVESTIGATIONS_OPEN"):
		return "QUEST_GO_LIBRARY"
	if not f.call("CLASS_2"):
		return "QUEST_CHOOSE_WEAPON"
	if f.call("GATHER_3"):
		return "QUEST_TOWER_READY" if f.call("C20_LINKED") else "QUEST_LINK_EVIDENCE"
	if area_id == "archive" and not f.call("E_S_VERIFIED"):
		return "QUEST_ARCHIVE"
	if area_id == "forest" and not f.call("E_F_VERIFIED"):
		return "QUEST_COLLECTOR"
	if area_id == "mine" and not f.call("E_M_VERIFIED"):
		return "QUEST_MINE"
	if not s["world"]["evidence_ids"].is_empty():
		return "QUEST_CONTINUE_INVESTIGATION" if area_id == "town" else "QUEST_RETURN_TOWN"
	return "QUEST_INVESTIGATE"


## --- Investigations and errands ---------------------------------------------------

## Inside the site: its next physical step; anywhere else: the site itself.
static func site_objective(s: Dictionary, site: String) -> Dictionary:
	var fl: Dictionary = s["world"]["flags"]
	if String(s["player"]["area"]) == site:
		return GuideRules.site_step(site, func(k: String) -> bool: return fl.has(k))
	return {"area": site}


static func site_step_key(s: Dictionary, site: String) -> String:
	if String(s["player"]["area"]) == site:
		return {"forest": "QUEST_COLLECTOR", "mine": "QUEST_MINE", "archive": "QUEST_ARCHIVE"}[site]
	return "QL_SITE_%s_GO" % site.to_upper()


## Where an NPC is now (their saved location's area); {} if nowhere known.
static func npc_objective(s: Dictionary, npc_id: String) -> Dictionary:
	var loc := WorldRegistry.location(String(s["npcs"].get(npc_id, {}).get("location_id", "")))
	var a := String(loc.get("area", ""))
	return {} if a == "" else {"area": a, "npc": npc_id}
