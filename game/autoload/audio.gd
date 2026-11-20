extends Node
## Music, ambience, sound effects and UI sounds (GDD decision 34).
## Every asset is procedural, made by tools/audio/build_all.py (own work), and
## listed in res://assets/audio/audio_manifest.json. Five buses: Master, Music,
## Ambience, SFX, UI; their volumes and the mute switch come from Settings.
## Browsers start sound only after the player's first input; Godot resumes the
## Web audio context on that input by itself, so nothing here waits for it.

const MANIFEST_PATH := "res://assets/audio/audio_manifest.json"
const BUSES := ["Music", "Ambience", "SFX", "UI"]
const VOLUME_KEYS := {"Master": "master_volume", "Music": "music_volume", "Ambience": "ambience_volume",
	"SFX": "sfx_volume", "UI": "ui_volume"}

const AREA_MUSIC := {"dream": "dream", "town": "town", "forest": "forest", "mine": "mine", "archive": "archive",
	"tower": "tower", "tower_inner": "tower", "tower_core": ""}
const AREA_AMBIENCE := {"town": ["rain_heavy", "rain_water"], "forest": ["rain_light", "forest"], "mine": ["mine"],
	"archive": ["rain_indoor", "archive"], "tower": ["rain_heavy", "tower_machine"],
	"tower_inner": ["rain_indoor", "tower_machine"], "tower_core": ["core_hum"], "dream": ["dream"]}
## The ordinary town bell, far away, now and then (never the story's bell).
const AREA_BELL := ["town", "tower"]
const BELL_GAP := [40.0, 75.0]
const AREA_STEPS := {"town": "step_stone", "forest": "step_dirt", "mine": "step_rock", "archive": "step_stone",
	"tower": "step_stone", "tower_inner": "step_metal", "tower_core": "step_metal", "dream": "step_stone"}

## Exploration music fades its combat layer in while an enemy is fighting
## Lian nearby, and back out a few seconds after the last one stops.
const COMBAT_STATES := ["chase", "telegraph", "attack", "recover", "stagger"]
const COMBAT_RANGE := 480.0
const COMBAT_HOLD := 3.0
const MUSIC_DB := -4.0
const SILENT_DB := -60.0
const FADE := 1.6
const SFX_VOICES := 16
const UI_VOICES := 4
const COOLDOWN_MS := 45
## Per-id minimum gaps (ms) for sounds that come in bursts.
const COOLDOWNS := {"ui_toast": 250, "ui_move": 30, "ui_tick": 30, "save_fail": 2500, "coin": 80, "enemy_stagger": 150}

## What an interactable press sounds like, by its action, then by handler.
const ACTION_SFX := {"ACT_READ": "paper", "ACT_OPEN": "cabinet", "ACT_TRAVEL": "interact", "ACT_MINE": "hit_stone"}
const HANDLER_SFX := {"skill_desk": "desk", "tool_cabinet": "cabinet", "supply_crate": "cabinet", "tower_marks": "rubbing",
	"collector_panel": "console", "core_console": "console", "guard_console": "console", "m03_params": "console",
	"lift_control": "console", "c22_receiver": "receiver", "m03_prism": "prism", "m03_switch": "mechanism",
	"c23_breaker": "mechanism", "e_bolt": "mechanism", "e_line": "mechanism", "e_ring": "mechanism",
	"e_bridge": "mechanism", "c23_gate": "mechanism"}
## Sounds for committed story/system events (the thing really happened).
const EVENT_SFX := [["CHEST:", "chest_open"], ["PICK:", "pickup"], ["LOOT:", "coin"], ["CP:", "checkpoint"],
	["C21:ANCHOR", "anchor"], ["FT:", "anchor"], ["C23:DOOR_OPEN", "door"], ["S:CAGE_OPEN", "door"],
	["C21:HATCH", "door"], ["F01:BRIDGE_FIXED", "mechanism"], ["M01:LIFT_FIXED", "mechanism"],
	["M03:CIRCUIT_OFF", "mechanism"], ["C23:AUX_OFF", "mechanism"], ["C23:GATE_", "mechanism"],
	["E:ISOLATE:", "mechanism"], ["E:PRESERVE:RING_", "mechanism"], ["LIFT:", "lift"], ["RECOVER:", "coin"]]
