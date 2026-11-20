class_name Player
extends CharacterBody2D
## Lian's platforming controller. All timers run in _physics_process (fixed
## 60 Hz), so jump/dodge/i-frame timing is independent of render frame rate.
## Tuning values are GDD §3 starting points, pending real playtest.

signal interact_target_changed(target: Node)

const SHEET := "res://assets/placeholder/placeholder_lian.png"
const FRAME := Vector2i(48, 64)

const RUN_SPEED := 210.0
const GROUND_ACCEL := 1900.0
const GROUND_FRICTION := 2400.0
const AIR_ACCEL := 1300.0
const JUMP_VELOCITY := -600.0
const JUMP_CUT_MULT := 0.45
const GRAVITY := 1600.0
const FALL_GRAVITY_MULT := 1.3
const MAX_FALL_SPEED := 900.0
const COYOTE_TIME := 0.10
const JUMP_BUFFER := 0.12
const DODGE_SPEED := 430.0
const DODGE_TIME := 0.22
const DODGE_IFRAMES := 0.15
const DODGE_COOLDOWN := 0.45

var facing := 1
var control_enabled := true
var invulnerable := false
var interact_target: Node = null
## When set, replaces keyboard input: {dir, jump, jump_held, dodge}.
var input_override: Variant = null
## Movement multiplier set by combat (blocking / charging).
var speed_scale := 1.0
var combat: PlayerCombat

var _coyote := 0.0
var _jump_buffer := 0.0
var _dodge_time := 0.0
var _dodge_cooldown := 0.0
var _iframes := 0.0
var _jumping := false
var _skill_dash_time := 0.0
var _skill_dash_speed := 0.0
var _sprite: AnimatedSprite2D
var _detector: Area2D
var _candidates: Array[Node] = []


func _ready() -> void:
	add_to_group("player")
	collision_layer = 1
	collision_mask = 1
	floor_snap_length = 6.0
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(18, 50)
	shape.shape = rect
	shape.position = Vector2(0, -25)
	add_child(shape)
	_setup_sprite()
	_detector = Area2D.new()
	_detector.collision_layer = 0
	_detector.collision_mask = 2
	var dshape := CollisionShape2D.new()
	var drect := RectangleShape2D.new()
	drect.size = Vector2(64, 60)
	dshape.shape = drect
	dshape.position = Vector2(0, -30)
	_detector.add_child(dshape)
	var hurt := Area2D.new()
	hurt.name = "Hurtbox"
	hurt.collision_layer = 4
	hurt.collision_mask = 0
	hurt.monitoring = false
	var hshape := CollisionShape2D.new()
	var hrect := RectangleShape2D.new()
	hrect.size = Vector2(16, 46)
	hshape.shape = hrect
	hshape.position = Vector2(0, -24)
	hurt.add_child(hshape)
	add_child(hurt)
	combat = PlayerCombat.new()
	combat.name = "Combat"
	add_child(combat)
	combat.setup(self, String(GameState.data["player"]["class_id"]))
	_detector.area_entered.connect(_on_area_entered)
	_detector.area_exited.connect(_on_area_exited)
	add_child(_detector)


func _on_area_entered(a: Area2D) -> void:
	_candidates.append(a)
	_refresh_target()


func _on_area_exited(a: Area2D) -> void:
	_candidates.erase(a)
	_refresh_target()


## Formal art (game/assets/art/sprites/lian_*) when it is there, else the
## placeholder sheet. Before a class is chosen Lian uses the warrior set.
const ART_DIRS := {"WARRIOR": "res://assets/art/sprites/lian_warrior", "MAGE": "res://assets/art/sprites/lian_mage",
	"UNCHOSEN": "res://assets/art/sprites/lian_unarmed"}
## The dream (C00) is a memory: Lian as a child silhouette.
const DREAM_ART := "res://assets/art/sprites/young_lian"
var art_dir := ""
var _act := ""
var _act_until := 0.0
var _land_until := 0.0
var _clock := 0.0


