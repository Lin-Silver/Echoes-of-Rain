class_name Hitbox
extends Area2D
## Short-lived attack volume. Each target is hit at most once per activation.
## Layers: 4 = player hurtbox, 8 = enemy hurtbox.

signal landed(target: Node, hit: Hit)

var hit_template: Hit
var _already := {}
var active := false


func setup(size: Vector2, offset: Vector2, target_mask: int) -> void:
	collision_layer = 0
	collision_mask = target_mask
	monitorable = false
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = size
	shape.shape = rect
	shape.position = offset
	add_child(shape)
	monitoring = false


func activate(hit: Hit) -> void:
	hit_template = hit
	_already.clear()
	active = true
	monitoring = true


func deactivate() -> void:
	active = false
	monitoring = false


func _physics_process(_delta: float) -> void:
	if not active:
		return
	for a in get_overlapping_areas():
		var owner_node := a.get_parent()
		if _already.has(owner_node) or owner_node == hit_template.source:
			continue
		if owner_node.has_method("receive_hit"):
			_already[owner_node] = true
			owner_node.receive_hit(hit_template.copy())
			landed.emit(owner_node, hit_template)
