class_name EnemyTypes
extends RefCounted
## Factory for enemy kinds. Placeholder visuals (shapes) until GPT sprites.

static func create(kind: String) -> Enemy:
	var e: Enemy
	match kind:
		"RAIN_WOLF":
			e = RainWolf.new()
		"TRAINING_DUMMY":
			e = TrainingDummy.new()
		"ECHO_REMNANT":
			e = EchoRemnant.new()
		"MINING_CONSTRUCT":
			e = MiningConstruct.new()
		"CRYSTAL_SENTINEL":
			e = CrystalSentinel.new()
		"MINE_HEAVY_GUARD":
			e = HeavyGuard.new()
		"MOSS_SHELL":
			e = MossShell.new()
		"THORN_VINE":
			e = ThornVine.new()
		"FOREST_ROOTBINDER":
			e = ForestRootbinder.new()
		"WARDEN_ECHO":
			e = WardenBoss.new()
		_:
			push_error("Unknown enemy kind " + kind)
			return null
	e.enemy_id = kind
	return e


## 雨蚀狼 (forest common #1): fast pounce with a readable crouch, long recovery.
class RainWolf extends Enemy:
	func configure() -> void:
		max_hp = 46
		attack_damage = 14.0
		aggro_range = 240.0
		attack_range = 140.0
		telegraph_time = 0.45
		attack_time = 0.35
		recover_time = 0.7
		move_speed = 55.0
		lunge_speed = 380.0
		poise = 20.0  # two blows during the crouch call the pounce off
		body_size = Vector2(40, 26)
		color = Color(0.42, 0.5, 0.58)
		loot_table = "RAIN_WOLF"

	func art_name(want: String) -> String:
		return "pounce" if want == "attack" else want


## Training dummy near the library (GDD §4.1): never attacks, never dies.
class TrainingDummy extends Enemy:
	func configure() -> void:
		max_hp = 9999
		immortal = true
		aggro_range = 0.0
		move_speed = 0.0
		patrol_half_width = 0.0
		body_size = Vector2(24, 52)
		color = Color(0.62, 0.48, 0.32)

	func art_name(want: String) -> String:
		return "hit" if want == "hurt" else "idle"


## 游离残影 (common #6): a recorded motion replaying on a fixed rhythm.
## Barely moves; long, very readable wind-up, then a ground wave in front.
class EchoRemnant extends Enemy:
	func configure() -> void:
		max_hp = 38
		attack_damage = 12.0
		aggro_range = 200.0
		attack_range = 120.0
		telegraph_time = 0.8
		attack_time = 0.3
		recover_time = 1.1
		move_speed = 18.0
		lunge_speed = 0.0
		patrol_half_width = 24.0
		poise = 18.0
		body_size = Vector2(26, 50)
		color = Color(0.7, 0.78, 0.95, 0.55)
		loot_table = "ECHO_REMNANT"

	func _start_attack() -> void:
		# Ground wave: no lunge, wide horizontal hitbox in front.
		_hitbox.position = Vector2(facing * 48, 0)
		_hitbox.scale = Vector2(2.2, 0.6)
		_hitbox.activate(Hit.make(attack_damage, self, Vector2(160 * facing, -100)))


## 采掘构装体 (common #4): slow heavy slam with a long, parryable wind-up.
class MiningConstruct extends Enemy:
	func configure() -> void:
		max_hp = 70
		defense = 2.0
		attack_damage = 18.0
		aggro_range = 220.0
		attack_range = 70.0
		telegraph_time = 0.7
		attack_time = 0.25
		recover_time = 0.9
		move_speed = 35.0
		lunge_speed = 60.0
		flinch_time = 0.0  # a heavy machine: blows never stop the slam
		body_size = Vector2(44, 44)
		color = Color(0.55, 0.42, 0.3)
		loot_table = "MINING_CONSTRUCT"


