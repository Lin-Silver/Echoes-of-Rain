extends Node
## Demo-video footage, one segment per run (windowed; not part of the test run):
##   sh tools/godot_isolated.sh --path game --write-movie <abs>.avi --fixed-fps 30 --max-fps 30 \
##     res://tests/demo_video.tscn -- --seg=<name> [--gateway=http://127.0.0.1:8797]
## The real World is played by PlaythroughBot with reading-paced dialogue.
## Chinese UI. Segments: dream, arrival, combat_w, combat_m, guide, ai, boss, ending.

var bot: PlaythroughBot
var seg := ""
var gateway := ""
## Trailer footage: HUD and the guide line hidden, camera zoomed in.
var clean := false
var zoom := 1.0


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--seg="):
			seg = a.trim_prefix("--seg=")
		elif a.begins_with("--gateway="):
			gateway = a.trim_prefix("--gateway=")
		elif a == "--clean":
			clean = true
		elif a.begins_with("--zoom="):
			zoom = float(a.trim_prefix("--zoom="))
	TestSandbox.force()
	Settings.use_sandbox()
	SaveManager.use_sandbox()
	SaveManager.autosave_enabled = false
	Settings.values["locale"] = "zh_CN"
	Loc.apply_locale("zh_CN")
	Settings.values["ai_enabled"] = gateway != ""
	Settings.values["gateway_url"] = gateway if gateway != "" else "http://127.0.0.1:9"
	bot = PlaythroughBot.new()
	add_child(bot)
	bot.line_hold = 70
	bot.hold_per_char = 5.0
	bot.choice_hold = 110
	if clean:
		Settings.values["quest_tracker"] = false
	print("SEG ", seg, " begin")
	# Never hang a recording: every segment has a game-time limit.
	var limit := 1100.0 if seg == "boss" else 240.0
	get_tree().create_timer(limit).timeout.connect(func() -> void:
		print("SEG ", seg, " time limit reached")
		get_tree().quit(3))
	await call("_seg_" + seg)
	await bot._frames(30)
	print("SEG ", seg, " end frames=", bot.frames)
	get_tree().quit(0)


func _start(area_id: String, x: float, flags: Array, cls: String, prologue := false) -> void:
	GameState.new_game(prologue)
	var ops: Array = []
	if cls != "":
		ops.append({"op": "set_player", "key": "class_id", "value": cls})
		var start: Array = SkillRules.data()["starting"][cls]
		for s in start:
			ops.append({"op": "learn_skill", "skill": s})
		ops.append({"op": "init_loadout", "actives": start})
	for f in flags:
		ops.append({"op": "set_flag", "key": f})
	if flags.has("MEET_LING"):
		ops.append({"op": "meet_npc", "npc": "NPC_LING"})
		ops.append({"op": "meet_npc", "npc": "NPC_QI"})
	if not ops.is_empty():
		GameState.commit("VIDEO_SETUP", ops, "story", false)
	if not prologue:
		GameState.data["player"]["area"] = area_id
		GameState.data["player"]["position"] = []
		GameState.data["player"]["spawn_tag"] = "x:%d" % int(x) if x >= 0.0 else ""
	await bot.start_world()
	await bot._frames(20)


func _process(_d: float) -> void:
	if not clean or bot == null or not is_instance_valid(bot.world):
		return
	var w := bot.world
	if w.hud != null:
		w.hud.visible = false
	if w.camera != null:
		w.camera.zoom = Vector2(zoom, zoom)
		w.camera.offset.y = -119.0 / zoom  # ground line at ~70% of the frame


## Plays a skill's real in-game effect now (staging: no slot, cost or cooldown).
func _skill(id: String) -> void:
	var c: PlayerCombat = bot.player().combat
	var s: Dictionary = SkillRules.skill(id)
	c._skill_busy = 0.0
	c._cast(s, false)
	bot.player().act(String(c.SKILL_ANIMS.get(String(s["kind"]), "")), 0.4, id)
	Audio.skill(id, String(s["kind"]), String(s.get("element", "")), false)


