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