const ENEMY_SOUNDS := {"RAIN_WOLF": "wolf", "MOSS_SHELL": "shell", "THORN_VINE": "vine", "ECHO_REMNANT": "echo",
	"MINING_CONSTRUCT": "construct", "CRYSTAL_SENTINEL": "sentinel", "FOREST_ROOTBINDER": "rootbinder",
	"MINE_HEAVY_GUARD": "guard"}
const ENEMY_MATERIAL := {"RAIN_WOLF": "hit_flesh", "MOSS_SHELL": "hit_stone", "THORN_VINE": "hit_wood",
	"ECHO_REMNANT": "hit_spirit", "MINING_CONSTRUCT": "hit_metal", "CRYSTAL_SENTINEL": "hit_crystal",
	"FOREST_ROOTBINDER": "hit_wood", "MINE_HEAVY_GUARD": "hit_metal", "TRAINING_DUMMY": "dummy_hit",
	"BREAKABLE_ROCK": "hit_stone", "WARDEN_ECHO": "boss_hit"}
const BOSS_WARN := {"SWEEP": "boss_warn_sweep", "SLAM": "boss_warn_slam", "RIPPLE": "boss_warn_ripple",
	"RIPPLE2": "boss_warn_ripple", "CRYSTALS": "boss_warn_crystals", "ECHO": "boss_warn_echo"}
const BOSS_ACT := {"SWEEP": "boss_act_sweep", "SLAM": "boss_act_slam", "RIPPLE": "boss_act_ripple",
	"RIPPLE2": "boss_act_ripple", "CRYSTALS": "boss_act_crystals", "ECHO": "boss_act_echo", "EXPOSE": "boss_exposed"}
const SKILL_SFX := {"dash_strike": "w_dash", "heavy_strike": "w_heavy", "counter": "w_counter", "spin": "w_spin",
	"multi_strike": "w_multi", "area_ahead": "m_area", "self_ring": "m_ring", "area_ticks": "m_area", "chain": "m_chain",
	"starfall": "m_ult"}

var manifest := {}
var music_id := ""          # the track playing (or fading in) now
var area_id := ""
var combat := false
var last_sfx := ""
## Recent sound ids, newest last (tests and the Web QA snapshot read it).
var history: Array = []
var _streams := {}
var _music: Array = []      # two players, crossfaded
var _layer: Array = []      # their combat layers, started together with them
var _cur := 0
var _after_sting := ""
var _sting := false
var _amb := {}              # ambience id -> player
var _pool: Array = []
var _ui_pool: Array = []
var _loops := {}            # looping SFX id -> player
var _last_play := {}
var _last_variant := {}
var _world: WeakRef = null
var _combat_until := 0.0
var _poll := 0.0
var _bell_at := 0.0
var _clock := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_buses()
	var f := FileAccess.open(MANIFEST_PATH, FileAccess.READ)
	if f:
		var parsed: Variant = JSON.parse_string(f.get_as_text())
		if parsed is Dictionary:
			manifest = parsed
	if manifest.is_empty():
		push_warning("Audio manifest missing: %s" % MANIFEST_PATH)
	for i in 2:
		_music.append(_player("Music"))
		_layer.append(_player("Music"))
	for i in SFX_VOICES:
		_pool.append(_player("SFX"))
	for i in UI_VOICES:
		_ui_pool.append(_player("UI"))
	(_music[0] as AudioStreamPlayer).finished.connect(_on_music_finished.bind(0))
	(_music[1] as AudioStreamPlayer).finished.connect(_on_music_finished.bind(1))
	Settings.changed.connect(_on_setting)
	apply_volumes()
	GameState.state_changed.connect(_on_state_changed)
	SaveManager.saved.connect(_on_saved)
	get_tree().node_added.connect(_on_node_added)