func _setup_sprite() -> void:
	if is_instance_valid(_sprite):
		remove_child(_sprite)
		_sprite.queue_free()
	var cls := String(GameState.data["player"].get("class_id", "UNCHOSEN"))
	art_dir = String(ART_DIRS.get(cls, ART_DIRS["UNCHOSEN"]))
	if String(GameState.data["player"].get("area", "")) == "dream" and ArtSprites.frames(DREAM_ART) != null:
		art_dir = DREAM_ART
	_sprite = ArtSprites.sprite(art_dir)
	if _sprite == null:
		art_dir = ""
		_sprite = AnimatedSprite2D.new()
		_sprite.sprite_frames = _build_frames()
		_sprite.position = Vector2(0, -32)
	_sprite.name = "Sprite"
	add_child(_sprite)
	move_child(_sprite, 0)
	_sprite.play("idle")


## A one-off action (attack, skill, cast, interact) shown over movement for
## `seconds` (default: the strip's own length), with the VFX its manifest
## names (`vfx`, or `vfx_variants[variant]`, a list = waves).
func act(anim: String, seconds: float = 0.0, variant: String = "") -> void:
	if art_dir == "" or not _sprite.sprite_frames.has_animation(anim):
		return
	_act = anim
	_act_until = _clock + maxf(seconds, ArtSprites.duration(art_dir, anim))
	_sprite.stop()
	_sprite.play(anim)
	var def: Dictionary = ArtSprites.manifest(art_dir)["animations"].get(anim, {})
	var src: Variant = def.get("vfx_variants", {}).get(variant, def.get("vfx", ""))
	var paths: Array = src if src is Array else [src]
	for i in paths.size():
		if String(paths[i]) == "":
			continue
		var fx := ArtSprites.vfx(String(paths[i]))
		if fx == null:
			continue
		var gap := float(ArtSprites.manifest(String(paths[i]).get_base_dir()).get("wave_interval_seconds", 0.2))
		fx.flip_h = facing < 0
		fx.z_index = 1
		fx.name = "Vfx_" + anim
		fx.animation_finished.connect(fx.queue_free)
		add_child(fx)
		if i == 0:
			fx.play()
		else:
			fx.visible = false
			get_tree().create_timer(gap * i, false).timeout.connect(func() -> void:
				if is_instance_valid(fx):
					fx.visible = true
					fx.play())


## Which strip the formal art shows now (actions first, then states).
func art_anim() -> String:
	if combat != null and combat.hp <= 0:
		return "death"
	if _act != "" and _clock < _act_until:
		return _act
	_act = ""
	if combat != null and combat.blocking:
		return "block" if combat._block_time < 2.0 / 12.0 else "block_hold"
	var charge := combat.charge_ratio() if combat != null else 0.0
	if charge > 0.0:
		return "charge_hold" if charge >= 1.0 else "charge"
	if combat != null and combat._hurt_iframes > PlayerCombat.HURT_IFRAMES - 0.2:
		return "hurt"
	if _dodge_time > 0.0:
		return "dodge"
	if not is_on_floor():
		return "jump" if velocity.y < 0.0 else "fall"
	if _clock < _land_until:
		return "land"
	return "run" if absf(velocity.x) > 10.0 else "idle"


func _build_frames() -> SpriteFrames:
	var tex: Texture2D = load(SHEET)
	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	var anims := {"idle": [[0, 1], 3.0], "run": [[2, 3, 4, 5], 10.0], "jump": [[6], 1.0], "fall": [[7], 1.0], "dodge": [[8], 1.0]}
	for anim in anims.keys():
		sf.add_animation(anim)
		sf.set_animation_speed(anim, anims[anim][1])
		for i in anims[anim][0]:
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2(i * FRAME.x, 0, FRAME.x, FRAME.y)
			sf.add_frame(anim, at)
	return sf


