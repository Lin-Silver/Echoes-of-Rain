class_name PlayerCombat
extends Node2D
## Class kit for Lian. Fixed-step timers only (physics frames).
## Warrior: 3-hit sword combo, Q block with perfect-parry window, rage.
## Mage: spell bolt, hold attack to charge a piercing bolt (mana).
## Both: 3 equipped actives (keys 1-3), ultimate (4/R), passives, equipment
## stats. Skill numbers come from data/skills.json; nothing is model-driven.

signal hp_changed(hp: int, max_hp: int)
signal resource_changed(value: float, max_value: float)
signal died
signal parried(attacker: Node)
## Damage actually taken (after guard); `guarded` when a block absorbed part.
signal hurt(amount: int, guarded: bool)
signal skill_used(skill_id: String)
signal skill_refused(skill_id: String, reason: String)

const ENEMY_HURT_MASK := 8
const HURT_IFRAMES := 0.5
const SKILL_KEYS := ["skill_1", "skill_2", "skill_3"]

var player: Player
var class_id := "UNCHOSEN"
var max_hp := 100
var hp := 100
var resource := 0.0
var resource_max := 100.0
var blocking := false
var stats := {"atk": 0, "elem_atk": 0, "def": 0, "hp": 0, "crit": 0, "resource_eff": 0}
var resonance := 0
var cooldowns := {}
var rng := RandomNumberGenerator.new()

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
var _since_parry := 99.0
var _since_dodge := 99.0
var _resonance_timer := 0.0
var _last_element := ""
var _skill_busy := 0.0
var _skill_charge := {}     # skill_id -> held seconds
var _hitbox: Hitbox
var _swing: Polygon2D
## Scripted input for tests: {attack, attack_held, block, skill_1.., skill_1_held.., ultimate}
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
	stats = ItemRules.equipment_stats(GameState.data["player"])
	max_hp = int(def["max_hp"]) + int(stats["hp"]) + int(SkillRules.passive_total(GameState.data["player"], "hp"))
	hp = mini(hp, max_hp)
	resource_max = float(def.get("rage_max", def.get("mana_max", 100)))
	if class_id == "WARRIOR":
		resource = minf(resource, resource_max)
	elif class_id == "MAGE":
		resource = resource_max
	hp_changed.emit(hp, max_hp)
	resource_changed.emit(resource, resource_max)


## Re-reads gear/passives (after equipping or learning) without healing.
func refresh_stats() -> void:
	var r := resource
	setup_stats()
	if class_id == "MAGE":
		resource = minf(r, resource_max)
	resource_changed.emit(resource, resource_max)


func can_fight() -> bool:
	return class_id == "WARRIOR" or class_id == "MAGE"


func defense() -> float:
	return float(CombatRules.class_def(class_id).get("defense", 0)) + float(stats["def"]) if can_fight() else 0.0


func _physics_process(delta: float) -> void:
	if player == null:
		return
	_hurt_iframes = maxf(_hurt_iframes - delta, 0.0)
	_since_parry += delta
	_since_dodge = 0.0 if player.is_dodging() else _since_dodge + delta
	_skill_busy = maxf(_skill_busy - delta, 0.0)
	for k in cooldowns.keys():
		cooldowns[k] = maxf(float(cooldowns[k]) - delta, 0.0)
	if resonance > 0:
		_resonance_timer -= delta
		if _resonance_timer <= 0.0:
			resonance = 0
	scale.x = 1.0 if player.facing >= 0 else -1.0
	if not can_fight():
		return
	var inp := _read_input()
	# An attack pressed during a skill is held until the skill finishes.
	if inp["attack"]:
		_attack_buffer = 0.12
	elif _skill_busy <= 0.0:
		_attack_buffer = maxf(_attack_buffer - delta, 0.0)
	_skills(delta, inp)
	if class_id == "WARRIOR":
		_warrior(delta, inp["block"])
	else:
		_mage(delta, inp["attack"], inp["attack_held"])