## Before quitting: stop every voice and drop the cached streams. The engine
## frees a stopped playback on a later frame, so a caller that quits must let
## a few frames pass first, or the Ogg streams are reported as "resources
## still in use at exit" (which failed tools/check_keyboard_choices.py).
func stop_all() -> void:
	for c in get_children():
		if c is AudioStreamPlayer:
			(c as AudioStreamPlayer).stop()
			(c as AudioStreamPlayer).stream = null
	_streams.clear()


func _player(bus: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = bus
	add_child(p)
	return p


## The layout ships in res://default_bus_layout.tres; this only fills in a
## missing bus (an edited layout) so playback never lands on a wrong bus.
func _ensure_buses() -> void:
	for b in BUSES:
		if AudioServer.get_bus_index(b) == -1:
			AudioServer.add_bus()
			var i := AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, b)
			AudioServer.set_bus_send(i, "Master")


# --- settings ---------------------------------------------------------------------

func _on_setting(key: String) -> void:
	if key == "mute" or VOLUME_KEYS.values().has(key):
		apply_volumes()


func apply_volumes() -> void:
	for bus in VOLUME_KEYS:
		var i := AudioServer.get_bus_index(bus)
		if i == -1:
			continue
		var v := clampf(float(Settings.get_value(VOLUME_KEYS[bus], 0.8)), 0.0, 1.0)
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v, 0.0001)))
		AudioServer.set_bus_mute(i, v <= 0.001 or (bus == "Master" and bool(Settings.get_value("mute", false))))


# --- streams --------------------------------------------------------------------------

func _stream(path: String, loop: bool) -> AudioStream:
	if _streams.has(path):
		return _streams[path]
	if not ResourceLoader.exists(path):
		push_warning("Audio file missing: %s" % path)
		return null
	var s: AudioStream = load(path)
	if s is AudioStreamOggVorbis:
		(s as AudioStreamOggVorbis).loop = loop
	_streams[path] = s
	return s


func has_sound(sid: String) -> bool:
	return manifest.get("sfx", {}).has(sid)


func has_track(tid: String) -> bool:
	return manifest.get("music", {}).has(tid)


# --- sound effects ----------------------------------------------------------------------

## Plays a one-shot. `at` (world position) makes far sounds quieter; `db`
## adjusts this play. Returns false when the id is unknown or on cooldown.
func play(sid: String, at: Variant = null, db: float = 0.0) -> bool:
	var entry: Dictionary = manifest.get("sfx", {}).get(sid, {})
	if entry.is_empty():
		return false
	var now := Time.get_ticks_msec()
	if now - int(_last_play.get(sid, -100000)) < int(COOLDOWNS.get(sid, COOLDOWN_MS)):
		return false
	_last_play[sid] = now
	var files: Array = entry["files"]
	var k := 0
	if files.size() > 1:
		k = randi() % files.size()
		if k == int(_last_variant.get(sid, -1)):
			k = (k + 1) % files.size()
	_last_variant[sid] = k
	var stream := _stream(String(files[k]["path"]), false)
	if stream == null:
		return false
	if at is Vector2 and _distance_db(at) <= -60.0:
		return false  # too far from Lian to hear
	var ui := String(entry.get("bus", "SFX")) == "UI"
	var p := _free_voice(_ui_pool if ui else _pool)
	p.stream = stream
	p.volume_db = db + (_distance_db(at) if at is Vector2 else 0.0)
	p.pitch_scale = 1.0 if ui else randf_range(0.97, 1.03)
	p.play()
	last_sfx = sid
	history.append(sid)
	if history.size() > 64:
		history.pop_front()
	return true


