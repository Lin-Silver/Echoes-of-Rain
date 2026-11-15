class_name PlayerCombat
extends Node2D
## Class kit for Lian. Fixed-step timers only (physics frames).
## Warrior: 3-hit sword combo, Q block with perfect-parry window, rage.
## Mage: spell bolt, hold attack to charge a piercing bolt (mana).

signal hp_changed(hp: int, max_hp: int)
signal resource_changed(value: float, max_value: float)
signal died
signal parried(attacker: Node)

const ENEMY_HURT_MASK := 8
const HURT_IFRAMES := 0.5

var player: Player
var class_id := "UNCHOSEN"
var max_hp := 100
var hp := 100
var resource := 0.0
var resource_max := 100.0
var blocking := false

var _attack_buffer := 0.0
var _combo_index := -1
var _phase := ""            # "", "windup", "active", "recover"
var _phase_time := 0.0
var _combo_window := 0.0
var _queued_next := false
var _block_time := -1.0
var _block_cooldown := 0.0
var _hurt_iframes := 0.0
var _bolt_cooldown := 0.0
var _charge_time := -1.0
var _hitbox: Hitbox
var _swing: Polygon2D
## Scripted input for tests: {attack, attack_held, block}
var input_override: Variant = null


func setup(p: Player, cls: String) -> void:
	player = p
	class_id = cls
	setup_stats()
	hp = max_hp
	_hitbox = Hitbox.new()
	_hitbox.setup(Vector2(40, 30), Vector2(28, -28), ENEMY_HURT_MASK)
	_hitbox.landed.connect(_on_melee_landed)
	add_child(_hitbox)
	_swing = Polygon2D.new()
	_swing.polygon = PackedVector2Array([Vector2(8, -44), Vector2(52, -36), Vector2(56, -20), Vector2(10, -14)])
	_swing.color = Color(0.85, 0.9, 1.0, 0.55)
	_swing.visible = false
	add_child(_swing)


func setup_stats() -> void:
	var def := CombatRules.class_def(class_id) if can_fight() else {"max_hp": 100}
	max_hp = int(def["max_hp"])
	resource_max = float(def.get("rage_max", def.get("mana_max", 100)))
	resource = 0.0 if class_id == "WARRIOR" else resource_max
	hp_changed.emit(hp, max_hp)
	resource_changed.emit(resource, resource_max)


func can_fight() -> bool:
	return class_id == "WARRIOR" or class_id == "MAGE"


func _physics_process(delta: float) -> void:
	if player == null:
		return
	_hurt_iframes = maxf(_hurt_iframes - delta, 0.0)
	scale.x = 1.0 if player.facing >= 0 else -1.0
	if not can_fight():
		return
	var attack_pressed := false
	var attack_held := false
	var block_held := false
	if input_override != null:
		attack_pressed = bool(input_override.get("attack", false))
		attack_held = bool(input_override.get("attack_held", false))
		block_held = bool(input_override.get("block", false))
		input_override["attack"] = false
	elif player.control_enabled:
		attack_pressed = Input.is_action_just_pressed("attack")
		attack_held = Input.is_action_pressed("attack")
		block_held = Input.is_action_pressed("block")
	_attack_buffer = 0.12 if attack_pressed else maxf(_attack_buffer - delta, 0.0)
	if class_id == "WARRIOR":
		_warrior(delta, block_held)
	else:
		_mage(delta, attack_pressed, attack_held)


# --- Warrior --------------------------------------------------------------

func _warrior(delta: float, block_held: bool) -> void:
	var def := CombatRules.WARRIOR
	_block_cooldown = maxf(_block_cooldown - delta, 0.0)
	if block_held and _phase == "" and (blocking or _block_cooldown <= 0.0):
		if not blocking:
			blocking = true
			_block_time = 0.0
		else:
			_block_time += delta
	elif blocking:
		blocking = false
		_block_time = -1.0
		_block_cooldown = 0.25
	player.speed_scale = 0.35 if blocking else 1.0
	if blocking:
		return
	_combo_window = maxf(_combo_window - delta, 0.0)
	if _phase == "":
		if _attack_buffer > 0.0:
			_attack_buffer = 0.0
			_combo_index = (_combo_index + 1) % 3 if _combo_window > 0.0 else 0
			_queued_next = false
			_enter("windup")
		return
	_phase_time += delta
	if _attack_buffer > 0.0 and (_phase == "active" or _phase == "recover") and _combo_index < 2:
		_attack_buffer = 0.0
		_queued_next = true
	var step: Dictionary = def["combo"][_combo_index]
	match _phase:
		"windup":
			if _phase_time >= step["windup"]:
				_hitbox.position = Vector2.ZERO
				_hitbox.scale = Vector2(step["reach"].x / 40.0, step["reach"].y / 30.0)
				_hitbox.activate(Hit.make(step["damage"], player, Vector2(step["knockback"] * player.facing, -60)))
				_swing.visible = true
				_enter("active")
		"active":
			if _phase_time >= step["active"]:
				_hitbox.deactivate()
				_swing.visible = false
				_enter("recover")
		"recover":
			# Buffered input during recovery chains the next hit.
			if _phase_time >= step["recover"]:
				_phase = ""
				_combo_window = def["combo_window"] if _combo_index < 2 else 0.0
				if _queued_next:
					# Input pressed during this swing chains straight into the next.
					_queued_next = false
					_combo_index += 1
					_enter("windup")