func _read_input() -> Dictionary:
	var inp := {"attack": false, "attack_held": false, "block": false, "ultimate": false}
	for k in SKILL_KEYS:
		inp[k] = false
		inp[k + "_held"] = false
	if input_override != null:
		for k in inp.keys():
			inp[k] = bool(input_override.get(k, false))
		for k in ["attack", "ultimate"] + SKILL_KEYS:
			input_override[k] = false
	elif player.control_enabled:
		inp["attack"] = player._consume("attack")
		# With the pointer out (Alt), a held mouse button is not a held attack.
		inp["attack_held"] = Input.is_physical_key_pressed(KEY_J) if Player.pointer_shown() else Input.is_action_pressed("attack")
		inp["block"] = Input.is_action_pressed("block")
		inp["ultimate"] = player._consume("ultimate")
		for k in SKILL_KEYS:
			inp[k] = player._consume(k)
			inp[k + "_held"] = Input.is_action_pressed(k)
	return inp


# --- Damage helpers -----------------------------------------------------------

func physical_damage(base: float) -> float:
	return (base + float(stats["atk"])) * (1.0 + SkillRules.passive_total(GameState.data["player"], "phys_mult")) * _crit()


func spell_damage(base: float) -> float:
	var res := 1.0 + resonance * float(SkillRules.data()["resonance"]["bonus_per_stack"])
	return (base + float(stats["elem_atk"])) * (1.0 + SkillRules.passive_total(GameState.data["player"], "elem_mult")) * res * _crit()


func _crit() -> float:
	return 1.5 if int(stats["crit"]) > 0 and rng.randi_range(1, 100) <= int(stats["crit"]) else 1.0


func _deliver(target: Node, hit: Hit) -> void:
	if not is_instance_valid(target) or not target.has_method("receive_hit"):
		return
	target.receive_hit(hit)
	_after_external_hit(target)


func _after_external_hit(target: Node) -> void:
	if target is Enemy and target.last_reaction != "":
		_add_resonance(int(SkillRules.data()["resonance"]["per_reaction"]))
		var refund := SkillRules.passive_total(GameState.data["player"], "reaction_mana")
		if refund > 0.0 and class_id == "MAGE":
			_gain(refund)


func _add_resonance(n: int) -> void:
	var r: Dictionary = SkillRules.data()["resonance"]
	resonance = mini(resonance + n, int(r["max"]))
	_resonance_timer = float(r["decay_sec"])


func _enemies_in(center: Vector2, half: Vector2) -> Array:
	var out: Array = []
	for e in get_tree().get_nodes_in_group("enemies"):
		if e is Enemy and e.state != "dead":
			var p: Vector2 = e.global_position + Vector2(0, -e.body_size.y / 2.0)
			if absf(p.x - center.x) <= half.x and absf(p.y - center.y) <= half.y:
				out.append(e)
	return out


func _gain(amount: float) -> void:
	if amount > 0.0 and class_id == "WARRIOR":
		amount *= 1.0 + float(stats["resource_eff"]) / 100.0
	resource = clampf(resource + amount, 0.0, resource_max)
	resource_changed.emit(resource, resource_max)


func _cost(base_cost: float) -> float:
	if class_id == "MAGE":
		return base_cost * (1.0 - float(stats["resource_eff"]) / 100.0)
	return base_cost


# --- Skills ---------------------------------------------------------------------

func equipped_actives() -> Array:
	return GameState.data["player"].get("loadout", [])


func _skills(delta: float, inp: Dictionary) -> void:
	var loadout := equipped_actives()
	for i in SKILL_KEYS.size():
		if i >= loadout.size():
			continue
		var id: String = loadout[i]
		var s := SkillRules.skill(id)
		var key: String = SKILL_KEYS[i]
		if s.has("charge"):
			if inp[key]:
				_skill_charge[id] = 0.0
			elif inp[key + "_held"] and _skill_charge.has(id):
				_skill_charge[id] += delta
			elif _skill_charge.has(id):
				var held: float = _skill_charge[id]
				_skill_charge.erase(id)
				try_skill(id, held >= float(s["charge"]["time"]))
		elif inp[key]:
			try_skill(id, false)
	if inp["ultimate"]:
		var u := SkillRules.equipped_ultimate(GameState.data["player"])
		if u != "":
			try_skill(u, false)