## 晶核哨兵 (common #5): stationary, charges a visible crystal shot; its core is
## exposed (double damage) during the long recovery after firing.
class CrystalSentinel extends Enemy:
	func configure() -> void:
		max_hp = 36
		attack_damage = 12.0
		aggro_range = 300.0
		attack_range = 290.0
		telegraph_time = 0.9
		attack_time = 0.15
		recover_time = 1.3
		move_speed = 0.0
		lunge_speed = 0.0
		patrol_half_width = 0.0
		poise = 16.0  # hitting the charging crystal stops the shot
		body_size = Vector2(26, 40)
		color = Color(0.45, 0.75, 0.85)
		loot_table = "CRYSTAL_SENTINEL"

	func _start_attack() -> void:
		if not is_instance_valid(target):
			return
		var p := Projectile.new()
		var dir := (target.global_position + Vector2(0, -26) - (global_position + Vector2(0, -30))).normalized()
		p.setup(Hit.make(attack_damage, self, dir * 120.0), dir * 300.0, Color(0.5, 0.95, 1.0), 5.0, PLAYER_HURT_MASK)
		p.position = position + Vector2(0, -30)
		get_parent().add_child(p)

	func receive_hit(hit: Hit) -> int:
		var h := hit.copy()
		if state == "recover":
			h.damage *= 2.0  # exposed core
		return super.receive_hit(h)


## 矿坑重装守卫 (elite #2): frontal armour halves damage unless the armour is
## broken (W_A02), the hit comes from behind, or it triggers an elemental reaction.
class HeavyGuard extends Enemy:
	func configure() -> void:
		max_hp = 150
		defense = 3.0
		attack_damage = 22.0
		aggro_range = 200.0
		attack_range = 90.0
		telegraph_time = 0.75
		attack_time = 0.3
		recover_time = 1.0
		stagger_time = 1.2
		move_speed = 30.0
		lunge_speed = 90.0
		patrol_half_width = 40.0
		flinch_time = 0.0  # elite: only a parry or broken armour opens it
		body_size = Vector2(52, 60)
		color = Color(0.5, 0.5, 0.56)
		loot_table = "MINE_HEAVY_GUARD"

	func receive_hit(hit: Hit) -> int:
		var from_front := true
		if is_instance_valid(hit.source):
			from_front = signf(hit.source.global_position.x - global_position.x) == float(facing)
		var reacts := hit.element != "" and aura != "" and aura != hit.element
		var h := hit.copy()
		if from_front and _armor_break <= 0.0 and not reacts:
			h.damage *= 0.5
		art_hurt = "guard" if from_front and _armor_break <= 0.0 and not reacts else "hurt"
		return super.receive_hit(h)


## Breakable boulder (指定可破坏障碍): blocks the path with a static body until
## destroyed by any damage. Never attacks, never moves.
class BreakableRock extends Enemy:
	var _wall: StaticBody2D
	var _w := 64.0
	var _h := 96.0
	var _hp := 40

	func configure_from(b: Dictionary, tile: int) -> void:
		_w = float(b["width_tiles"]) * tile
		_h = (float(b["bottom_row"]) - float(b["top_row"]) + 1.0) * tile
		_hp = int(b.get("hp", 40))
		spawn_id = String(b["id"])

	func configure() -> void:
		max_hp = _hp
		aggro_range = 0.0
		move_speed = 0.0
		patrol_half_width = 0.0
		body_size = Vector2(_w, _h)
		color = Color(0.42, 0.36, 0.32)
		enemy_id = "BREAKABLE_ROCK"
		flinch_time = 0.0

	func _ready() -> void:
		super._ready()
		collision_mask = 0
		_wall = StaticBody2D.new()
		_wall.collision_layer = 1
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = body_size
		shape.shape = rect
		shape.position = Vector2(0, -body_size.y / 2.0)
		_wall.add_child(shape)
		add_child(_wall)

	func _physics_process(_delta: float) -> void:
		pass

	## Three sizes of art; the closest to this boulder's footprint.
	func art_dir() -> String:
		var size := "small" if _w <= 32.0 else ("tall" if _h > 64.0 else "medium")
		return ArtSprites.ROOT + "/sprites/breakable_rock/" + size

	func art_facing() -> int:
		return 1

	func art_anim() -> String:
		return "broken" if hp == 0 else ("intact" if hp >= max_hp else "cracked")

	func receive_hit(hit: Hit) -> int:
		var h := hit.copy()
		h.knockback = Vector2.ZERO
		var d := super.receive_hit(h)
		if hp == 0 and is_instance_valid(_wall):
			_wall.queue_free()
		return d


