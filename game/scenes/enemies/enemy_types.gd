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
		body_size = Vector2(40, 26)
		color = Color(0.42, 0.5, 0.58)
		loot_table = "RAIN_WOLF"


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

	func receive_hit(hit: Hit) -> int:
		var h := hit.copy()
		h.knockback = Vector2.ZERO
		var d := super.receive_hit(h)
		if hp == 0 and is_instance_valid(_wall):
			_wall.queue_free()
		return d
