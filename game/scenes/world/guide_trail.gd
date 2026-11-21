class_name GuideTrail
extends Node2D
## R23 quest guidance in the world: a trail of glowing motes laid on the
## ground from Lian toward the current objective (GuideRules), flowing in its
## direction, and a soft beacon over the target once it is close. Follows the
## quest tracker setting (off: nothing is drawn). Purely visual.

const STEP := 26.0         ## px between motes
const MAX_MOTES := 16
const START := 34.0        ## first mote this far ahead of Lian
const BEACON_RANGE := 520.0
const COL := Color(1.0, 0.86, 0.52)
const COL_SOFT := Color(0.62, 0.86, 1.0)

var area: GameArea
var player: Node2D
## Target in area coordinates, or Vector2.INF for none.
var target := Vector2.INF
## The target is a way on to another area (door, road), not the goal itself.
var via_exit := false
var _t := 0.0


func _ready() -> void:
	z_index = 7  # over the see-through foreground strip (z 6)
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = mat


func _process(delta: float) -> void:
	_t += delta
	visible = bool(Settings.get_value("quest_tracker", true)) and target != Vector2.INF and player != null
	if visible:
		queue_redraw()


## Mote positions on the ground from Lian toward the target (area coords).
func motes() -> Array:
	var out: Array = []
	if target == Vector2.INF or player == null or area == null:
		return out
	var dx := target.x - player.position.x
	var dist := absf(dx)
	if dist < START + 8.0:
		return out
	var dir := signf(dx)
	var n := mini(MAX_MOTES, int((dist - START) / STEP) + 1)
	var last_y := player.position.y
	for i in n:
		var x := player.position.x + dir * (START + i * STEP)
		var gy := area.ground_y_at(x)
		# It follows steps up and down; at a cliff or a wall it stops.
		if absf(gy - last_y) > 2.5 * area.tile:
			break
		last_y = gy
		out.append(Vector2(x, gy - 6.0))
	return out


func _draw() -> void:
	var pts := motes()
	var n := pts.size()
	var c := COL.lerp(COL_SOFT, 0.35 if via_exit else 0.0)
	# a faint ribbon on the ground joins the motes
	for i in range(1, n):
		var edge0 := clampf(minf(i, n - i) / 3.0, 0.0, 1.0)
		draw_line(pts[i - 1] + Vector2(0, 3), pts[i] + Vector2(0, 3), Color(c, 0.16 * edge0), 3.0)
	for i in n:
		var p: Vector2 = pts[i]
		# A pulse runs along the trail toward the target; both ends fade.
		var wave := pow(maxf(0.0, sin(_t * 4.2 - i * 0.55)), 3.0)
		var edge := clampf(minf(i + 1, n - i) / 3.0, 0.0, 1.0)
		var a := (0.45 + 0.55 * wave) * edge
		var bob := sin(_t * 3.0 + i) * 1.5
		var q := p + Vector2(0, bob)
		draw_circle(q, 11.0, Color(c, a * 0.16))
		draw_circle(q, 6.0, Color(c, a * 0.35))
		draw_circle(q, 3.6, Color(c, a))
		draw_circle(q + Vector2(0, -1), 1.6, Color(1, 1, 1, a))
		# a spark drifting up from every third mote
		if i % 3 == (int(_t * 2.0) % 3):
			var k := fmod(_t * 0.9 + i * 0.37, 1.0)
			draw_circle(q + Vector2(sin(i * 1.7) * 4.0, -k * 26.0), 1.6, Color(c, (1.0 - k) * a))
	if target != Vector2.INF and player != null and player.position.distance_to(target) < BEACON_RANGE:
		_beacon(target)


## A soft light column and a ring breathing on the ground at the target.
func _beacon(at: Vector2) -> void:
	var c := COL.lerp(COL_SOFT, 0.35 if via_exit else 0.0)
	var pulse := 0.5 + 0.5 * sin(_t * 3.0)
	for i in 6:
		var h := 18.0 + i * 14.0
		draw_rect(Rect2(at + Vector2(-6 + i, -h - 6), Vector2(12 - 2 * i, h)), Color(c, 0.05 + 0.02 * pulse))
	var r := 12.0 + 6.0 * pulse
	draw_arc(at + Vector2(0, -4), r, 0, TAU, 28, Color(c, 0.55 * (1.0 - pulse * 0.5)), 2.0)
	draw_arc(at + Vector2(0, -4), r * 0.55, 0, TAU, 20, Color(c, 0.35), 1.5)
	var y := -96.0 + sin(_t * 2.4) * 4.0
	var d := PackedVector2Array([at + Vector2(0, y - 7), at + Vector2(5, y), at + Vector2(0, y + 7), at + Vector2(-5, y)])
	draw_colored_polygon(d, Color(c, 0.85))
