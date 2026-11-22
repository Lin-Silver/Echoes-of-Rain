class_name WardenBoss
extends Enemy
## 守钟者·残响 (Warden · Echo), the chapter-1 Boss (C25/C26). An ancient
## protective construct anchored in the core chamber; it never moves.
## Every attack follows a fixed per-phase cycle and is announced by a warning
## that is readable by SHAPE and blinking, not only by colour. All numbers
## live here; AI never decides any of them.
##   P1 警戒协议  SWEEP (low arm sweep over the whole floor: jump or dodge),
##                SLAM (column where Lian stood), RIPPLE (ground wave both ways).
##   P2 同步失衡  CRYSTALS (two numbered waves of floor segments; stand in a
##                wave-2 segment for wave 1, then step aside), ECHO (three slams
##                replaying where Lian stood a second earlier), RIPPLE2.
##   P3 核心暴走  faster cycle (warnings never below MIN_WARN); the armour only
##                yields while the core is EXPOSED after each cycle.
## HP cannot skip a phase: it stops at each threshold and the phase change
## plays out first. Parryable attacks stagger it (Warrior perfect parry).

signal phase_changed(phase: int)
signal caption(key: String)

const MAX_HP := 900
const PHASE_HP := [1.0, 2.0 / 3.0, 1.0 / 3.0]
const ATTACKS := {
	"SWEEP": {"warn": 0.9, "act": 0.22, "rec": 0.8, "dmg": 14.0, "parry": true},
	"SLAM": {"warn": 0.8, "act": 0.18, "rec": 0.9, "dmg": 20.0, "parry": true},
	"RIPPLE": {"warn": 0.6, "act": 0.1, "rec": 1.2, "dmg": 12.0, "parry": false},
	"CRYSTALS": {"warn": 1.0, "act": 1.2, "rec": 0.8, "dmg": 16.0, "parry": false},
	"ECHO": {"warn": 0.7, "act": 0.18, "rec": 0.35, "dmg": 14.0, "parry": false},
	"RIPPLE2": {"warn": 0.6, "act": 0.8, "rec": 1.0, "dmg": 12.0, "parry": false},
	"EXPOSE": {"warn": 0.5, "act": 3.5, "rec": 0.3, "dmg": 0.0, "parry": false},
}
const CYCLES := [["SWEEP", "SLAM", "RIPPLE"], ["CRYSTALS", "ECHO", "RIPPLE2"], ["SWEEP", "SLAM", "CRYSTALS", "EXPOSE"]]
const P3_WARN := 0.8
const P3_REC := 0.7
const MIN_WARN := 0.5
const IDLE_GAP := 0.6
const STAGGER := 1.0
const TRANSITION := 2.4
const SEGMENTS := 7
const CRYSTAL_FIRST_HOLD := 0.25   # wave 1 strikes this long, then wave 2 is the coming danger
const CRYSTAL_SECOND_WAVE := 0.9
const ECHO_REPEAT := 3
const ECHO_DELAY := 1.0
const SWEEP_H := 36.0
const RIPPLE_SPEED := 280.0

## Arena bounds in area pixels (set by the area from its def).
var arena_left := 64.0
var arena_right := 896.0

## Read-only for HUD, tests and the scripted bot (what a player can see).
var phase := 0
var stage := "dormant"      # dormant | idle | warn | act | rec | stagger | transition | dead
var attack := ""
var exposed := false
var zones: Array = []       # [x0, x1, wave] of the warned floor areas
var ripples: Array = []
var stage_time := 0.0
var stage_len := 0.0

var _idx := 0
var _cycles_done := 0
var _wave := 0             # the wave that strikes next (or is striking)
var _wave2_fired := false
var _echo_left := 0
var _second_ripple := false
var _hit_landed := false
var _p1_dodge_said := false
var _fx: Array = []
var _boxes: Array = []
var _trail: Array = []      # [time, x] samples of the target, for ECHO
var _clock := 0.0
var _core: Polygon2D


func configure() -> void:
	enemy_id = "WARDEN_ECHO"
	max_hp = MAX_HP
	defense = 2.0
	body_size = Vector2(96, 150)
	color = Color(0.42, 0.33, 0.24)
	move_speed = 0.0
	patrol_half_width = 0.0
	flinch_time = 0.0  # its own stagger rules (parry) only
	loot_table = ""


