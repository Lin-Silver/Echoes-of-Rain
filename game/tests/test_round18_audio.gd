extends TestCase
## Round 18: procedural audio (tools/audio, own work). The manifest and every
## file it lists, every sound id the game asks for, the five buses and their
## settings, area music and ambience in the real World, the combat layer, and
## the game events that make sounds. Headless runs use Godot's dummy audio
## driver, so these tests check what the game ASKS to play (ids, tracks,
## volumes), not what a speaker produces; listening is a human check.

const ELEMENTS := ["fire", "frost", "lightning"]

var bot: PlaythroughBot


func _manifest() -> Dictionary:
	return Audio.manifest


func _all_files() -> Array:
	var out: Array = []
	var m := _manifest()
	for g in ["music", "ambience"]:
		for k in m[g].keys():
			out.append(m[g][k])
	for k in m["sfx"].keys():
		for f in m["sfx"][k]["files"]:
			out.append(f)
	return out


func test_manifest_files_exist_and_meet_loudness() -> void:
	var m := _manifest()
	check(not m.is_empty(), "manifest loaded")
	eq(String(m["_about"]["samples_used"]).begins_with("none"), true, "no samples, all synthesised")
	var files := _all_files()
	check(files.size() >= 190, "about 200 files (%d)" % files.size())
	var total := 0
	for f in files:
		var p := String(f["path"])
		check(ResourceLoader.exists(p), "exists " + p)
		check(load(p) is AudioStreamOggVorbis, "Ogg Vorbis " + p)
		check(float(f["true_peak_dbtp"]) <= -1.0, "true peak <= -1 dBTP: %s %s" % [p, f["true_peak_dbtp"]])
		check(String(f["sha256"]).length() == 64, "hash recorded " + p)
		total += int(f["bytes"])
	eq(total, int(m["_about"]["total_bytes"]), "total size recorded")
	check(total < 14 * 1024 * 1024, "Web budget: %d bytes" % total)
	for k in m["music"].keys():
		check(absf(float(m["music"][k]["lufs"]) + 16.0) <= 1.0 or m["music"][k].has("layer_of"), "music near -16 LUFS: %s %s" % [k, m["music"][k]["lufs"]])
	for k in m["ambience"].keys():
		check(absf(float(m["ambience"][k]["lufs"]) + 24.0) <= 1.0, "ambience near -24 LUFS: " + k)
		eq(bool(m["ambience"][k]["loop"]), true, "ambience loops: " + k)
	for k in ["forest", "mine", "tower"]:
		var layer := String(m["music"][k].get("combat_layer", ""))
		eq(layer, k + "_combat", "combat layer of " + k)
		eq(float(m["music"][layer]["seconds"]), float(m["music"][k]["seconds"]), "same length, so the layers stay in sync: " + k)


## Every id the game can ask for exists: the tables in audio.gd and every
## literal Audio.play/set_loop call in the game's scripts.
func test_every_requested_sound_exists() -> void:
	var ids := {}
	for v in Audio.AREA_STEPS.values():
		ids[v] = true
	for base in Audio.ENEMY_SOUNDS.values():
		for suffix in (["_warn_sweep", "_warn_grasp", "_attack", "_death"] if base == "rootbinder" else ["_warn", "_attack", "_death"]):
			ids[String(base) + suffix] = true
	for t in [Audio.ENEMY_MATERIAL, Audio.BOSS_WARN, Audio.BOSS_ACT, Audio.SKILL_SFX, Audio.ACTION_SFX, Audio.HANDLER_SFX]:
		for v in t.values():
			ids[v] = true
	for pair in Audio.EVENT_SFX:
		ids[pair[1]] = true
	for e in ELEMENTS:
		ids[e + "_cast"] = true
		ids[e + "_hit"] = true
	for r in CombatRules.REACTIONS.values():
		ids["reaction_" + String(r["id"])] = true
	for i in 3:
		ids["swing_%d" % (i + 1)] = true
	for k in ["w_ult", "m_ult", "bell_distant", "boss_wake", "boss_defeat", "boss_phase", "sting_evidence", "ui_quest",
			"save_ok", "save_fail", "ui_confirm", "ui_back", "ui_move", "ui_tick", "ai_wait", "ai_cancel", "rock_break", "enemy_stagger"]:
		ids[k] = true
	# Whole literals only ("id") or "id",): a prefix like "reaction_" + id is
	# covered by the tables above.
	var re := RegEx.create_from_string("Audio\\.(?:play|set_loop)\\(\"([a-z0-9_]+)\"\\s*[,)]")
	var inner := RegEx.create_from_string("(?<![a-z_])play\\(\"([a-z0-9_]+)\"\\s*[,)]")
	for dir in ["res://scenes", "res://autoload"]:
		for path in _scripts(dir):
			var src := FileAccess.get_file_as_string(path)
			for mt in re.search_all(src):
				ids[mt.get_string(1)] = true
			if path.ends_with("audio.gd"):
				for mt in inner.search_all(src):
					ids[mt.get_string(1)] = true
	check(ids.size() > 80, "collected %d ids" % ids.size())
	for id in ids.keys():
		check(Audio.has_sound(String(id)), "sound exists: " + String(id))
	for kind in ["RAIN_WOLF", "TRAINING_DUMMY", "ECHO_REMNANT", "MINING_CONSTRUCT", "CRYSTAL_SENTINEL", "MINE_HEAVY_GUARD",
			"MOSS_SHELL", "THORN_VINE", "FOREST_ROOTBINDER", "WARDEN_ECHO", "BREAKABLE_ROCK"]:
		check(Audio.ENEMY_MATERIAL.has(kind), "hit material for " + kind)
	for a in Audio.AREA_MUSIC.values():
		check(a == "" or Audio.has_track(a), "track " + a)
	for list in Audio.AREA_AMBIENCE.values():
		for a in list:
			check(Audio.manifest["ambience"].has(a), "ambience " + a)
	for t in ["title", "boss_1", "boss_2", "boss_3", "victory", "epilogue", "emotion"]:
		check(Audio.has_track(t), "track " + t)


