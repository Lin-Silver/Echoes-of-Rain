extends Node
## Produces saves from a REAL scripted route (no injected evidence) for Web
## import tests: Warrior (or --class=MAGE), C01-C04 -> Forest (bridge) -> S04 -> Archive with Qi.
##   --out=        town at the archive door, E_F + E_S verified, C20 linkage done
##   --tower-out=  (optional) continues: forecourt (C21), scaffold, hatch; stands
##                 inside the tower at the hatch, nothing decoded yet
##   --door-out=   (optional) continues: C22 decoded (E_T), C23 breaker and both
##                 gates; the bay door has just opened, rescue not yet committed
##   --core-out=   (optional) continues: C24 rescue, through the core door; stands
##                 at the final checkpoint in the core chamber, console not used
##   --travel-out= (optional) continues: C25 + a real Warden fight (bot), back out
##                 to the forecourt; travel is unlocked, nothing used yet
##   --won-out=    (optional) the core chamber right after the real Warden victory
##   --third=mine  (optional) also clear the mine route before the tower (3 routes)
##   --companion-out= (optional) from the won save: STABILIZE resolved through the
##                 real stations, then a LABELLED rule-setup event raises Ling's
##                 trust to 80 and sets LING_LIBRARY_NIGHT (real routes reach ~45),
##                 so the browser can exercise the accepted-companion path
##   --natural-out= (optional) from the won save: STABILIZE resolved through the
##                 real stations and NOTHING else: Ling's trust is what the route
##                 earned (C02 promise, honest S04 answer). The browser continues it
##                 by keyboard (tell Ling, attend the reunion) to the earned companion
##   --bad-out=    (optional) the --out save with NPC_LING.inventory = [] and a
##                 valid hash (production encoder), for the R6-01 Web import check
##   godot --headless --fixed-fps 60 --path game res://tests/make_route_fixture.tscn -- --out=<file.json> [...]

var _args := {}


func _write(key: String, text: String) -> void:
	if not _args.has(key):
		return
	var w := FileAccess.open(_args[key], FileAccess.WRITE)
	w.store_string(text)
	w.close()
	print("FIXTURE WRITTEN ", _args[key], " area=", GameState.data["player"]["area"], " pos=", GameState.data["player"]["position"],
		" evidence=", GameState.data["world"]["evidence_ids"])


func _ready() -> void:
	SaveManager.use_sandbox()  # never touch the player's slot or settings
	Settings.use_sandbox()
	for a in OS.get_cmdline_user_args():
		for k in ["--out", "--tower-out", "--door-out", "--core-out", "--won-out", "--companion-out", "--natural-out", "--travel-out", "--bad-out", "--class", "--third"]:
			if a.begins_with(k + "="):
				_args[k] = a.trim_prefix(k + "=")
	await get_tree().process_frame
	var t: Node = load("res://tests/test_playthrough.gd").new()
	add_child(t)
	await t._new_run(false)
	await t._town_intro(String(_args.get("--class", "WARRIOR")), false)
	await t._forest(false, "bridge")
	await t._s04_library([0, 0])
	await t._archive(true)
	if _args.get("--third", "") == "mine":
		await t._mine("side_shaft", true)
	var ok: bool = t.failures.is_empty() and GameState.has_flag("C20_LINKED")
	if ok:
		_write("--out", SaveManager.export_text())
		var bad := GameState.data.duplicate(true)
		bad["npcs"]["NPC_LING"]["inventory"] = []
		_write("--bad-out", SaveCodec.encode(bad))
	if ok and (_args.has("--tower-out") or _args.has("--door-out") or _args.has("--core-out") or _args.has("--won-out") or _args.has("--travel-out") or _args.has("--companion-out") or _args.has("--natural-out")):
		ok = await _tower(t.bot)
	for f in t.failures:
		print("FAILURE ", f)
	SaveManager.delete_all()
	TestSandbox.cleanup()
	get_tree().quit(0 if ok else 1)


func _tower(bot: PlaythroughBot) -> bool:
	await bot.walk_to(bot.tile_x(104))
	bot.choices = []
	var ok: bool = await bot.use_id("tower_road") and await bot.wait_area("tower")
	ok = ok and await bot.walk_to(bot.tile_x(7))
	await bot.wait_idle()
	ok = ok and await bot.use_id("travel_anchor") and await bot.tower_climb_scaffold()
	ok = ok and await bot.use_id("maint_hatch") and await bot.wait_area("tower_inner")
	if not ok:
		print("FAILURE could not reach the tower interior")
		return false
	_write("--tower-out", SaveManager.export_text())
	for id in ["timing_record_a", "timing_record_b"]:
		ok = ok and await bot.use_id(id)
	ok = ok and await bot.use_id("receiver", [1]) and GameState.has_flag("E_T_VERIFIED")
	ok = ok and await bot.walk_to(bot.tile_x(46))
	await bot.wait_idle()
	for id in ["aux_breaker", "gate_lower"]:
		ok = ok and await bot.use_id(id)
	ok = ok and await bot.bay_climb_upper_gate() and await bot.use_id("gate_upper") and await bot.bay_leave_platform()
	ok = ok and GameState.has_flag("RESCUE_DOOR_OPEN") and not GameState.has_flag("RESCUE_5")
	if not ok:
		print("FAILURE could not open the bay door")
		return false
	_write("--door-out", SaveManager.export_text())
	if not (_args.has("--core-out") or _args.has("--won-out") or _args.has("--travel-out") or _args.has("--companion-out") or _args.has("--natural-out")):
		return true
	ok = await bot.walk_to(bot.tile_x(72))
	await bot.wait_idle()
	ok = ok and GameState.has_flag("RESCUE_5") and await bot.use_id("core_door") and await bot.wait_area("tower_core")
	if not ok:
		print("FAILURE could not reach the core chamber")
		return false
	_write("--core-out", SaveManager.export_text())
	ok = await bot.use_id("core_console", [0]) and await bot.fight_warden(bot.world.boss)
	await bot.wait_idle()
	ok = ok and bool(GameState.data["world"]["fast_travel_unlocked"])
	if ok:
		_write("--won-out", SaveManager.export_text())
	if ok and (_args.has("--companion-out") or _args.has("--natural-out")):
		ok = await bot.use_id("core_console", [0, 0]) and await bot.use_id("prot_line_a", [1]) and await bot.use_id("prot_line_b", [2])
		ok = ok and await bot.wait_area("tower_core")
		await bot.wait_idle()
		ok = ok and GameState.has_flag("RESOLUTION_STABILIZE")
		if not ok:
			return false
		_write("--natural-out", SaveManager.export_text())
		if not _args.has("--companion-out"):
			return true
		GameState.commit("FIXTURE:RULE_SETUP_COMPANION", [{"op": "set_flag", "key": "LING_LIBRARY_NIGHT"}], "story", false)
		GameState.data["npcs"]["NPC_LING"]["trust_hidden"] = 80  # labelled rule setup (see the event above)
		_write("--companion-out", SaveManager.export_text())
		return ok
	ok = ok and await bot.use_id("to_bay") and await bot.wait_area("tower_inner")
	ok = ok and await bot.walk_to(bot.tile_x(2)) and await bot.use_id("to_forecourt") and await bot.wait_area("tower")
	if not ok:
		print("FAILURE could not win and come back out")
		return false
	_write("--travel-out", SaveManager.export_text())
	return true
