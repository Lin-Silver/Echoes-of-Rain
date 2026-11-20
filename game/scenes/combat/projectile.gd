class_name Projectile
extends Area2D
## Spell bolt. Moves in fixed physics steps; stops at walls or after range.

signal landed(target: Node, hit: Hit)

var velocity := Vector2.ZERO
var hit: Hit
var pierce := false
var max_distance := 520.0
var _travelled := 0.0
var _hit_targets := {}


func setup(h: Hit, vel: Vector2, color: Color, radius: float, target_mask: int) -> void:
	hit = h
	velocity = vel
	collision_layer = 0
	collision_mask = target_mask | 1
	monitorable = false
	var shape := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = radius
	shape.shape = c
	add_child(shape)
	# Formal art: vfx/projectiles <kind>_fly, <kind>_impact (basic, charged,
	# fire, fire_charged, lightning); the coloured dot is the fallback.
	var charged := radius >= 6.0
	kind = {"fire": "fire_charged" if charged else "fire", "lightning": "lightning"}.get(h.element, "charged" if charged else "basic")
	# Only Lian's spells use it: an enemy shot (crystal sentinel) must not look like hers.
	_art = h.source is Player
	var fly := ArtSprites.burst(self, "projectiles", kind + "_fly", Vector2.ZERO, vel.x < 0.0, 1.0, 0) if _art else null
	if fly == null:
		var dot := Polygon2D.new()
		var pts := PackedVector2Array()
		for i in 8:
			pts.append(Vector2.from_angle(TAU * i / 8.0) * radius)
		dot.polygon = pts
		dot.color = color
		add_child(dot)
	body_entered.connect(func(_b: Node) -> void: _end())


var kind := "basic"
var _art := false


## Leaves the impact strip where the bolt stopped, then goes away.
func _end() -> void:
	if _art:
		ArtSprites.burst(get_parent(), "projectiles", kind + "_impact", position, velocity.x < 0.0)
	queue_free()


func _physics_process(delta: float) -> void:
	var step := velocity * delta
	position += step
	_travelled += step.length()
	if _travelled > max_distance:
		queue_free()
		return
	for a in get_overlapping_areas():
		var target := a.get_parent()
		if _hit_targets.has(target) or not target.has_method("receive_hit"):
			continue
		_hit_targets[target] = true
		var h := hit.copy()
		h.set_meta("projectile", true)  # the bolt draws its own impact, not a melee spark
		target.receive_hit(h)
		landed.emit(target, hit)
		if not pierce:
			_end()
			return
		if _art:
			ArtSprites.burst(get_parent(), "projectiles", kind + "_impact", position, velocity.x < 0.0)