## Executes a skill if conditions hold. Returns "" or a refusal reason.
func try_skill(id: String, charged: bool) -> String:
	var s := SkillRules.skill(id)
	var reason := ""
	if s.is_empty() or s["class"] != class_id:
		reason = "not_available"
	elif not (equipped_actives().has(id) or SkillRules.equipped_ultimate(GameState.data["player"]) == id):
		reason = "not_equipped"
	elif float(cooldowns.get(id, 0.0)) > 0.0:
		reason = "cooldown"
	elif _skill_busy > 0.0 or _phase != "" or blocking:
		reason = "busy"
	elif s.get("requires", "") == "parry" and _since_parry > float(s["window"]):
		reason = "needs_parry"
	elif s.get("requires", "") == "dodge" and _since_dodge > float(s["window"]):
		reason = "needs_dodge"
	elif s.has("requires_resonance") and resonance < int(s["requires_resonance"]):
		reason = "needs_resonance"
	var raw_cost: float = float(s.get("charge", {}).get("cost", s.get("cost", 0))) if charged else float(s.get("cost", 0))
	var cost := _cost(raw_cost)
	if reason == "" and resource < cost:
		reason = "no_resource"
	if reason != "":
		skill_refused.emit(id, reason)
		Audio.play("skill_refused")
		return reason
	resource -= cost
	resource_changed.emit(resource, resource_max)
	cooldowns[id] = float(s["cooldown"])
	if s.get("element", "") != "":
		if _last_element != "" and _last_element != s["element"]:
			_add_resonance(int(SkillRules.data()["resonance"]["per_alternate_element"]))
		_last_element = s["element"]
	skill_used.emit(id)
	Audio.skill(id, String(s["kind"]), String(s.get("element", "")), charged)
	_cast(s, charged)
	var anim := String(SKILL_ANIMS.get(String(s["kind"]), ""))
	if anim == "cast" and charged:
		anim = "cast_charged"
	player.act(anim, _skill_busy, id)
	return ""


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec, false, true).timeout