func _enter(p: String) -> void:
	_phase = p
	_phase_time = 0.0


func _on_melee_landed(_target: Node, _hit: Hit) -> void:
	_gain(CombatRules.WARRIOR["rage_per_hit"])


func _gain(amount: float) -> void:
	resource = clampf(resource + amount, 0.0, resource_max)
	resource_changed.emit(resource, resource_max)


# --- Mage -----------------------------------------------------------------

func _mage(delta: float, pressed: bool, held: bool) -> void:
	var def := CombatRules.MAGE
	_bolt_cooldown = maxf(_bolt_cooldown - delta, 0.0)
	if resource < resource_max:
		_gain(def["mana_regen"] * delta)
	if pressed:
		_charge_time = 0.0
	elif held and _charge_time >= 0.0:
		_charge_time += delta
	elif not held and _charge_time >= 0.0:
		var charged: bool = _charge_time >= def["charged_bolt"]["charge_time"] and resource >= def["charged_bolt"]["mana"]
		_charge_time = -1.0
		if _bolt_cooldown <= 0.0:
			_fire(charged)
	player.speed_scale = 0.6 if _charge_time >= def["charged_bolt"]["charge_time"] else 1.0


func charge_ratio() -> float:
	if class_id != "MAGE" or _charge_time < 0.0:
		return 0.0
	return clampf(_charge_time / CombatRules.MAGE["charged_bolt"]["charge_time"], 0.0, 1.0)


func _fire(charged: bool) -> void:
	var def: Dictionary = CombatRules.MAGE["charged_bolt" if charged else "bolt"]
	_bolt_cooldown = CombatRules.MAGE["bolt"]["cooldown"]
	if charged:
		_gain(-float(def["mana"]))
	var p := Projectile.new()
	p.setup(Hit.make(def["damage"], player, Vector2(60 * player.facing, -20)), Vector2(def["speed"] * player.facing, 0),
		Color(1.0, 0.85, 0.5) if charged else Color(0.7, 0.85, 1.0), 6.0 if charged else 4.0, ENEMY_HURT_MASK)
	p.pierce = def.get("pierce", false)
	p.position = player.position + Vector2(18 * player.facing, -30)
	player.get_parent().add_child(p)


# --- Taking damage ----------------------------------------------------------

## Returns the damage actually taken (0 when avoided/parried).
func receive_hit(hit: Hit) -> int:
	if player.invulnerable or _hurt_iframes > 0.0 or hp <= 0:
		return 0
	var guard := 0.0
	if class_id == "WARRIOR" and blocking and _facing_source(hit):
		if hit.parryable and CombatRules.is_parry(_block_time, CombatRules.WARRIOR["parry_window"]):
			_gain(CombatRules.WARRIOR["rage_per_parry"])
			parried.emit(hit.source)
			if is_instance_valid(hit.source) and hit.source.has_method("on_parried"):
				hit.source.on_parried()
			return 0
		guard = CombatRules.WARRIOR["guard_reduction"]
	var defense := float(CombatRules.class_def(class_id).get("defense", 0)) if can_fight() else 0.0
	var dmg := CombatRules.damage(hit.damage, defense, guard)
	hp = maxi(hp - dmg, 0)
	_hurt_iframes = HURT_IFRAMES
	player.velocity += hit.knockback * (0.3 if guard > 0.0 else 1.0)
	hp_changed.emit(hp, max_hp)
	if hp == 0:
		died.emit()
	return dmg


func heal_full() -> void:
	hp = max_hp
	hp_changed.emit(hp, max_hp)


func _facing_source(hit: Hit) -> bool:
	if not is_instance_valid(hit.source):
		return true
	var dx: float = hit.source.global_position.x - player.global_position.x
	return dx == 0.0 or signf(dx) == float(player.facing)