func _face(dir: int) -> void:
	bot.player().facing = dir
	bot.player().input_override = {"dir": float(dir)}
	await bot._frames(2)
	bot.player().input_override = {}


func _walk(to_x: float, speed := 1.0) -> void:
	var p: Player = bot.player()
	for i in 60 * 30:
		var dx := to_x - p.position.x
		if absf(dx) < 8.0:
			break
		p.input_override = {"dir": signf(dx) * speed}
		await bot._frames(1)
	p.input_override = {}


# --- Trailer segments (run with --clean --zoom=...) ------------------------------

func _seg_t_town() -> void:
	await _start("town", _tile(16), OPEN, "WARRIOR")
	await _walk(_tile(46), 0.55)


func _seg_t_town_close() -> void:
	await _start("town", _tile(30), OPEN, "WARRIOR")
	await _hold(0.5)
	await _walk(_tile(40), 0.5)
	await _hold(1.0)


func _seg_t_forest() -> void:
	await _start("forest", _tile(44), OPEN + ["MEET_LI", "F_ENTERED", "F_BRIDGE_FIXED"], "WARRIOR")
	for e in bot.world.area.enemies.duplicate():
		if is_instance_valid(e):
			e.queue_free()
	await _walk(_tile(72), 1.0)
	await _hold(0.8)


func _seg_t_mine() -> void:
	await _start("town", _tile(82), OPEN, "WARRIOR")
	await _walk(_tile(98), 0.7)
	await _hold(1.5)


func _seg_t_tower() -> void:
	await _start("tower", _tile(6), OPEN + ["TOWER_FORECOURT_REACHED", "TOWER_4", "C20_LINKED", "TOWER_ACCESS_READY"], "WARRIOR")
	for e in bot.world.area.enemies.duplicate():
		if is_instance_valid(e):
			e.queue_free()
	await _walk(_tile(36), 0.6)
	await _hold(1.0)


func _seg_t_warrior() -> void:
	await _start("forest", _tile(88), OPEN + ["MEET_LI", "F_ENTERED"], "WARRIOR")
	await _stage(["RAIN_WOLF", "RAIN_WOLF", "RAIN_WOLF"], [150.0, 210.0, 270.0])
	await _hold(0.6)
	await _face(1)
	_skill("W_A01")  # dash strike in
	await _hold(0.9)
	_skill("W_A03")  # spin
	await _hold(1.0)
	await bot.fight(500.0)
	await _stage(["MOSS_SHELL", "RAIN_WOLF"], [160.0, 230.0])
	await _hold(0.4)
	_skill("W_A05")  # multi strike
	await _hold(1.0)
	_skill("W_U01")  # ultimate whirl
	await _hold(1.2)
	await bot.fight(500.0)
	await _hold(0.6)


func _seg_t_mage() -> void:
	await _start("forest", _tile(88), OPEN + ["MEET_LI", "F_ENTERED"], "MAGE")
	await _stage(["RAIN_WOLF", "RAIN_WOLF", "MOSS_SHELL"], [170.0, 230.0, 300.0])
	await _hold(0.5)
	await _face(1)
	_skill("M_A01")  # fire bolt
	await _hold(0.7)
	_skill("M_A02")  # fire burst ahead
	await _hold(0.9)
	_skill("M_A03")  # frost ring
	await _hold(0.8)
	_skill("M_A06")  # chain lightning
	await _hold(0.8)
	_skill("M_A05")  # lightning bolt
	await _hold(0.7)
	_skill("M_U01")  # starfall
	await _hold(1.4)
	await bot.fight(500.0)
	await _hold(0.6)


func _seg_t_boss() -> void:
	await _seg_boss()


func _tile(t: float) -> float:
	return t * 32.0 + 16.0


## Holds the picture (the camera keeps running, rain keeps falling).
func _hold(sec: float) -> void:
	await bot._frames(int(sec * 60.0))  # physics runs at 60 Hz


# --- Segments ------------------------------------------------------------------