## 苔壳虫 (forest common 2): an armoured shell in front, a soft back. The
## shell turns toward Lian only after TURN_DELAY, and its attack is a roll
## that carries it past her, so it recovers with its back to her: that is the
## opening for both classes. Placeholder visuals (polygon shapes, no art yet).
class MossShell extends Enemy:
	const FRONT_MULT := 0.25
	const BACK_MULT := 1.5
	const TURN_DELAY := 0.9
	## Direction the armoured front faces (lags behind `facing`).
	var shell_dir := -1
	var _turn_wait := 0.0

	func configure() -> void:
		max_hp = 54
		defense = 1.0
		attack_damage = 13.0
		aggro_range = 210.0
		attack_range = 120.0
		telegraph_time = 0.6
		attack_time = 0.55
		recover_time = 1.1
		move_speed = 28.0
		lunge_speed = 300.0
		patrol_half_width = 40.0
		body_size = Vector2(40, 26)
		color = Color(0.36, 0.5, 0.3)
		loot_table = "MOSS_SHELL"

	func _physics_process(delta: float) -> void:
		super._physics_process(delta)
		if state == "dead":
			return
		if state == "attack":
			shell_dir = facing  # rolling: the shell leads
			_turn_wait = 0.0
		elif state != "recover" and facing != shell_dir:
			_turn_wait += delta * _slow_mult  # frost slows the turn too
			if _turn_wait >= TURN_DELAY:
				shell_dir = facing
				_turn_wait = 0.0
		else:
			_turn_wait = 0.0
		_body.scale.x = float(shell_dir) * -1.0

	## The roll passes through Lian (her body does not stop it); it collides
	## with her again once it is back to walking.
	var _passing: Node = null

	func _start_attack() -> void:
		if is_instance_valid(target) and target is PhysicsBody2D:
			_passing = target
			add_collision_exception_with(target)
		super._start_attack()

	func _set_state(s: String) -> void:
		super._set_state(s)
		if (s == "chase" or s == "idle") and is_instance_valid(_passing):
			remove_collision_exception_with(_passing)
			_passing = null

	func art_facing() -> int:
		return shell_dir

	func hit_from_front(hit: Hit) -> bool:
		if not is_instance_valid(hit.source):
			return true
		return signf(hit.source.global_position.x - global_position.x) == float(shell_dir)

	func receive_hit(hit: Hit) -> int:
		var h := hit.copy()
		h.damage *= FRONT_MULT if hit_from_front(hit) else BACK_MULT
		return super.receive_hit(h)

	## The shell takes blows without flinching; the soft back does not.
	func can_flinch(hit: Hit) -> bool:
		return not hit_from_front(hit)


## 荆棘藤怪 (forest common 3): rooted. It marks thorn zones on the ground for
## a full second, one always under Lian, with safe gaps between them; then the
## thorns erupt. Step into a gap, strike during the long recovery.
## Placeholder visuals.
class ThornVine extends Enemy:
	const ZONE_W := 64.0
	const GAP_W := 64.0
	const REACH := 256.0
	## Zone centres (relative x) of the current attack.
	var zones: Array = []
	var _marks: Array = []
	var _boxes: Array = []

	func configure() -> void:
		max_hp = 44
		attack_damage = 14.0
		aggro_range = 260.0
		attack_range = 250.0
		telegraph_time = 1.0
		attack_time = 0.35
		recover_time = 1.2
		move_speed = 0.0
		lunge_speed = 0.0
		patrol_half_width = 0.0
		body_size = Vector2(30, 46)
		color = Color(0.3, 0.42, 0.22)
		loot_table = "THORN_VINE"

	func _ready() -> void:
		super._ready()
		for i in int(REACH * 2.0 / (ZONE_W + GAP_W)) + 2:
			var m := Polygon2D.new()
			m.polygon = PackedVector2Array([Vector2(-ZONE_W / 2.0, 0), Vector2(ZONE_W / 2.0, 0), Vector2(ZONE_W / 2.0, -6), Vector2(-ZONE_W / 2.0, -6)])
			m.color = Color(1.0, 0.35, 0.25, 0.7)
			m.visible = false
			add_child(m)
			_marks.append(m)
			var b := Hitbox.new()
			b.setup(Vector2(ZONE_W, 40), Vector2(0, -20), PLAYER_HURT_MASK)
			add_child(b)
			_boxes.append(b)

	## Zones every ZONE_W + GAP_W, one centred on Lian, within REACH.
	func plan_zones() -> void:
		zones.clear()
		if not is_instance_valid(target):
			return
		var px := target.global_position.x - global_position.x
		var step := ZONE_W + GAP_W
		var c := px - floorf((px + REACH) / step) * step
		while c <= REACH:
			if c >= -REACH:
				zones.append(c)
			c += step

	func _set_state(s: String) -> void:
		super._set_state(s)
		if s == "telegraph":
			plan_zones()
			for i in _marks.size():
				_marks[i].visible = i < zones.size()
				if i < zones.size():
					_marks[i].position.x = zones[i]
					_marks[i].scale.y = 1.0
		elif s != "attack":
			for m in _marks:
				m.visible = false
			for b in _boxes:
				b.deactivate()

	func _start_attack() -> void:
		for i in zones.size():
			_marks[i].scale.y = 6.0  # the thorns are up
			_boxes[i].position.x = zones[i]
			_boxes[i].activate(Hit.make(attack_damage, self, Vector2(0, -260)))