func _ready() -> void:
	super._ready()
	_core = Polygon2D.new()
	var pts := PackedVector2Array()
	for i in 10:
		pts.append(Vector2.from_angle(TAU * i / 10.0) * 14.0 + Vector2(0, -96))
	_core.polygon = pts
	_core.color = Color(0.35, 0.55, 0.65)
	add_child(_core)
	_core.visible = _art == null


## Formal art: one composited set per phase (sprites/warden_echo/phase_N).
func art_dir() -> String:
	return ArtSprites.ROOT + "/sprites/warden_echo/phase_%d" % (phase + 1)


## The Warden turns to face Lian.
func art_facing() -> int:
	if is_instance_valid(target):
		return 1 if target.global_position.x >= global_position.x else -1
	return -1


func art_anim() -> String:
	var a := attack.to_lower()
	var want := "idle"
	match stage:
		"warn":
			want = "telegraph_" + a
		"act":
			want = "exposed" if attack == "EXPOSE" else a
		"rec":
			want = "recover"
		"stagger", "transition":
			want = stage
		"dead":
			want = "dead"
	return _art_pick(want)


func _update_art() -> void:
	if _art != null and String(_art.get_meta("art_dir", "")) != art_dir():
		var sf := ArtSprites.frames(art_dir())
		if sf != null:
			_art.sprite_frames = sf
			_art.set_meta("art_dir", art_dir())
	super._update_art()


func _shape_points() -> PackedVector2Array:
	var w := body_size.x / 2.0
	var h := body_size.y
	return PackedVector2Array([Vector2(-w, 0), Vector2(-w, -h * 0.75), Vector2(-w * 0.55, -h), Vector2(w * 0.55, -h),
		Vector2(w, -h * 0.75), Vector2(w, 0)])


## C25: the fight starts only from the core console.
func activate() -> void:
	if stage != "dormant":
		return
	phase = 0
	hp = max_hp
	_idx = 0
	caption.emit("C26-P1-01")
	phase_changed.emit(0)
	_set_stage("idle", IDLE_GAP)


func fighting() -> bool:
	return stage != "dormant" and stage != "dead"


func can_be_hurt() -> bool:
	if not fighting() or stage == "transition":
		return false
	return phase < 2 or exposed


## x ranges that will be hit next (for a player reading the warnings).
func danger_at(x: float) -> bool:
	for z in zones:
		if int(z[2]) == _wave and x >= float(z[0]) - 12.0 and x <= float(z[1]) + 12.0:
			return true
	return false


func _set_stage(s: String, length: float) -> void:
	stage = s
	stage_time = 0.0
	stage_len = length
	Audio.boss_stage(self, s)


func _timing(key: String) -> float:
	var v := float(ATTACKS[attack][key])
	if phase == 2:
		if key == "warn":
			v = maxf(v * P3_WARN, MIN_WARN)
		elif key == "rec":
			v *= P3_REC
	return v


func _physics_process(delta: float) -> void:
	if held():  # Enemy.held(): a scene is open
		return
	_clock += delta
	_age_effects(delta)
	if is_instance_valid(target):
		_trail.append([_clock, target.global_position.x])
		while _trail.size() > 0 and _clock - float(_trail[0][0]) > 3.0:
			_trail.pop_front()
	ripples = ripples.filter(func(r) -> bool: return is_instance_valid(r))
	if not fighting():
		return
	stage_time += delta
	_blink()
	_core.color = Color(1.0, 0.85, 0.4) if exposed else Color(0.35, 0.55, 0.65)
	match stage:
		"idle":
			if stage_time >= stage_len:
				_begin_attack()
		"warn":
			if stage_time >= stage_len:
				_activate()
		"act":
			_tick_act()
			if stage_time >= stage_len:
				_end_act()
		"rec", "stagger":
			if stage_time >= stage_len:
				_set_stage("idle", IDLE_GAP)
		"transition":
			if stage_time >= stage_len:
				phase += 1
				_idx = 0
				phase_changed.emit(phase)
				_set_stage("idle", IDLE_GAP)