func _seg_dream() -> void:
	await _start("dream", -1, [], "", true)
	bot.choices = [0]
	await bot.walk_to(_tile(5))
	await bot.wait_idle()
	await bot.use_id("instrument")
	await bot.wait_idle()
	await bot.use_id("instrument")
	await bot.wait_area("town")
	await _hold(1.5)


func _seg_arrival() -> void:
	await _start("town", _tile(3), ["DREAM_0"], "")
	bot.choices = [1]
	await bot.walk_to(_tile(13))
	await bot.wait_idle()
	bot.choices = [0]
	await bot.use_npc("NPC_LING", [0])
	await bot.wait_idle()
	await bot.use_id("library_door")
	await bot.wait_idle()
	await _hold(1.0)


const OPEN := ["DREAM_0", "C01_STALL_SEEN", "ARRIVAL_NOTICE_SEEN", "MEET_LING", "QUEST_INVESTIGATIONS_OPEN", "CLASS_2", "FIRST_BELL_ANOMALY"]


## Staged fights: the area's own enemies are cleared and two are placed in
## front of Lian, so the bot fights exactly what the camera shows.
func _stage(kinds: Array, dxs: Array) -> void:
	for e in bot.world.area.enemies.duplicate():
		if is_instance_valid(e):
			e.queue_free()
	await bot._frames(2)
	var p: Player = bot.player()
	for i in kinds.size():
		var e := EnemyTypes.create(String(kinds[i]))
		var x: float = p.position.x + float(dxs[i])
		e.position = Vector2(x, bot.world.area.ground_y_at(x))
		bot.world.area.add_child(e)
		bot.world._hook_enemy(e)
		e.target = p


func _seg_combat_w() -> void:
	await _start("forest", _tile(14), OPEN + ["MEET_LI", "F_ENTERED"], "WARRIOR")
	await _stage(["RAIN_WOLF", "RAIN_WOLF", "THORN_VINE", "RAIN_WOLF"], [240.0, 320.0, 560.0, 700.0])
	await _hold(0.8)
	await bot.fight(500.0)
	await _hold(1.0)


func _seg_combat_m() -> void:
	await _start("forest", _tile(76), OPEN + ["MEET_LI", "F_ENTERED", "F02_ECHO_SEEN", "F_HIGH_ROUTE_OPEN"], "MAGE")
	await _stage(["RAIN_WOLF", "RAIN_WOLF"], [-300.0, -380.0])
	await _hold(0.8)
	await bot.fight(500.0)
	await bot.walk_to(_tile(76), 6.0)
	var p: Player = bot.player()
	p.facing = 1
	await _hold(0.5)
	for i in 3:  # bolts burst on the raised ground at x80
		p.combat._fire(i == 2)
		await _hold(0.7)
	await _hold(1.0)


func _seg_guide() -> void:
	await _start("town", _tile(60), OPEN + ["E_S_VERIFIED", "S_ARCHIVE_MISSING_PAGE_FOUND"], "WARRIOR")
	await _hold(1.5)
	await bot.walk_to(_tile(97), 6.0)
	await _hold(2.5)
	await bot.walk_to(_tile(116), 6.0)
	await _hold(2.5)
	bot.world.open_map()
	await _hold(4.0)
	bot.world.close_map()
	await _hold(0.5)


## A real request to Ling through the local gateway; she answers, walks to the
## library, asks Qi, and leaves a note there.
const AI_TEXT := "铃，能不能帮我去图书馆问问祈，阿澈有没有留下维修记录？问到了就在图书馆给我留张纸条。"


