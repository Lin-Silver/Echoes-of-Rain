class_name Enemy
extends CharacterBody2D
## Base enemy with a deterministic state machine:
## idle/patrol -> telegraph (readable warning) -> attack -> recover
## (punish window) ; parry -> stagger. AI never decides combat numbers.
## Subclasses override the constants via configure().

signal defeated(enemy: Enemy)
signal damaged(amount: int, element_reaction: String)

const PLAYER_HURT_MASK := 4
## The world's dialogue box (set by the world). While it is open, a
## conversation or story scene, enemies stand still and Lian takes no hits: an
## AI reply can take half a minute, and in R24 browser play a wolf killed Lian
## while she typed to Ling, who follows her into fights. Read live, so a scene
## that just closed never blocks the next frame's blow.
static var talk_box: Node = null


static func held() -> bool:
	return is_instance_valid(talk_box) and bool(talk_box.get("active"))

var enemy_id := "ENEMY"
var max_hp := 40
var hp := 40
var defense := 0.0
var contact_damage := 0.0
var attack_damage := 12.0
var aggro_range := 220.0
var attack_range := 150.0
var telegraph_time := 0.45
var attack_time := 0.35
var recover_time := 0.6
var stagger_time := 0.9
var move_speed := 60.0
var lunge_speed := 360.0
var patrol_half_width := 64.0
## Hit reaction (R24): a blow that lands while it walks or chases stops it
## for flinch_time (0 = super armour: never flinches). During a wind-up it
## only breaks once `poise` damage has landed in that wind-up (0 = never).
var flinch_time := 0.2
var poise := 0.0
var _poise_taken := 0.0
var immortal := false
var aura := ""
var aura_time := 0.0
var body_size := Vector2(36, 28)
var color := Color(0.55, 0.6, 0.7)

var loot_table := ""
var spawn_id := ""
var last_reaction := ""
var _slow_mult := 1.0
var _slow_time := 0.0
var _armor_break := 0.0
var _armor_break_time := 0.0

var state := "idle"
var target: Node2D = null
var facing := -1
var _t := 0.0
var _home_x := 0.0
var _hitbox: Hitbox
var _body: Polygon2D
var _warn: Polygon2D


func configure() -> void:
	pass  # Subclasses set stats here.


func _ready() -> void:
	add_to_group("enemies")
	configure()
	hp = max_hp
	_home_x = position.x
	collision_layer = 0
	collision_mask = 1
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = body_size
	shape.shape = rect
	shape.position = Vector2(0, -body_size.y / 2.0)
	add_child(shape)
	var hurt := Area2D.new()
	hurt.collision_layer = 8
	hurt.collision_mask = 0
	hurt.monitoring = false
	var hshape := CollisionShape2D.new()
	var hrect := RectangleShape2D.new()
	hrect.size = body_size
	hshape.shape = hrect
	hshape.position = Vector2(0, -body_size.y / 2.0)
	hurt.add_child(hshape)
	add_child(hurt)
	_hitbox = Hitbox.new()
	_hitbox.setup(Vector2(body_size.x + 12, body_size.y), Vector2(0, -body_size.y / 2.0), PLAYER_HURT_MASK)
	add_child(_hitbox)
	_body = Polygon2D.new()
	_body.polygon = _shape_points()
	_body.color = color
	add_child(_body)
	# Formal art (game/assets/art/sprites/<id>) replaces the placeholder shape.
	_art = ArtSprites.sprite(art_dir())
	if _art != null:
		_art.name = "Art"
		add_child(_art)
		_body.visible = false
		_update_art()
	# Telegraph marker: always shown before an attack, independent of colour.
	_warn = Polygon2D.new()
	_warn.polygon = PackedVector2Array([Vector2(-5, -body_size.y - 22), Vector2(5, -body_size.y - 22), Vector2(0, -body_size.y - 10)])
	_warn.color = Color(1.0, 0.35, 0.25)
	_warn.visible = false
	add_child(_warn)


## --- Formal art -------------------------------------------------------------
var _art: AnimatedSprite2D
var _hurt_t := 0.0
## Strip for a hit while not attacking ("guard" for a blocked front hit).
var art_hurt := "hurt"


func art_dir() -> String:
	return ArtSprites.ROOT + "/sprites/" + enemy_id.to_lower()


## The art's facing (strips face right); most enemies face where they move.
func art_facing() -> int:
	return facing


## Maps a generic strip name to this enemy's own (wolf "pounce", ...).
func art_name(want: String) -> String:
	return want