func _begin_attack() -> void:
	var cycle: Array = CYCLES[phase]
	attack = cycle[_idx % cycle.size()]
	_idx += 1
	if _idx % cycle.size() == 0:
		_cycles_done += 1
	_clear_fx()
	_wave = 0
	_wave2_fired = false
	_hit_landed = false
	var gy := position.y
	match attack:
		"SWEEP":
			zones = [[arena_left, arena_right, 0]]
			_fx_rect(arena_left, arena_right, gy - SWEEP_H, gy, false)
		"SLAM":
			var x := _target_x()
			zones = [[x - 40.0, x + 40.0, 0]]
			_fx_rect(x - 40.0, x + 40.0, gy - 220.0, gy, false)
		"ECHO":
			if _echo_left <= 0:
				_echo_left = ECHO_REPEAT
			var ex := _past_x(ECHO_DELAY)
			zones = [[ex - 40.0, ex + 40.0, 0]]
			_fx_rect(ex - 40.0, ex + 40.0, gy - 220.0, gy, false)
		"CRYSTALS":
			zones = []
			var w := (arena_right - arena_left) / float(SEGMENTS)
			for i in SEGMENTS:
				var x0 := arena_left + w * i
				var wave := i % 2  # wave 0 = odd-numbered segments from the left (1st, 3rd...), wave 1 the others
				zones.append([x0 + 4.0, x0 + w - 4.0, wave])
				_fx_rect(x0 + 4.0, x0 + w - 4.0, gy - 260.0, gy, wave == 1)
		"RIPPLE", "RIPPLE2":
			zones = []
			_fx_rect(position.x - 70.0, position.x + 70.0, gy - 10.0, gy, false)
		"EXPOSE":
			zones = []
	_set_stage("warn", _timing("warn"))


func _activate() -> void:
	var a: Dictionary = ATTACKS[attack]
	var gy := position.y
	var hit := Hit.make(float(a["dmg"]), self, Vector2(-160.0, -140.0))
	hit.parryable = bool(a["parry"])
	match attack:
		"SWEEP":
			_box(arena_left, arena_right, gy - SWEEP_H, gy, hit)
		"SLAM", "ECHO":
			_box(float(zones[0][0]), float(zones[0][1]), gy - 220.0, gy, hit)
		"CRYSTALS":
			_fire_wave(0, hit)
		"RIPPLE", "RIPPLE2":
			_spawn_ripples(hit)
			_second_ripple = attack == "RIPPLE"
		"EXPOSE":
			exposed = true
			_clear_fx()
	_attack_fx(0)
	_set_stage("act", _timing("act"))


## Formal effects for each strike (the code-drawn warning areas stay as the
## second signal). Effects are left in the area.
var _exposed_fx: AnimatedSprite2D


func _attack_fx(wave: int) -> void:
	var parent := get_parent()
	var gy := position.y
	match attack:
		"SWEEP":
			var x := arena_left + 64.0
			while x < arena_right:
				ArtSprites.burst(parent, "boss", "sweep", Vector2(x, gy - 48.0), art_facing() < 0)
				x += 128.0
		"SLAM", "ECHO":
			if not zones.is_empty():
				ArtSprites.burst(parent, "boss", attack.to_lower(), Vector2((float(zones[0][0]) + float(zones[0][1])) / 2.0, gy - 48.0))
		"RIPPLE", "RIPPLE2":
			for d in [-1.0, 1.0]:
				ArtSprites.burst(parent, "boss", "ripple", Vector2(position.x + d * 70.0, gy - 48.0), d < 0.0)
		"CRYSTALS":
			for z in zones:
				if int(z[2]) == wave:
					ArtSprites.burst(parent, "boss", "crystals_one" if wave == 0 else "crystals_two", Vector2((float(z[0]) + float(z[1])) / 2.0, gy - 48.0))
		"EXPOSE":
			if not is_instance_valid(_exposed_fx):
				_exposed_fx = ArtSprites.burst(self, "boss", "exposed", Vector2(0, -96), false, 1.0, 5)


func _clear_exposed_fx() -> void:
	if is_instance_valid(_exposed_fx):
		_exposed_fx.queue_free()
	_exposed_fx = null