func _scripts(dir: String) -> Array:
	var out: Array = []
	var d := DirAccess.open(dir)
	if d == null:
		return out
	for f in d.get_files():
		if f.ends_with(".gd"):
			out.append(dir.path_join(f))
	for sub in d.get_directories():
		out.append_array(_scripts(dir.path_join(sub)))
	return out


func test_buses_and_volume_settings() -> void:
	for b in ["Music", "Ambience", "SFX", "UI"]:
		var i := AudioServer.get_bus_index(b)
		check(i > 0, "bus " + b)
		eq(String(AudioServer.get_bus_send(i)), "Master", b + " sends to Master")
	var keep := {}
	for k in ["master_volume", "music_volume", "ambience_volume", "sfx_volume", "ui_volume", "mute"]:
		keep[k] = Settings.get_value(k)
	Settings.set_value("music_volume", 0.5)
	check(absf(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Music")) - linear_to_db(0.5)) < 0.01, "music slider sets the Music bus")
	Settings.set_value("sfx_volume", 0.0)
	eq(AudioServer.is_bus_mute(AudioServer.get_bus_index("SFX")), true, "0 mutes SFX")
	Settings.set_value("sfx_volume", 0.7)
	eq(AudioServer.is_bus_mute(AudioServer.get_bus_index("SFX")), false, "back on")
	Settings.set_value("mute", true)
	eq(AudioServer.is_bus_mute(0), true, "mute silences Master")
	Settings.set_value("mute", false)
	eq(AudioServer.is_bus_mute(0), false, "unmute")
	for k in keep.keys():
		Settings.set_value(k, keep[k])
	# The settings panel offers every slider and the mute switch, and fits 540 px.
	var menu := SettingsMenu.new()
	add_child(menu)
	await get_tree().process_frame
	await get_tree().process_frame
	var sliders := menu.find_children("*", "HSlider", true, false)
	eq(sliders.size(), 6, "rain + master + music + ambience + sfx + ui sliders")
	var labels: Array = []
	for l in menu.find_children("*", "Label", true, false):
		labels.append((l as Label).text)
	check(labels.has("SETTINGS_MUTE") and labels.has("SETTINGS_MUSIC"), "mute and music rows")
	check(menu.get_global_rect().size.y <= 540.0 and menu.get_global_rect().position.y >= 0.0, "panel fits the screen: %s" % menu.get_global_rect())
	menu.queue_free()
	await get_tree().process_frame


func _start_in(area_id: String, x: float) -> void:
	SaveManager.delete_all()
	GameState.new_game()
	check(GameState.commit("SETUP", [{"op": "set_flag", "key": "CLASS_2"}, {"op": "set_player", "key": "class_id", "value": "WARRIOR"}], "story", false), "setup")
	GameState.data["player"]["area"] = area_id
	GameState.data["player"]["position"] = []
	GameState.data["player"]["spawn_tag"] = "x:%d" % int(x)
	if bot == null:
		bot = PlaythroughBot.new()
		bot.auto_answer = true
		add_child(bot)
	await bot.start_world()
	await bot._frames(10)


func _end() -> void:
	if bot != null and is_instance_valid(bot.world):
		bot.world.queue_free()
	await get_tree().process_frame


func test_area_music_and_ambience_follow_the_world() -> void:
	await _start_in("town", 1000)
	eq(Audio.area_id, "town", "area known")
	eq(Audio.music_id, "town", "town theme")
	var amb := Audio.ambience_ids()
	check(amb.has("rain_heavy") and amb.has("rain_water"), "town rain layers %s" % [amb])
	await _start_in("mine", 400)
	eq(Audio.music_id, "mine", "mine theme")
	eq(Audio.ambience_ids(), ["mine"], "mine bed only (no rain underground)")
	await _start_in("tower_core", 400)
	eq(Audio.music_id, "", "the core is quiet before the fight")
	eq(Audio.ambience_ids(), ["core_hum"], "core hum")
	Audio.enter_title()
	eq(Audio.music_id, "title", "title theme")
	eq(Audio.ambience_ids(), [], "no ambience on the title")
	await _end()


func test_combat_layer_fades_in_and_out() -> void:
	await _start_in("forest", 300)
	eq(Audio.music_id, "forest", "forest theme")
	var p: Player = bot.world.player
	var e := EnemyTypes.create("RAIN_WOLF")
	e.position = Vector2(p.position.x + 160, bot.world.area.ground_y_at(p.position.x + 160))
	bot.world.area.add_child(e)
	e.target = p
	var engaged := false
	for i in 240:
		await get_tree().physics_frame
		if Audio.combat:
			engaged = true
			break
	check(engaged, "a wolf fighting nearby turns the combat layer on")
	for i in 90:
		await get_tree().process_frame
	check(Audio.combat_layer_db() > -10.0, "combat layer audible: %.1f dB" % Audio.combat_layer_db())
	e.queue_free()
	var calm := false
	for i in 60 * 7:
		await get_tree().process_frame
		if not Audio.combat:
			calm = true
			break
	check(calm, "the layer goes away once nothing fights")
	await _end()


func test_combat_and_enemy_sounds() -> void:
	await _start_in("forest", 300)
	var p: Player = bot.world.player
	p.input_override = {}
	p.combat.input_override = {}
	Audio.history.clear()
	var e := EnemyTypes.create("RAIN_WOLF")
	e.position = Vector2(p.position.x + 120, bot.world.area.ground_y_at(p.position.x + 120))
	bot.world.area.add_child(e)
	e.target = p
	var warned := false
	for i in 240:
		await get_tree().physics_frame
		if Audio.history.has("wolf_warn"):
			warned = true
			break
	check(warned, "the wolf's crouch has its own sound")
	e.receive_hit(Hit.make(5, p))
	check(Audio.history.has("hit_flesh"), "hitting the wolf")
	Audio._last_play.clear()
	e.receive_hit(Hit.make(1, p, Vector2.ZERO, "fire"))
	Audio._last_play.clear()
	e.receive_hit(Hit.make(1, p, Vector2.ZERO, "frost"))
	check(Audio.history.has("fire_hit"), "element impact")
	check(Audio.history.has("reaction_melt"), "a reaction sounds like itself")
	e.on_parried()
	check(Audio.history.has("enemy_stagger"), "stagger")
	e.receive_hit(Hit.make(999, p))
	check(Audio.history.has("wolf_death"), "death")
	# Lian's side.
	Audio.history.clear()
	p.combat.input_override = {"attack": true}
	await bot._frames(3)
	p.combat.input_override = {}
	check(Audio.history.has("swing_1"), "first swing")
	await bot._frames(40)
	p.step(1.0 / 60.0, 0.0, false, false, true)
	check(Audio.history.has("dodge"), "dodge")
	await _end()


func test_boss_music_and_warnings() -> void:
	await _start_in("tower_core", 400)
	var b: WardenBoss = bot.world.boss
	check(b != null, "the Warden is there")
	Audio.history.clear()
	b.activate()
	await bot._frames(2)
	eq(Audio.music_id, "boss_1", "phase 1 music")
	check(Audio.history.has("boss_wake"), "the Warden wakes")
	var warned := false
	for i in 200:
		await get_tree().physics_frame
		if b.stage == "warn":
			warned = true
			break
	check(warned, "first attack warned")
	check(Audio.history.has(String(Audio.BOSS_WARN[b.attack])), "its warning sound: %s" % b.attack)
	b._set_stage("transition", 0.05)
	check(Audio.history.has("boss_phase"), "phase change sound")
	for i in 30:
		await get_tree().physics_frame
	eq(b.phase, 1, "phase 2")
	eq(Audio.music_id, "boss_2", "phase 2 music")
	b.stage = "dormant"
	await _end()
	Audio.play_music("")


func test_game_events_make_sounds() -> void:
	await _start_in("town", 1000)
	Audio.history.clear()
	check(GameState.commit("CHEST:test:a", [{"op": "currency", "amount": 1}], "system", false), "chest")
	check(Audio.history.has("chest_open"), "chest opens")
	check(GameState.commit("JH:test", [{"op": "journal_hint", "id": "NOTE_C26"}], "story", false), "hint")
	check(Audio.history.has("ui_quest"), "journal update")
	Audio._on_saved(false, "manual")
	check(Audio.history.has("save_fail"), "a failed save is loud")
	Audio._on_saved(true, "enter_area")
	check(not Audio.history.has("save_ok"), "autosaves stay silent")
	Audio._on_saved(true, "manual")
	check(Audio.history.has("save_ok"), "a manual save confirms")
	await _end()