func art_anim() -> String:
	var want := "idle"
	match state:
		"dead":
			want = "death"
		"telegraph":
			want = "telegraph"
		"attack":
			want = "attack"
		"recover":
			want = "recover"
		"stagger":
			want = "stagger"
		"hurt":
			want = art_hurt
		"chase":
			want = "run"
		_:
			want = "walk" if absf(velocity.x) > 5.0 else "idle"
	if _hurt_t > 0.0 and state in ["idle", "chase", "recover", "stagger", "hurt"]:
		want = art_hurt
	return _art_pick(art_name(want))


## The first strip this set has: the wanted one, then a close substitute.
func _art_pick(want: String) -> String:
	var sf := _art.sprite_frames
	var subs := {"run": "walk", "walk": "idle", "stagger": "hurt", "recover": "idle", "guard": "hurt", "hurt": "idle"}
	var a := want
	for i in 4:
		if sf.has_animation(a):
			return a
		a = String(subs.get(a, "idle"))
	return String(sf.get_animation_names()[0])


func _update_art() -> void:
	if _art == null:
		return
	_art.flip_h = art_facing() < 0
	var a := art_anim()
	if _art.animation != a:
		_art.play(a)


func _process(delta: float) -> void:
	_hurt_t = maxf(_hurt_t - delta, 0.0)
	_update_art()
	_update_aura_fx()


## Hit spark by material (a projectile shows its own impact), the reaction
## burst, and the dissolve when the enemy dies. Effects live in the area, so
## they outlast an enemy that fades away.
func _hit_fx(hit: Hit, reaction: String, dmg: int) -> void:
	var parent := get_parent()
	var at := position + Vector2(0, -body_size.y * 0.55)
	var size := clampf(maxf(body_size.x, body_size.y) / 48.0, 0.8, 2.5)
	if reaction != "":
		ArtSprites.burst(parent, "elements", reaction, at, false, clampf(size, 0.8, 1.4))
	if not hit.has_meta("projectile"):
		var mat := String(Audio.ENEMY_MATERIAL.get(enemy_id, "hit_flesh"))
		var kind := "metal" if mat == "hit_metal" else ("stone" if mat == "hit_stone" or mat == "hit_crystal" else ("heavy" if dmg >= 20 else "normal"))
		ArtSprites.burst(parent, "hit_sparks", kind, at, hit.knockback.x < 0.0)
	if hp == 0 and not immortal:
		ArtSprites.burst(parent, "defeat", "enemy_dissolve", at, false, size)


## The element clinging to the enemy (fire, frost, lightning) as a loop.
var _aura_fx: AnimatedSprite2D
var _aura_shown := ""


func _update_aura_fx() -> void:
	var want := aura if aura != "" and state != "dead" else ""
	if want == _aura_shown:
		return
	_aura_shown = want
	if is_instance_valid(_aura_fx):
		_aura_fx.queue_free()
	_aura_fx = null
	if want != "":
		_aura_fx = ArtSprites.burst(self, "elements", want + "_aura", Vector2(0, -body_size.y / 2.0), false,
			clampf(maxf(body_size.x, body_size.y) / 80.0, 0.5, 1.6), 3)


func _shape_points() -> PackedVector2Array:
	var w := body_size.x / 2.0
	var h := body_size.y
	return PackedVector2Array([Vector2(-w, 0), Vector2(-w, -h * 0.7), Vector2(-w * 0.4, -h), Vector2(w, -h * 0.8), Vector2(w, 0)])