func _tick_act() -> void:
	if attack == "CRYSTALS" and _wave == 0 and stage_time >= CRYSTAL_FIRST_HOLD:
		# Wave 1 is over; wave 2's segments become the solid warning now.
		_clear_boxes()
		_wave = 1
		_clear_fx()
		var gy := position.y
		for z in zones:
			if int(z[2]) == 1:
				_fx_rect(float(z[0]), float(z[1]), gy - 260.0, gy, false)
	elif attack == "CRYSTALS" and _wave == 1 and not _wave2_fired and stage_time >= CRYSTAL_SECOND_WAVE:
		_wave2_fired = true
		var hit := Hit.make(float(ATTACKS["CRYSTALS"]["dmg"]), self, Vector2(0, -160.0))
		hit.parryable = false
		_fire_wave(1, hit)
		Audio.play("boss_act_crystals")
		_attack_fx(1)
	elif attack == "RIPPLE2" and not _second_ripple and stage_time >= 0.7:
		_second_ripple = true
		var hit := Hit.make(float(ATTACKS["RIPPLE2"]["dmg"]), self, Vector2(0, -140.0))
		hit.parryable = false
		_spawn_ripples(hit)
		Audio.play("boss_act_ripple")
		_attack_fx(0)


func _end_act() -> void:
	_clear_boxes()
	exposed = false
	_clear_exposed_fx()
	if phase == 0 and attack == "SLAM" and not _hit_landed and not _p1_dodge_said:
		_p1_dodge_said = true
		caption.emit("C26-P1-02")
	if attack == "ECHO":
		_echo_left -= 1
		if _echo_left > 0:
			_idx -= 1  # replay the echo
			_clear_fx()
			_set_stage("rec", _timing("rec"))
			return
	_clear_fx()
	zones = []
	_set_stage("rec", _timing("rec"))


func _fire_wave(wave: int, hit: Hit) -> void:
	var gy := position.y
	for z in zones:
		if int(z[2]) == wave:
			_box(float(z[0]), float(z[1]), gy - 260.0, gy, hit)


func _spawn_ripples(hit: Hit) -> void:
	for d in [-1.0, 1.0]:
		var r := WardenRipple.new()
		r.setup(hit, d * RIPPLE_SPEED, arena_left, arena_right)
		r.position = Vector2(position.x + d * 56.0, position.y)
		get_parent().add_child(r)
		ripples.append(r)


func _target_x() -> float:
	var x := target.global_position.x if is_instance_valid(target) else position.x - 200.0
	return clampf(x, arena_left + 40.0, arena_right - 40.0)


## Where the target stood `delay` seconds ago (the echo replays it).
func _past_x(delay: float) -> float:
	var x := _target_x()
	for s in _trail:
		if _clock - float(s[0]) <= delay:
			x = float(s[1])
			break
	return clampf(x, arena_left + 40.0, arena_right - 40.0)


func _box(x0: float, x1: float, y0: float, y1: float, hit: Hit) -> void:
	var hb := Hitbox.new()
	hb.setup(Vector2(x1 - x0, y1 - y0), Vector2.ZERO, PLAYER_HURT_MASK)
	hb.position = Vector2((x0 + x1) / 2.0, (y0 + y1) / 2.0)
	hb.landed.connect(func(_t: Node, _h: Hit) -> void: _hit_landed = true)
	get_parent().add_child(hb)
	hb.activate(hit)
	_boxes.append(hb)


func _clear_boxes() -> void:
	for b in _boxes:
		if is_instance_valid(b):
			b.queue_free()
	_boxes.clear()


## Warning: a hatched floor strip (wave 1: outlined only) plus chevrons on top.
func _fx_rect(x0: float, x1: float, y0: float, y1: float, outline_only: bool) -> void:
	var n := Node2D.new()
	var p := Polygon2D.new()
	p.polygon = PackedVector2Array([Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(x0, y1)])
	p.color = Color(1.0, 0.3, 0.2, 0.08 if outline_only else 0.22)
	n.add_child(p)
	var line := Line2D.new()
	line.points = PackedVector2Array([Vector2(x0, y1), Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1)])
	line.width = 2.0
	line.default_color = Color(1.0, 0.45, 0.3, 0.9)
	n.add_child(line)
	var cx := (x0 + x1) / 2.0
	for k in (2 if outline_only else 1):
		var c := Polygon2D.new()
		var top := y1 - 46.0 - 14.0 * k
		c.polygon = PackedVector2Array([Vector2(cx - 8, top), Vector2(cx + 8, top), Vector2(cx, top + 10)])
		c.color = Color(1.0, 0.35, 0.25)
		n.add_child(c)
	n.z_index = 5
	get_parent().add_child(n)
	_fx.append(n)


