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
