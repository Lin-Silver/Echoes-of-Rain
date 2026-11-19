class_name RockfallHazard
extends Node2D
## Periodic falling rocks: a dust marker and shadow warn for `warn` seconds,
## then a short damage column. Fixed rhythm (period), never random.

var period := 3.2
var warn := 0.8
var damage := 8.0
var _t := 0.0
var _hitbox: Hitbox
var _marker: Polygon2D
var _active := false


func setup(def: Dictionary, x: float, ground_y: float) -> void:
	period = float(def.get("period", 3.2))
	warn = float(def.get("warn", 0.8))
	damage = float(def.get("damage", 8))
	position = Vector2(x, ground_y)
	_hitbox = Hitbox.new()
	_hitbox.setup(Vector2(40, 140), Vector2(0, -70), 4)
	add_child(_hitbox)
	_marker = Polygon2D.new()
	_marker.polygon = PackedVector2Array([Vector2(-22, 0), Vector2(22, 0), Vector2(16, -4), Vector2(-16, -4)])
	_marker.color = Color(0.1, 0.08, 0.06, 0.7)
	_marker.visible = false
	add_child(_marker)


func _physics_process(delta: float) -> void:
	_t += delta
	var phase := fmod(_t, period)
	var warn_start := period - warn - 0.25
	var warned := phase >= warn_start and phase < period - 0.25
	if warned and not _marker.visible:
		Audio.play("rockfall_warn", global_position)
	_marker.visible = warned
	var hit_now := phase >= period - 0.25
	if hit_now and not _active:
		_active = true
		Audio.play("rockfall_hit", global_position)
		_hitbox.activate(Hit.make(damage, self, Vector2(0, -60)))
	elif not hit_now and _active:
		_active = false
		_hitbox.deactivate()