func _physics_process(delta: float) -> void:
	var dir := 0.0
	var want_jump := false
	var jump_held := false
	var want_dodge := false
	var drop_held := false
	if input_override != null:
		# Scripted input (automated tests / cutscenes). One-shot keys reset.
		dir = float(input_override.get("dir", 0.0))
		drop_held = bool(input_override.get("down", false))
		want_jump = bool(input_override.get("jump", false))
		jump_held = bool(input_override.get("jump_held", false))
		want_dodge = bool(input_override.get("dodge", false))
		input_override["jump"] = false
		input_override["dodge"] = false
	elif not control_enabled:
		if _pressed_edges.get("interact", false):
			_note_interact("control_locked")
		_pressed_edges.clear()
	elif control_enabled:
		dir = Input.get_axis("move_left", "move_right")
		want_jump = _consume("jump")
		drop_held = Input.is_action_pressed("move_down")
		jump_held = Input.is_action_pressed("jump")
		want_dodge = _consume("dodge")
		if _consume("interact"):
			if is_instance_valid(interact_target):
				_note_interact("target")
				act("interact")
				interact_target.call("interact", self)
			else:
				_note_interact("no_target")
	# Down + Jump on a one-way plank drops through it instead of jumping.
	if want_jump and drop_held and is_on_floor() and _on_one_way():
		position.y += 6.0
		velocity.y = 60.0
		want_jump = false
		_coyote = 0.0
	step(delta, dir, want_jump, jump_held, want_dodge)
	# Overlapping interactables: keep the nearest one targeted as we move.
	if _candidates.size() > 1:
		_refresh_target()


## Deterministic simulation step (also driven directly by tests).
func step(delta: float, dir: float, want_jump: bool, jump_held: bool, want_dodge: bool) -> void:
	_clock += delta
	_dodge_cooldown = maxf(_dodge_cooldown - delta, 0.0)
	_iframes = maxf(_iframes - delta, 0.0)
	invulnerable = _iframes > 0.0

	if is_on_floor():
		_coyote = COYOTE_TIME
		_jumping = false
	else:
		_coyote = maxf(_coyote - delta, 0.0)
	_jump_buffer = JUMP_BUFFER if want_jump else maxf(_jump_buffer - delta, 0.0)

	if want_dodge and _dodge_cooldown <= 0.0 and _dodge_time <= 0.0:
		Audio.play("dodge")
		ArtSprites.burst(get_parent(), "movement", "dodge_afterimage", position + Vector2(0, -32), facing < 0)
		_dodge_time = DODGE_TIME
		_iframes = DODGE_IFRAMES
		_dodge_cooldown = DODGE_COOLDOWN
		if dir != 0.0:
			facing = int(signf(dir))

	if _skill_dash_time > 0.0:
		_skill_dash_time -= delta
		velocity.x = _skill_dash_speed * facing
		velocity.y = 0.0
	elif _dodge_time > 0.0:
		_dodge_time -= delta
		velocity.x = DODGE_SPEED * facing
		velocity.y = 0.0
	else:
		var target := dir * RUN_SPEED * speed_scale
		var accel := GROUND_ACCEL if is_on_floor() else AIR_ACCEL
		if dir == 0.0 and is_on_floor():
			accel = GROUND_FRICTION
		velocity.x = move_toward(velocity.x, target, accel * delta)
		if dir != 0.0:
			facing = int(signf(dir))
		var g := GRAVITY * (FALL_GRAVITY_MULT if velocity.y > 0.0 else 1.0)
		velocity.y = minf(velocity.y + g * delta, MAX_FALL_SPEED)
		if _jump_buffer > 0.0 and _coyote > 0.0:
			velocity.y = JUMP_VELOCITY
			Audio.play("jump")
			_jump_buffer = 0.0
			_coyote = 0.0
			_jumping = true
		if _jumping and not jump_held and velocity.y < 0.0:
			velocity.y *= JUMP_CUT_MULT
			_jumping = false

	var fall_speed := velocity.y
	var was_on_floor := is_on_floor()
	move_and_slide()
	_step_sounds(delta, was_on_floor, fall_speed)
	_update_anim()


## Footsteps every STEP_PX of ground run, a landing after a real fall.
const STEP_PX := 38.0
var _step_px := 0.0


func _step_sounds(delta: float, was_on_floor: bool, fall_speed: float) -> void:
	if not is_on_floor():
		_step_px = STEP_PX * 0.6
		return
	if not was_on_floor and fall_speed > 260.0:
		Audio.play("land")
		_land_until = _clock + 0.13
		ArtSprites.burst(get_parent(), "movement", "landing_dust", position + Vector2(0, -14))
		_step_px = 0.0
		return
	if _dodge_time > 0.0 or absf(velocity.x) < 40.0:
		return
	_step_px += absf(velocity.x) * delta
	if _step_px >= STEP_PX:
		_step_px = 0.0
		Audio.footstep()