func _free_voice(pool: Array) -> AudioStreamPlayer:
	var oldest: AudioStreamPlayer = pool[0]
	for p in pool:
		if not p.playing:
			return p
		if p.get_playback_position() > oldest.get_playback_position():
			oldest = p
	return oldest


func _distance_db(at: Vector2) -> float:
	var w: Node = _world.get_ref() if _world else null
	if w == null or not is_instance_valid(w.get("player")):
		return 0.0
	var d: float = (w.player as Node2D).global_position.distance_to(at)
	if d > 960.0:
		return -80.0
	return linear_to_db(clampf(1.0 - (d - 260.0) / 700.0, 0.12, 1.0))


## Starts or stops a looping sound (mage charge hum, the AI wait pulse).
func set_loop(sid: String, on: bool) -> void:
	if not on:
		if _loops.has(sid):
			(_loops[sid] as AudioStreamPlayer).stop()
		return
	var entry: Dictionary = manifest.get("sfx", {}).get(sid, {})
	if entry.is_empty():
		return
	if not _loops.has(sid):
		var p := _player(String(entry.get("bus", "SFX")))
		var s := _stream(String(entry["files"][0]["path"]), true)
		p.stream = s
		_loops[sid] = p
	var lp: AudioStreamPlayer = _loops[sid]
	if not lp.playing:
		lp.play()
		history.append(sid)


func loop_playing(sid: String) -> bool:
	return _loops.has(sid) and (_loops[sid] as AudioStreamPlayer).playing


# --- music ------------------------------------------------------------------------------

## Crossfades to a track ("" fades music out). A track with a combat layer
## starts that layer silently with it, sample-aligned, for later fades.
func play_music(tid: String, fade: float = FADE) -> void:
	if _sting:
		_after_sting = tid
		return
	if tid == music_id:
		return
	_switch_music(tid, fade)


func _switch_music(tid: String, fade: float) -> void:
	music_id = tid
	var old := _cur
	_cur = 1 - _cur
	_fade(_music[old], SILENT_DB, fade, true)
	_fade(_layer[old], SILENT_DB, fade, true)
	if tid == "":
		return
	var t: Dictionary = manifest.get("music", {}).get(tid, {})
	if t.is_empty():
		push_warning("Unknown music track %s" % tid)
		return
	var p: AudioStreamPlayer = _music[_cur]
	p.stream = _stream(String(t["path"]), bool(t.get("loop", true)))
	p.volume_db = SILENT_DB
	p.play()
	_fade(p, MUSIC_DB, fade, false)
	var lp: AudioStreamPlayer = _layer[_cur]
	lp.stop()
	if t.has("combat_layer"):
		var lt: Dictionary = manifest["music"][t["combat_layer"]]
		lp.stream = _stream(String(lt["path"]), true)
		lp.volume_db = SILENT_DB
		lp.play()
		if combat:
			_fade(lp, MUSIC_DB, 1.0, false)


## A one-off piece (victory, the emotional theme); afterwards `then` plays.
func play_sting(tid: String, then: String = "") -> void:
	_sting = false
	_after_sting = then
	_switch_music(tid, 0.6)
	_sting = true


func _on_music_finished(i: int) -> void:
	if i == _cur and _sting:
		_sting = false
		var next := _after_sting
		_after_sting = ""
		music_id = ""
		play_music(next, 2.0)


func _fade(p: AudioStreamPlayer, to_db: float, seconds: float, stop_after: bool) -> void:
	if p.has_meta("tween"):
		var old: Tween = p.get_meta("tween")
		if old and old.is_valid():
			old.kill()
	var tw := create_tween()
	tw.tween_property(p, "volume_db", to_db, seconds)
	if stop_after:
		tw.tween_callback(p.stop)
	p.set_meta("tween", tw)