func _cast(s: Dictionary, charged: bool) -> void:
	var f := float(player.facing)
	var origin := player.global_position + Vector2(0, -26)
	var elem := String(s.get("element", ""))
	match String(s["kind"]):
		"dash_strike":
			_skill_busy = 0.18
			player.dash(float(s["dash"]) / 0.15, 0.15)
			var dmg := physical_damage(float(s["damage"]))
			for e in _enemies_in(origin + Vector2(f * float(s["dash"]) / 2.0, 0), Vector2(float(s["dash"]) / 2.0 + 24, 30)):
				_deliver(e, Hit.make(dmg, player, Vector2(120 * f, -60)))
		"heavy_strike", "counter":
			_skill_busy = float(s.get("windup", 0.1)) + 0.2
			await _wait(float(s.get("windup", 0.1)))
			for e in _enemies_in(player.global_position + Vector2(f * 34, -26), Vector2(30, 24)):
				_deliver(e, Hit.make(physical_damage(float(s["damage"])), player, Vector2(220 * f, -80)))
				if float(s.get("armor_break", 0.0)) > 0.0:
					e.apply_armor_break(float(s["armor_break"]), 5.0)
				if s.get("stagger", false):
					e.on_parried()
		"spin":
			_skill_busy = 0.12 * int(s["hits"])
			for i in int(s["hits"]):
				for e in _enemies_in(player.global_position + Vector2(0, -26), Vector2(float(s["radius"]), float(s["radius"]) * 0.6)):
					_deliver(e, Hit.make(physical_damage(float(s["damage"])), player, Vector2(60 * signf(e.global_position.x - player.global_position.x), -30)))
				await _wait(0.12)
		"multi_strike":
			_skill_busy = 0.15 * int(s["hits"])
			for i in int(s["hits"]):
				var bonus := float(s.get("final_bonus", 0)) if i == int(s["hits"]) - 1 else 0.0
				for e in _enemies_in(player.global_position + Vector2(f * 36, -26), Vector2(32, 24)):
					_deliver(e, Hit.make(physical_damage(float(s["damage"]) + bonus), player, Vector2(80 * f, -30)))
				await _wait(0.15)
		"projectile":
			var dmg := float(s["charge"]["damage"]) if charged and s.has("charge") else float(s["damage"])
			var p := Projectile.new()
			p.setup(Hit.make(spell_damage(dmg), player, Vector2(60 * f, -20), elem), Vector2(float(s["speed"]) * f, 0),
				_element_color(elem), 6.0 if charged else 4.0, ENEMY_HURT_MASK)
			p.pierce = bool(s.get("pierce", false)) or charged
			p.position = player.position + Vector2(18 * f, -30)
			p.landed.connect(func(t: Node, _h: Hit) -> void: _after_external_hit(t))
			player.get_parent().add_child(p)
		"area_ahead":
			_skill_busy = 0.2
			var c := _ahead(origin, f * float(s["distance"]))
			_flash_area(c, Vector2(float(s["radius"]), float(s["radius"])), _element_color(elem))
			await _wait(float(s["delay"]))
			for e in _enemies_in(c, Vector2(float(s["radius"]), float(s["radius"]))):
				_deliver(e, Hit.make(spell_damage(float(s["damage"])), player, Vector2(100 * f, -80), elem))
		"self_ring":
			_skill_busy = 0.2
			_flash_area(origin, Vector2(float(s["radius"]), float(s["radius"]) * 0.6), _element_color(elem))
			for e in _enemies_in(origin, Vector2(float(s["radius"]), float(s["radius"]) * 0.6)):
				_deliver(e, Hit.make(spell_damage(float(s["damage"])), player, Vector2.ZERO, elem))
				e.apply_slow(float(s["slow"]), float(s["slow_sec"]))
		"area_ticks":
			_skill_busy = 0.2
			var c := _ahead(origin, f * float(s["distance"]))
			for i in int(s["ticks"]):
				_flash_area(c, Vector2(float(s["width"]) / 2.0, 30), _element_color(elem))
				for e in _enemies_in(c, Vector2(float(s["width"]) / 2.0, 40)):
					_deliver(e, Hit.make(spell_damage(float(s["damage"])), player, Vector2.ZERO, elem))
				await _wait(float(s["interval"]))
		"chain":
			_skill_busy = 0.2
			var hit_list: Array = []
			var from := player.global_position
			var reach := float(s["range"])
			for j in int(s["jumps"]) + 1:
				var best: Enemy = null
				var best_d := reach
				for e in get_tree().get_nodes_in_group("enemies"):
					if e is Enemy and e.state != "dead" and not hit_list.has(e):
						var d: float = e.global_position.distance_to(from)
						if d <= best_d:
							best_d = d
							best = e
				if best == null:
					break
				hit_list.append(best)
				_deliver(best, Hit.make(spell_damage(float(s["damage"])), player, Vector2.ZERO, elem))
				from = best.global_position
				reach = float(s["jump_range"])
		"starfall":
			_skill_busy = 0.6
			resonance = 0
			var c := _ahead(origin, f * float(s["distance"]))
			for el in s["elements"]:
				_flash_area(c, Vector2(float(s["width"]) / 2.0, 40), _element_color(el))
				for e in _enemies_in(c, Vector2(float(s["width"]) / 2.0, 50)):
					_deliver(e, Hit.make(spell_damage(float(s["damage"])), player, Vector2.ZERO, el))
				await _wait(0.2)


## Where a spell cast `dx` ahead lands: it bursts at the first wall in the
## way instead of appearing on the far side of it.
func _ahead(origin: Vector2, dx: float) -> Vector2:
	var to := origin + Vector2(dx, 0)
	var a := player.get_parent()
	if a is GameArea:
		var lo: Vector2 = a.to_local(origin)
		var p: Vector2 = a.clear_point(lo, lo + Vector2(dx, 0))
		if p != lo + Vector2(dx, 0):
			return a.to_global(p - Vector2(signf(dx) * 12.0, 0))
	return to