## Press edges captured from input events and consumed on the next physics
## step, so a tap is never lost when it lands between physics ticks.
const EDGE_ACTIONS := ["jump", "dodge", "interact", "attack", "ultimate", "skill_1", "skill_2", "skill_3"]
var _pressed_edges := {}
## Where the last E press went (read-only diagnostics for the QA snapshot):
## physics frame, outcome (target / no_target / control_locked) and the
## interaction target at that frame.
var last_interact := {}


func _note_interact(outcome: String) -> void:
	last_interact = {"frame": Engine.get_physics_frames(), "outcome": outcome,
		"target": String(interact_target.get_parent().name) + "/" + String(interact_target.name) if is_instance_valid(interact_target) else ""}


func _input(event: InputEvent) -> void:
	if event.is_echo():
		return
	if event is InputEventMouseButton and pointer_shown():
		return  # Alt + click is for the HUD buttons, never an attack (R21)
	for a in EDGE_ACTIONS:
		if event.is_action_pressed(a):
			_pressed_edges[a] = true


## Alt held: the pointer is out for the HUD (R21).
static func pointer_shown() -> bool:
	return Input.is_key_pressed(KEY_ALT)


func _consume(action: String) -> bool:
	var v: bool = _pressed_edges.get(action, false)
	_pressed_edges.erase(action)
	return v


func clear_pressed_edges() -> void:
	_pressed_edges.clear()


## True when standing only on one-way planks ('=') of the current area map.
func _on_one_way() -> bool:
	var a := get_parent()
	if not (a is GameArea):
		return false
	var row := int((position.y + 2.0) / a.tile)
	if row < 0 or row >= a.rows.size():
		return false
	var any_plank := false
	for dx in [-8.0, 8.0]:
		var col := clampi(int((position.x + dx) / a.tile), 0, a.rows[0].length() - 1)
		var c: String = a.rows[row][col]
		if c == "#":
			return false
		if c == "=":
			any_plank = true
	return any_plank


## Skill movement (no i-frames, unlike a dodge).
func dash(speed: float, duration: float) -> void:
	_skill_dash_speed = speed
	_skill_dash_time = duration


func is_dodging() -> bool:
	return _dodge_time > 0.0


## Hurtbox entry point (the hurtbox Area2D's parent is this node).
func receive_hit(hit: Hit) -> int:
	return combat.receive_hit(hit)


## Re-reads the class after the C04 choice (class is locked afterwards).
func refresh_class() -> void:
	combat.class_id = String(GameState.data["player"]["class_id"])
	combat.setup_stats()
	combat.heal_full()
	_setup_sprite()


func _update_anim() -> void:
	if _sprite == null:
		return
	_sprite.flip_h = facing < 0
	if art_dir != "":
		var a := art_anim()
		if not _sprite.sprite_frames.has_animation(a):
			a = "idle"  # a set without that strip (the dream silhouette has only idle)
		if _sprite.animation != a:
			_sprite.play(a)
		return
	var anim := "idle"
	if _dodge_time > 0.0:
		anim = "dodge"
	elif not is_on_floor():
		anim = "jump" if velocity.y < 0.0 else "fall"
	elif absf(velocity.x) > 10.0:
		anim = "run"
	if _sprite.animation != anim:
		_sprite.play(anim)


func _refresh_target() -> void:
	var best: Node = null
	var best_d := INF
	var best_p := -1000
	for c in _candidates:
		if not is_instance_valid(c) or not c.get("enabled"):
			continue
		var pr := int(c.call("priority")) if c.has_method("priority") else 0
		var d := absf((c as Node2D).global_position.x - global_position.x)
		if pr > best_p or (pr == best_p and d < best_d):
			best_p = pr
			best_d = d
			best = c
	if best != interact_target:
		interact_target = best
		interact_target_changed.emit(best)


func refresh_interactions() -> void:
	_candidates = _candidates.filter(func(c: Node) -> bool: return is_instance_valid(c))
	_refresh_target()