func _set_combat(on: bool) -> void:
	if on == combat:
		return
	combat = on
	var lp: AudioStreamPlayer = _layer[_cur]
	if lp.playing:
		_fade(lp, MUSIC_DB if on else SILENT_DB, 1.0 if on else 2.5, false)


func combat_layer_db() -> float:
	var lp: AudioStreamPlayer = _layer[_cur]
	return lp.volume_db if lp.playing else SILENT_DB


# --- areas and ambience ----------------------------------------------------------------------

## Called by the world when an area is ready (new game, load, area change).
func enter_area(world: Node) -> void:
	_world = weakref(world)
	area_id = String(world.area.def["id"])
	combat = false
	_combat_until = 0.0
	set_loop("cast_charge", false)
	set_loop("ai_wait", false)
	var want: Array = AREA_AMBIENCE.get(area_id, [])
	for aid in _amb.keys():
		if not want.has(aid):
			var old: AudioStreamPlayer = _amb[aid]
			_fade(old, SILENT_DB, 1.2, true)
			_amb.erase(aid)
			get_tree().create_timer(1.5, true).timeout.connect(old.queue_free)
	for aid in want:
		if _amb.has(aid) or not manifest.get("ambience", {}).has(aid):
			continue
		var p := _player("Ambience")
		p.stream = _stream(String(manifest["ambience"][aid]["path"]), true)
		p.volume_db = SILENT_DB
		p.play(randf() * 10.0)
		_fade(p, 0.0, 1.5, false)
		_amb[aid] = p
	_bell_at = _clock + randf_range(8.0, 20.0)
	play_music(area_music())


func area_music() -> String:
	var w: Node = _world.get_ref() if _world else null
	if w != null and w.has_method("resolution") and String(w.resolution()) != "" and area_id != "dream":
		return "epilogue" if area_id != "tower_core" else ""
	return String(AREA_MUSIC.get(area_id, ""))


func ambience_ids() -> Array:
	return _amb.keys()


## The title screen: title theme, no ambience.
func enter_title() -> void:
	_world = null
	area_id = ""
	for aid in _amb.keys():
		_fade(_amb[aid], SILENT_DB, 1.0, true)
	_amb.clear()
	_sting = false
	play_music("title")


func footstep() -> void:
	play(String(AREA_STEPS.get(area_id, "step_stone")), null, -2.0)


func _process(delta: float) -> void:
	_clock += delta
	if area_id == "" or get_tree().paused:
		return
	_poll -= delta
	if _poll <= 0.0:
		_poll = 0.25
		if _enemy_engaged():
			_combat_until = _clock + COMBAT_HOLD
		_set_combat(_clock < _combat_until)
	# A charge broken off without a release (a scene, a hit) must not hum on.
	if loop_playing("cast_charge"):
		var w: Node = _world.get_ref() if _world else null
		if w == null or not is_instance_valid(w.get("player")) or w.player.combat.charge_ratio() <= 0.0:
			set_loop("cast_charge", false)
	if AREA_BELL.has(area_id) and _clock >= _bell_at:
		_bell_at = _clock + randf_range(BELL_GAP[0], BELL_GAP[1])
		play("bell_distant", null, -4.0)


func _enemy_engaged() -> bool:
	var w: Node = _world.get_ref() if _world else null
	if w == null or not is_instance_valid(w.get("player")):
		return false
	var at: Vector2 = (w.player as Node2D).global_position
	for e in get_tree().get_nodes_in_group("enemies"):
		if e is Enemy and not e.immortal and COMBAT_STATES.has(e.state) and (e as Node2D).global_position.distance_to(at) <= COMBAT_RANGE:
			return true
	return false


# --- game hooks ----------------------------------------------------------------------------