func _element_color(e: String) -> Color:
	match e:
		"fire":
			return Color(1.0, 0.5, 0.25)
		"frost":
			return Color(0.6, 0.85, 1.0)
		"lightning":
			return Color(1.0, 0.95, 0.45)
	return Color(0.85, 0.9, 1.0)


## Short-lived area marker so area skills are readable (shape + colour).
func _flash_area(center: Vector2, half: Vector2, col: Color) -> void:
	var poly := Polygon2D.new()
	poly.polygon = PackedVector2Array([Vector2(-half.x, -half.y), Vector2(half.x, -half.y), Vector2(half.x, half.y), Vector2(-half.x, half.y)])
	poly.color = Color(col.r, col.g, col.b, 0.35)
	player.get_parent().add_child(poly)
	poly.global_position = center
	var tw := poly.create_tween()
	tw.tween_property(poly, "modulate:a", 0.0, 0.35)
	tw.tween_callback(poly.queue_free)


# --- Warrior --------------------------------------------------------------

func _warrior(delta: float, block_held: bool) -> void:
	var def := CombatRules.WARRIOR
	_block_cooldown = maxf(_block_cooldown - delta, 0.0)
	if block_held and _phase == "" and _skill_busy <= 0.0 and (blocking or _block_cooldown <= 0.0):
		if not blocking:
			blocking = true
			_block_time = 0.0
			Audio.play("guard_up")
		else:
			_block_time += delta
	elif blocking:
		blocking = false
		_block_time = -1.0
		_block_cooldown = 0.25
	player.speed_scale = 0.35 if blocking else 1.0
	if blocking or _skill_busy > 0.0:
		return
	_combo_window = maxf(_combo_window - delta, 0.0)
	if _phase == "":
		if _attack_buffer > 0.0:
			_attack_buffer = 0.0
			_combo_index = (_combo_index + 1) % 3 if _combo_window > 0.0 else 0
			_queued_next = false
			_enter("windup")
			Audio.play("swing_%d" % (_combo_index + 1))
			_act_swing()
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
				_hitbox.activate(Hit.make(physical_damage(step["damage"]), player, Vector2(step["knockback"] * player.facing, -60)))
				_swing.visible = player.art_dir == ""  # the formal art draws its own slash
				_enter("active")
		"active":
			if _phase_time >= step["active"]:
				_hitbox.deactivate()
				_swing.visible = false
				_enter("recover")
		"recover":
			if _phase_time >= step["recover"]:
				_phase = ""
				_combo_window = def["combo_window"] if _combo_index < 2 else 0.0
				if _queued_next:
					# Input pressed during this swing chains straight into the next.
					_queued_next = false
					_combo_index += 1
					_enter("windup")
					Audio.play("swing_%d" % (_combo_index + 1))
					_act_swing()


## A guard/hurt effect beside Lian, left in the world where it happened.
func _fx(set: String, anim: String, offset: Vector2) -> void:
	ArtSprites.burst(player.get_parent(), set, anim, player.position + offset, player.facing < 0)


## Strip shown for each skill kind (docs/art/Animation_Integration_Spec.md §1).
const SKILL_ANIMS := {"dash_strike": "skill_dash", "heavy_strike": "skill_heavy", "counter": "skill_heavy",
	"spin": "skill_spin", "multi_strike": "skill_multi", "projectile": "cast", "area_ahead": "skill_area",
	"area_ticks": "skill_area", "starfall": "skill_area", "self_ring": "skill_ring", "chain": "skill_chain"}


## The swing strip lasts its whole wind-up + active + recover window.
func _act_swing() -> void:
	var step: Dictionary = CombatRules.WARRIOR["combo"][_combo_index]
	player.act("attack_%d" % (_combo_index + 1), float(step["windup"]) + float(step["active"]) + float(step["recover"]))


func _enter(p: String) -> void:
	_phase = p
	_phase_time = 0.0


func _on_melee_landed(_target: Node, _hit: Hit) -> void:
	_gain(CombatRules.WARRIOR["rage_per_hit"])


# --- Mage -----------------------------------------------------------------