func _physics_process(delta: float) -> void:
	if held():
		return
	_t += delta * _slow_mult
	_slow_time -= delta
	if _slow_time <= 0.0:
		_slow_mult = 1.0
	_armor_break_time -= delta
	if _armor_break_time <= 0.0:
		_armor_break = 0.0
	if aura != "":
		aura_time -= delta
		if aura_time <= 0.0:
			aura = ""
	velocity.y = minf(velocity.y + 1600.0 * delta, 900.0)
	match state:
		"idle":
			_patrol(delta)
			if _target_in(aggro_range):
				_set_state("chase")
		"chase":
			if not _target_in(aggro_range * 1.4):
				_set_state("idle")
			else:
				var dx := target.global_position.x - global_position.x
				facing = int(signf(dx)) if dx != 0.0 else facing
				if absf(dx) <= attack_range:
					velocity.x = 0.0
					_set_state("telegraph")
				else:
					velocity.x = move_speed * 1.6 * facing
		"telegraph":
			velocity.x = move_toward(velocity.x, 0.0, 1200.0 * delta)
			_warn.visible = true
			_body.position.y = 3.0
			if _t >= telegraph_time:
				_warn.visible = false
				_body.position.y = 0.0
				_start_attack()
				_set_state("attack")
		"attack":
			if _t >= attack_time:
				_hitbox.deactivate()
				velocity.x = 0.0
				_set_state("recover")
		"recover":
			velocity.x = move_toward(velocity.x, 0.0, 1600.0 * delta)
			if _t >= recover_time:
				_set_state("chase")
		"hurt":
			velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
			if _t >= flinch_time:
				_set_state("chase")
		"stagger":
			_hitbox.deactivate()
			_warn.visible = false
			velocity.x = move_toward(velocity.x, 0.0, 1600.0 * delta)
			_body.modulate = Color(0.6, 0.8, 1.0)
			if _t >= stagger_time:
				_body.modulate = Color.WHITE
				_set_state("chase")
		"dead":
			velocity.x = 0.0
	_body.scale.x = float(facing) * -1.0 if facing != 0 else 1.0
	velocity.x *= _slow_mult
	move_and_slide()
	velocity.x /= _slow_mult


func _start_attack() -> void:
	velocity.x = lunge_speed * facing
	velocity.y = -180.0
	_hitbox.activate(Hit.make(attack_damage, self, Vector2(200 * facing, -120)))


func _patrol(_delta: float) -> void:
	if patrol_half_width <= 0.0 or move_speed <= 0.0:
		velocity.x = 0.0
		return
	if position.x > _home_x + patrol_half_width:
		facing = -1
	elif position.x < _home_x - patrol_half_width:
		facing = 1
	velocity.x = move_speed * facing


func _target_in(r: float) -> bool:
	return is_instance_valid(target) and target.global_position.distance_to(global_position) <= r


func _set_state(s: String) -> void:
	state = s
	_t = 0.0
	if s == "telegraph":
		_poise_taken = 0.0
	Audio.enemy_state(self, s)


func receive_hit(hit: Hit) -> int:
	if state == "dead":
		return 0
	var mult := 1.0
	var reaction := ""
	last_reaction = ""
	if hit.element != "":
		var r := CombatRules.apply_element(aura, hit.element)
		aura = r["aura"]
		aura_time = CombatRules.AURA_DURATION
		mult = r["mult"]
		reaction = String(r["reaction"].get("id", ""))
	last_reaction = reaction
	var dmg := CombatRules.damage(hit.damage * mult, defense * (1.0 - _armor_break))
	if not immortal:
		hp = maxi(hp - dmg, 0)
	velocity += hit.knockback * 0.5
	damaged.emit(dmg, reaction)
	Audio.enemy_hit(self, hit.element, reaction)
	_hurt_t = 0.2
	_hit_fx(hit, reaction, dmg)
	_flash()
	if hp == 0 and not immortal:
		_set_state("dead")
		_hitbox.deactivate()
		defeated.emit(self)
		var tw := create_tween()
		tw.tween_property(self, "modulate:a", 0.0, 0.4)
		tw.tween_callback(queue_free)
	elif dmg > 0 and can_flinch(hit):
		if state in ["idle", "chase"]:
			_flinch()
		elif state == "telegraph" and poise > 0.0:
			_poise_taken += dmg
			if _poise_taken >= poise:
				_flinch()
	return dmg


## Whether this blow can make it flinch (armoured fronts refuse it).
func can_flinch(_hit: Hit) -> bool:
	return flinch_time > 0.0


func _flinch() -> void:
	_hitbox.deactivate()
	_warn.visible = false
	_body.position.y = 0.0
	_set_state("hurt")


func apply_slow(amount: float, seconds: float) -> void:
	_slow_mult = clampf(1.0 - amount, 0.2, 1.0)
	_slow_time = seconds


func apply_armor_break(ratio: float, seconds: float) -> void:
	_armor_break = clampf(ratio, 0.0, 1.0)
	_armor_break_time = seconds


## Called by the player's perfect parry.
func on_parried() -> void:
	if state != "dead":
		_set_state("stagger")
		velocity.x = -160.0 * facing


func _flash() -> void:
	var tw := create_tween()
	_body.color = Color.WHITE
	tw.tween_property(_body, "color", color, 0.12)
	if _art != null:
		_art.modulate = Color(2.2, 2.2, 2.2)
		tw.parallel().tween_property(_art, "modulate", Color.WHITE, 0.12)
