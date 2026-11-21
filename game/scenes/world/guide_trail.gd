class_name GuideTrail
extends Node2D
## R23 quest guidance in the world: a line of glowing motes laid on the ground
## from Lian all the way to the current objective (GuideRules), like a rope:
## the motes stay where they are in the world, the line shortens as she
## approaches and lengthens as she walks away; a pulse flows toward the
## target, and a soft beacon stands over it once it is close. Follows the
## quest tracker setting (off: nothing is drawn). Purely visual.

const STEP := 26.0         ## px between motes (fixed world places)
const START := 20.0        ## a small gap at Lian's feet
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


## The rope: motes on the ground at fixed world places (every STEP px of the
## area, never relative to Lian), on every such place between her and the
## target. Walking toward the target reels it in, walking away pays it out;
## the motes themselves never slide with her.
func motes() -> Array:
	var out: Array = []
	if target == Vector2.INF or player == null or area == null:
		return out
	var x0 := player.position.x
	var x1 := target.x
	var dir := signf(x1 - x0)
	if absf(x1 - x0) < START:
		return out
	# first world slot past a small gap at Lian's feet, last slot before the target
	var a := x0 + dir * START
	var k0 := int(ceil(a / STEP)) if dir > 0 else int(floor(a / STEP))
	var k1 := int(floor(x1 / STEP)) if dir > 0 else int(ceil(x1 / STEP))
	var k := k0
	while (dir > 0 and k <= k1) or (dir < 0 and k >= k1):
		var x := k * STEP
		out.append(Vector2(x, area.ground_y_at(x) - 6.0))
		k += int(dir)
	return out


## Only the part of the rope near the screen is drawn (it can cross a whole area).
const DRAW_RANGE := 640.0


func _draw() -> void:
	var pts := motes()
	var n := pts.size()
	var c := COL.lerp(COL_SOFT, 0.35 if via_exit else 0.0)
	var dir := signf(target.x - player.position.x)
	var px := player.position.x
	# a faint line on the ground joins the motes (not across a cliff)
	for i in range(1, n):
		if absf(pts[i].x - px) > DRAW_RANGE or absf(pts[i].y - pts[i - 1].y) > 2.5 * area.tile:
			continue
		var f0 := clampf(i / 2.0, 0.0, 1.0)
		draw_line(pts[i - 1] + Vector2(0, 3), pts[i] + Vector2(0, 3), Color(c, 0.18 * f0), 3.0)
	for i in n:
		var p: Vector2 = pts[i]
		if absf(p.x - px) > DRAW_RANGE:
			continue
		# A pulse flows along the rope toward the target, anchored to the world
		# (it does not shift as Lian walks); only the end at her feet fades in.
		var wave := pow(maxf(0.0, sin(_t * 4.2 - dir * p.x / STEP * 0.55)), 3.0)
		var a := (0.45 + 0.55 * wave) * clampf((i + 1) / 2.0, 0.0, 1.0)
		var slot := int(round(p.x / STEP))
		var q := p + Vector2(0, sin(_t * 3.0 + slot) * 1.5)
		draw_circle(q, 11.0, Color(c, a * 0.16))
		draw_circle(q, 6.0, Color(c, a * 0.35))
		draw_circle(q, 3.6, Color(c, a))
		draw_circle(q + Vector2(0, -1), 1.6, Color(1, 1, 1, a))
		# a spark drifting up from every third mote
		if posmod(slot, 3) == (int(_t * 2.0) % 3):
			var s := fmod(_t * 0.9 + slot * 0.37, 1.0)
			draw_circle(q + Vector2(sin(slot * 1.7) * 4.0, -s * 26.0), 1.6, Color(c, (1.0 - s) * a))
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