func _mage(delta: float, pressed: bool, held: bool) -> void:
	var def := CombatRules.MAGE
	_bolt_cooldown = maxf(_bolt_cooldown - delta, 0.0)
	if resource < resource_max:
		_gain(def["mana_regen"] * delta)
	if pressed:
		_charge_time = 0.0
	elif held and _charge_time >= 0.0:
		var full: float = def["charged_bolt"]["charge_time"]
		if _charge_time < full and _charge_time + delta >= full:
			Audio.play("charge_full")
		_charge_time += delta
		Audio.set_loop("cast_charge", _charge_time >= 0.15)
	elif not held and _charge_time >= 0.0:
		Audio.set_loop("cast_charge", false)
		var charged: bool = _charge_time >= def["charged_bolt"]["charge_time"] and resource >= _cost(def["charged_bolt"]["mana"])
		_charge_time = -1.0
		if _bolt_cooldown <= 0.0 and _skill_busy <= 0.0:
			_fire(charged)
	player.speed_scale = 0.6 if _charge_time >= def["charged_bolt"]["charge_time"] else 1.0


func charge_ratio() -> float:
	if class_id != "MAGE" or _charge_time < 0.0:
		return 0.0
	return clampf(_charge_time / CombatRules.MAGE["charged_bolt"]["charge_time"], 0.0, 1.0)


## A browser `touchcancel` is folded into a plain release by the compiled
## engine, and a holding mage would fire on that release edge. Drop any
## pending charge without firing it (called from the touch overlay).
func cancel_touch_charge() -> void:
	_charge_time = -1.0
	_skill_charge.clear()
	Audio.set_loop("cast_charge", false)


func _fire(charged: bool) -> void:
	var def: Dictionary = CombatRules.MAGE["charged_bolt" if charged else "bolt"]
	_bolt_cooldown = CombatRules.MAGE["bolt"]["cooldown"]
	if charged:
		_gain(-_cost(float(def["mana"])))
	Audio.play("cast_charged" if charged else "cast_bolt")
	player.act("cast_charged" if charged else "cast")
	var p := Projectile.new()
	p.setup(Hit.make(spell_damage(def["damage"]), player, Vector2(60 * player.facing, -20)), Vector2(def["speed"] * player.facing, 0),
		Color(1.0, 0.85, 0.5) if charged else Color(0.7, 0.85, 1.0), 6.0 if charged else 4.0, ENEMY_HURT_MASK)
	p.pierce = def.get("pierce", false)
	p.position = player.position + Vector2(18 * player.facing, -30)
	player.get_parent().add_child(p)


# --- Taking damage ----------------------------------------------------------

## Returns the damage actually taken (0 when avoided/parried).
func receive_hit(hit: Hit) -> int:
	if player.invulnerable or _hurt_iframes > 0.0 or hp <= 0 or Enemy.held():
		return 0
	var guard := 0.0
	if class_id == "WARRIOR" and blocking and _facing_source(hit):
		if hit.parryable and CombatRules.is_parry(_block_time, CombatRules.WARRIOR["parry_window"]):
			_gain(CombatRules.WARRIOR["rage_per_parry"])
			_since_parry = 0.0
			parried.emit(hit.source)
			Audio.play("parry")
			_fx("guard", "parry_flash", Vector2(18 * player.facing, -34))
			if is_instance_valid(hit.source) and hit.source.has_method("on_parried"):
				hit.source.on_parried()
			return 0
		guard = CombatRules.WARRIOR["guard_reduction"]
	var dmg := CombatRules.damage(hit.damage, defense(), guard)
	hp = maxi(hp - dmg, 0)
	_hurt_iframes = HURT_IFRAMES
	player.velocity += hit.knockback * (0.3 if guard > 0.0 else 1.0)
	hp_changed.emit(hp, max_hp)
	hurt.emit(dmg, guard > 0.0)
	Audio.play("death" if hp == 0 else ("block" if guard > 0.0 else "hurt"))
	if hp == 0:
		_fx("defeat", "fall_light", Vector2(0, -24))
	elif guard > 0.0:
		_fx("guard", "block_hit", Vector2(16 * player.facing, -32))
	else:
		_fx("defeat", "hurt_flash", Vector2(0, -32))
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