func _clear_fx() -> void:
	for n in _fx:
		if is_instance_valid(n):
			n.queue_free()
	_fx.clear()


func _blink() -> void:
	var on := stage == "warn" and int(stage_time * 8.0) % 2 == 0
	for n in _fx:
		if is_instance_valid(n):
			n.modulate.a = 1.0 if (on or stage != "warn") else 0.45
	_warn.visible = stage == "warn"


func receive_hit(hit: Hit) -> int:
	if not can_be_hurt():
		last_reaction = ""  # a refused hit reacts with nothing (no stale bonus)
		damaged.emit(0, "")
		Audio.play("block", global_position, -6.0)
		return 0
	var h := hit.copy()
	if exposed:
		h.damage *= 1.5
	var floor_hp := 0 if phase == 2 else int(ceil(float(max_hp) * PHASE_HP[phase + 1]))
	# The base class would kill outright on an oversized hit; HP is applied
	# here instead, so no single hit can jump past a phase threshold.
	var before := hp
	immortal = true
	var dmg := super.receive_hit(h)
	immortal = false
	hp = maxi(before - dmg, floor_hp)
	if hp == 0:
		_die()
	elif phase < 2 and hp <= floor_hp:
		_begin_transition()
	return dmg


func _begin_transition() -> void:
	_clear_boxes()
	_clear_fx()
	zones = []
	exposed = false
	_echo_left = 0
	_clear_exposed_fx()
	_set_stage("transition", TRANSITION)
	if phase == 0:
		for k in ["C26-P2-01", "C26-P2-02", "C26-P2-03"]:
			caption.emit(k)
	else:
		for k in ["C26-P3-01", "C26-P3-02"]:
			caption.emit(k)


func _die() -> void:
	_clear_boxes()
	_clear_fx()
	for r in ripples:
		if is_instance_valid(r):
			r.queue_free()
	ripples.clear()
	zones = []
	exposed = false
	stage = "dead"
	state = "dead"
	_clear_exposed_fx()
	Audio.boss_stage(self, "dead")
	_hitbox.deactivate()
	defeated.emit(self)
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.8)
	tw.tween_callback(queue_free)


## Shared timed effects from Enemy (its _physics_process is replaced here):
## the elemental aura and the armour break expire on the same clock.
func _age_effects(delta: float) -> void:
	_armor_break_time -= delta
	if _armor_break_time <= 0.0:
		_armor_break = 0.0
	if aura != "":
		aura_time -= delta
		if aura_time <= 0.0:
			aura = ""


## The Boss cannot be frozen in place (control resistance); reactions still hurt.
func apply_slow(_amount: float, _seconds: float) -> void:
	pass


func on_parried() -> void:
	if stage == "act" and bool(ATTACKS.get(attack, {}).get("parry", false)):
		_clear_boxes()
		_clear_fx()
		zones = []
		_set_stage("stagger", STAGGER)
		_flash()


func _exit_tree() -> void:
	_clear_boxes()
	_clear_fx()


## Ground wave: low, jumpable; never stops at walls of the arena early.
class WardenRipple extends Area2D:
	var hit: Hit
	var speed := 0.0
	var left := 0.0
	var right := 0.0
	var _done := {}

	func setup(h: Hit, v: float, l: float, r: float) -> void:
		hit = h
		speed = v
		left = l
		right = r
		collision_layer = 0
		collision_mask = 4
		monitorable = false
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(22, 22)
		shape.shape = rect
		shape.position = Vector2(0, -11)
		add_child(shape)
		var p := Polygon2D.new()
		p.polygon = PackedVector2Array([Vector2(-14, 0), Vector2(-6, -24), Vector2(0, -12), Vector2(6, -24), Vector2(14, 0)])
		p.color = Color(0.55, 0.85, 1.0, 0.9)
		add_child(p)

	func _physics_process(delta: float) -> void:
		position.x += speed * delta
		if position.x < left or position.x > right:
			queue_free()
			return
		for a in get_overlapping_areas():
			var t := a.get_parent()
			if _done.has(t) or not t.has_method("receive_hit"):
				continue
			_done[t] = true
			t.receive_hit(hit.copy())