func enemy_state(e: Enemy, s: String) -> void:
	var base := String(ENEMY_SOUNDS.get(e.enemy_id, ""))
	if base == "":
		return
	var at := e.global_position
	match s:
		"telegraph":
			if base == "rootbinder":
				play("rootbinder_warn_" + String(e.get("mode")), at)
			else:
				play(base + "_warn", at)
		"attack":
			play(base + "_attack", at)
		"stagger":
			play("enemy_stagger", at)
		"dead":
			play(base + "_death", at)


func enemy_hit(e: Enemy, element: String, reaction: String) -> void:
	var at := e.global_position
	if reaction != "":
		play("reaction_" + reaction, at)
	elif element != "":
		play(element + "_hit", at)
	else:
		play(String(ENEMY_MATERIAL.get(e.enemy_id, "hit_flesh")), at)
	if e.enemy_id == "BREAKABLE_ROCK" and e.hp == 0:
		play("rock_break", at)


func boss_stage(b: Node, s: String) -> void:
	var a := String(b.get("attack"))
	match s:
		"warn":
			if BOSS_WARN.has(a):
				play(String(BOSS_WARN[a]))
		"act":
			if BOSS_ACT.has(a):
				play(String(BOSS_ACT[a]))
		"transition":
			play("boss_phase")
		"idle":
			var want := "boss_%d" % (int(b.get("phase")) + 1)
			if music_id != want and not _sting:
				if music_id == "":
					play("boss_wake")
				play_music(want, 1.2 if music_id.begins_with("boss_") else 2.0)
		"dead":
			play("boss_defeat")
			play_sting("victory", area_music())


func skill(id: String, kind: String, element: String, charged: bool) -> void:
	if id.ends_with("_U01"):
		play("w_ult" if id.begins_with("W_") else "m_ult")
	elif kind == "projectile":
		play(element + "_cast" if element != "" else "fire_cast", null, 2.0 if charged else 0.0)
	elif SKILL_SFX.has(kind):
		play(String(SKILL_SFX[kind]))
		if element != "" and kind != "starfall":
			play(element + "_cast", null, -4.0)


func interact(def: Dictionary) -> void:
	var sid := String(HANDLER_SFX.get(String(def.get("handler", "")), ACTION_SFX.get(String(def.get("action", "")), "interact")))
	play(sid)


func _on_state_changed(event_id: String) -> void:
	if event_id == "NEW_GAME" or event_id == "LOADED":
		return
	var entries: Array = GameState.data["event_ledger"]["event_log"]
	var ops: Array = entries[-1]["ops"] if not entries.is_empty() and entries[-1]["event_id"] == event_id else []
	if event_id == "E:RESOLUTION":
		play_sting("emotion", "epilogue")
	for pair in EVENT_SFX:
		if event_id.begins_with(pair[0]):
			play(pair[1])
			break
	if ops.has("add_evidence"):
		play("sting_evidence")
	elif ops.has("journal_hint"):
		play("ui_quest")


func _on_saved(ok: bool, reason: String) -> void:
	if not ok:
		play("save_fail")
	elif reason == "manual" or reason == "import":
		play("save_ok")


## Menus: every button confirms, "back" buttons go back, focus moves tick.
func _on_node_added(n: Node) -> void:
	if n is BaseButton:
		var b := n as BaseButton
		b.pressed.connect(func() -> void:
			var t := (b as Button).text if b is Button else ""
			play("ui_back" if t == "MENU_BACK" or t == "MENU_RESUME" else "ui_confirm"))
		b.focus_entered.connect(func() -> void: play("ui_move"))
	elif n is Slider:
		(n as Slider).value_changed.connect(func(_v: float) -> void: play("ui_tick"))


## Read-only state for the Web QA snapshot and tests.
func snapshot() -> Dictionary:
	var amb := []
	for aid in _amb.keys():
		amb.append(aid)
	return {"music": music_id, "music_playing": (_music[_cur] as AudioStreamPlayer).playing, "combat": combat,
		"layer_db": combat_layer_db(), "ambience": amb, "last_sfx": last_sfx, "history": history.slice(-8),
		"sting": _sting}