## 森域盘根者 (forest elite 1): two readable attacks, then a long counter
## window. Close: a low root sweep on both sides (jump it or stand clear).
## Far: a grasp along the ground in front that drags Lian in (dodge through it
## or stand behind it). It keeps to its clearing (leash) and does not come back
## once defeated. Placeholder visuals.
class ForestRootbinder extends Enemy:
	const SWEEP_RADIUS := 170.0
	const GRASP_RANGE := 290.0
	const LEASH := 140.0
	var mode := ""
	var _sweep: Hitbox
	var _grasp: Hitbox
	var _mark_l: Polygon2D
	var _mark_r: Polygon2D
	var _mark_g: Polygon2D

	func configure() -> void:
		max_hp = 220
		defense = 2.0
		attack_damage = 16.0
		aggro_range = 200.0
		attack_range = GRASP_RANGE - 20.0
		telegraph_time = 1.0
		attack_time = 0.3
		recover_time = 1.5
		stagger_time = 1.4
		move_speed = 22.0
		lunge_speed = 0.0
		patrol_half_width = 30.0
		body_size = Vector2(70, 72)
		flinch_time = 0.0  # elite: rooted, it does not flinch
		color = Color(0.32, 0.36, 0.22)
		loot_table = "FOREST_ROOTBINDER"

	func _ready() -> void:
		super._ready()
		_sweep = Hitbox.new()
		_sweep.setup(Vector2(SWEEP_RADIUS * 2.0, 26), Vector2(0, -13), PLAYER_HURT_MASK)
		add_child(_sweep)
		_grasp = Hitbox.new()
		_grasp.setup(Vector2(GRASP_RANGE - 40.0, 60), Vector2(0, -30), PLAYER_HURT_MASK)
		add_child(_grasp)
		_mark_l = _bar(-SWEEP_RADIUS, 0.0)
		_mark_r = _bar(0.0, SWEEP_RADIUS)
		_mark_g = _bar(40.0, GRASP_RANGE)

	func _bar(a: float, b: float) -> Polygon2D:
		var m := Polygon2D.new()
		m.polygon = PackedVector2Array([Vector2(a, 0), Vector2(b, 0), Vector2(b, -8), Vector2(a, -8)])
		m.color = Color(1.0, 0.35, 0.25, 0.7)
		m.visible = false
		add_child(m)
		return m

	func _physics_process(delta: float) -> void:
		# Leash: it does not chase Lian out of its clearing.
		if state == "chase" and absf(position.x - _home_x) > LEASH and not _target_in(SWEEP_RADIUS):
			_set_state("idle")
		super._physics_process(delta)

	func _set_state(s: String) -> void:
		if s == "telegraph" and is_instance_valid(target):
			mode = "sweep" if absf(target.global_position.x - global_position.x) <= SWEEP_RADIUS else "grasp"
			telegraph_time = 1.0 if mode == "sweep" else 0.9
		super._set_state(s)
		var warn := s == "telegraph"
		_mark_l.visible = warn and mode == "sweep"
		_mark_r.visible = warn and mode == "sweep"
		_mark_g.visible = warn and mode == "grasp"
		_mark_g.scale.x = float(facing)
		if s != "attack":
			_sweep.deactivate()
			_grasp.deactivate()

	func art_name(want: String) -> String:
		if want == "telegraph":
			return "telegraph_" + mode
		if want == "attack":
			return mode
		return want

	func _start_attack() -> void:
		if mode == "sweep":
			_sweep.activate(Hit.make(attack_damage, self, Vector2(220 * facing, -140)))
		else:
			_grasp.position.x = facing * (40.0 + (GRASP_RANGE - 40.0) / 2.0)
			# The grasp drags Lian toward it (a pull, not a push).
			_grasp.activate(Hit.make(12.0, self, Vector2(-420 * facing, -60)))