func _seg_ai() -> void:
	await _start("town", _tile(22), OPEN, "WARRIOR")
	AiClient._token = ""
	var st: String = await AiClient.check_status()
	print("AI status ", st)
	var ling: Npc = bot.world.area.npcs.get("NPC_LING")
	await bot.walk_to(ling.interactable.global_position.x, 6.0)
	await _hold(0.5)
	bot.auto_answer = true
	bot.choices = [1]  # LING_TALK: free talk
	bot.player().input_override = null
	await _key(KEY_E)
	for i in 600:
		if bot.world.dialogue._mode == "input":
			break
		await bot._frames(1)
	await _hold(0.8)
	for i in AI_TEXT.length():
		await _key(KEY_NONE, AI_TEXT.unicode_at(i))
		await bot._frames(2)
	await _hold(1.0)
	var box: DialogueBox = bot.world.dialogue
	bot.auto_answer = false
	await _key(KEY_ENTER)
	for i in 30 * 60:
		if box._mode == "line":
			break
		await get_tree().physics_frame
	print("AI reply: ", box._text.text)
	await _hold(6.0)
	bot.auto_answer = true
	# Past the reply, then leave free talk (Esc on the empty input line).
	for i in 600:
		if not box.active:
			break
		if box._mode == "line":
			box._advance.emit()
		elif box._mode == "input":
			await _hold(0.4)
			await _key(KEY_ESCAPE)
		await get_tree().physics_frame
	await bot.wait_idle()
	# Follow her to the library a few steps behind.
	var lx: float = bot.world.area.anchor_x("library")
	for i in 30 * 40:
		if not is_instance_valid(ling):
			break
		var target := ling.position.x - 90.0
		if absf(bot.player().position.x - target) > 30.0:
			bot._input_set(signf(target - bot.player().position.x))
		else:
			bot._input_set(0.0)
		await bot._frames(1)
		if not ling.is_walking() and absf(ling.position.x - lx) < 120.0 and bot.world.area.get_children().any(func(c: Node) -> bool: return String(c.name).begins_with("Note_")):
			break
	bot._input_set(0.0)
	await _hold(2.0)
	for c in bot.world.area.get_children():
		if String(c.name).begins_with("Note_"):
			await bot.walk_to(c.global_position.x, 6.0)
			await _hold(0.5)
			await bot.use(c)
			break
	await _hold(1.0)
	print("AI flags ", GameState.data["world"]["notes"].size(), " notes; ling at ", GameState.npc("NPC_LING")["location_id"])


## The Warden from a real route save (the tower forecourt, the gear and
## skills that route earned), moved on to after the rescue; the fight starts
## at the core console as in play.
func _seg_boss() -> void:
	var f := FileAccess.open("res://tests/fixtures/save_tower_forecourt_d6b262d.json", FileAccess.READ)
	GameState.new_game()
	print("import ", SaveManager.import_text(f.get_as_text())["ok"])
	var ops: Array = []
	for k in ["C22_ENTERED", "E_T_VERIFIED", "C22_DECODED", "C23_STARTED", "RESCUE_DOOR_OPEN", "RESCUE_5", "ARCHE_ALIVE_CONFIRMED"]:
		ops.append({"op": "set_flag", "key": k})
	GameState.commit("VIDEO_SETUP_BOSS", ops, "story", false)
	GameState.data["player"]["area"] = "tower_core"
	GameState.data["player"]["position"] = []
	GameState.data["player"]["spawn_tag"] = ""
	await bot.start_world()
	await bot._frames(20)
	var won := false
	for attempt in 3:
		await bot.use_id("core_console", [0])
		print("encounter ", GameState.has_flag("BOSS_ENCOUNTER_STARTED"))
		won = await bot.fight_warden(bot.world.boss, 300.0)
		print("boss attempt ", attempt, " won ", won)
		if won:
			break
		await bot.wait_area("tower_core")
		await bot.wait_idle()
	await bot.wait_idle()
	await _hold(3.0)


func _seg_ending() -> void:
	await _start("tower_core", _tile(4), OPEN + ["RESCUE_5", "E_T_VERIFIED", "TOWER_4", "BOSS_DEFEATED", "WARDEN_6",
		"RESOLUTION_7", "RESOLUTION_STABILIZE", "PLAN_STABILIZE"], "WARRIOR")
	await bot.wait_idle()
	await bot.walk_to(_tile(12), 6.0)
	await bot.wait_idle()
	await _hold(2.0)


func _key(code: Key, unicode: int = 0) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.unicode = unicode
	e.pressed = true
	Input.parse_input_event(e)
	await get_tree().physics_frame
	var u := e.duplicate()
	u.pressed = false
	u.unicode = 0
	Input.parse_input_event(u)
	await get_tree().physics_frame
