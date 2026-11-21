class_name AreaStructure
extends Node2D
## A built piece of an area drawn from its data ("structures" in the area
## JSON): the trestle over the town's mine head, the mine portal at the bottom
## of the dig, the east village gate and the sealed fence on the tower road.
## Pure scenery: collision stays in the tile map, use stays with interactables.

const WOOD := Color("5a4232")
const WOOD_DARK := Color("3b2b22")
const WOOD_LIGHT := Color("7a5a40")
const ROPE := Color("8a7a5c")
const STONE := Color("4a4f58")
const VOID := Color("0d1016")
const LAMP := Color(1.0, 0.78, 0.45)
const BOARD := Color("6b5238")
const INK := Color("efe3c8")

var kind := ""
var spec: Dictionary = {}
var tile := 32


func setup(st: Dictionary, tile_size: int) -> void:
	spec = st
	kind = String(st["kind"])
	tile = tile_size
	name = "Struct_" + kind
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	match kind:
		"trestle":
			z_index = -3  # behind the ground tiles: posts vanish into the dig walls
		_:
			z_index = -2
	if kind == "tower_fence" and not GameState.state_changed.is_connected(_on_state):
		GameState.state_changed.connect(_on_state)
	if kind in ["mine_portal", "village_gate", "tower_fence"]:
		_add_lamp_glow()


func _exit_tree() -> void:
	if GameState.state_changed.is_connected(_on_state):
		GameState.state_changed.disconnect(_on_state)


func _on_state(_e: Variant = null) -> void:
	queue_redraw()


func _gx() -> float:
	return float(spec.get("tile_x", 0)) * tile + tile / 2.0


func _gy() -> float:
	return float(spec.get("row", 14)) * tile


func _add_lamp_glow() -> void:
	var l := PointLight2D.new()
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in 64:
		for x in 64:
			var d := Vector2(x - 32, y - 32).length() / 32.0
			img.set_pixel(x, y, Color(1, 1, 1, clampf(1.0 - d, 0.0, 1.0) * clampf(1.0 - d, 0.0, 1.0)))
	l.texture = ImageTexture.create_from_image(img)
	l.color = LAMP
	l.energy = 0.8
	l.texture_scale = 2.4
	l.position = _lamp_pos()
	add_child(l)


func _lamp_pos() -> Vector2:
	match kind:
		"mine_portal":
			return Vector2(_gx() + 44, _gy() - 84)
		"village_gate":
			return Vector2(_gx() - 46, _gy() - 98)
	return Vector2(_gx() - 30, _gy() - 70)


func _draw() -> void:
	match kind:
		"trestle":
			_draw_trestle()
		"mine_portal":
			_draw_mine_portal()
		"village_gate":
			_draw_village_gate()
		"tower_fence":
			_draw_tower_fence()


func _label(text: String, center: Vector2, size: int = 12, col: Color = INK) -> void:
	var font: Font = UiTheme.font if UiTheme.font != null else ThemeDB.fallback_font
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	draw_string(font, center + Vector2(-w / 2.0, size * 0.35), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)


func _board(center: Vector2, text: String, min_w: float = 56.0) -> void:
	var font: Font = UiTheme.font if UiTheme.font != null else ThemeDB.fallback_font
	var w := maxf(min_w, font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 14.0)
	var r := Rect2(center - Vector2(w / 2.0, 10), Vector2(w, 20))
	draw_rect(r.grow(2), WOOD_DARK)
	draw_rect(r, BOARD)
	draw_rect(Rect2(r.position, Vector2(w, 3)), WOOD_LIGHT)
	_label(text, center)


func _lantern(at: Vector2) -> void:
	draw_line(at + Vector2(0, -14), at + Vector2(0, -6), ROPE, 1.0)
	draw_rect(Rect2(at + Vector2(-5, -6), Vector2(10, 12)), WOOD_DARK)
	draw_rect(Rect2(at + Vector2(-3, -4), Vector2(6, 8)), LAMP)


## Back trestle over the dig: a deck at street level, railing, and posts that
## run down into the walls (drawn behind the tiles).
func _draw_trestle() -> void:
	var x0 := float(spec["from"]) * tile
	var x1 := float(spec["to"] + 1) * tile
	var y := float(spec["row"]) * tile
	var shade := Color(0.72, 0.72, 0.78)  # it stands further back than the street
	for x in range(int(x0), int(x1) + 1, 3 * tile):
		draw_rect(Rect2(Vector2(x - 3, y), Vector2(6, 6 * tile)), WOOD_DARK * shade)
		draw_line(Vector2(x, y + 8), Vector2(x + 3 * tile, y + 3 * tile), WOOD_DARK * shade, 3.0)
	draw_rect(Rect2(Vector2(x0, y - 6), Vector2(x1 - x0, 8)), WOOD * shade)
	draw_rect(Rect2(Vector2(x0, y - 6), Vector2(x1 - x0, 2)), WOOD_LIGHT * shade)
	for x in range(int(x0), int(x1) + 1, tile):
		draw_rect(Rect2(Vector2(x - 1, y - 26), Vector2(3, 20)), WOOD_DARK * shade)
	draw_line(Vector2(x0, y - 24), Vector2(x1, y - 24), WOOD * shade, 2.0)


## The mine mouth in the back wall of the dig: a timbered portal over a dark
## tunnel, braces, a lantern and the board.
func _draw_mine_portal() -> void:
	var cx := _gx()
	var gy := _gy()
	var hw := 40.0
	var h := 96.0
	# rough stone face around the mouth
	draw_rect(Rect2(Vector2(cx - hw - 26, gy - h - 22), Vector2(2 * hw + 52, h + 22)), STONE)
	for i in 9:
		var rx := cx - hw - 20 + float((i * 37) % int(2 * hw + 36))
		var ry := gy - h - 16 + float((i * 23) % int(h))
		draw_rect(Rect2(Vector2(rx, ry), Vector2(10, 6)), STONE.lightened(0.08))
	# tunnel: darker toward the back
	draw_rect(Rect2(Vector2(cx - hw, gy - h), Vector2(2 * hw, h)), VOID)
	draw_rect(Rect2(Vector2(cx - hw + 10, gy - h + 12), Vector2(2 * hw - 20, h - 12)), Color("06080c"))
	# rails into the dark
	draw_line(Vector2(cx - 16, gy - 2), Vector2(cx - 8, gy - 40), Color("6c6a66"), 2.0)
	draw_line(Vector2(cx + 16, gy - 2), Vector2(cx + 8, gy - 40), Color("6c6a66"), 2.0)
	for i in 4:
		var t := float(i) / 4.0
		var yy := gy - 4 - t * 34
		var half := 18.0 - t * 9.0
		draw_line(Vector2(cx - half, yy), Vector2(cx + half, yy), WOOD_DARK, 2.0)
	# timbers
	draw_rect(Rect2(Vector2(cx - hw - 10, gy - h - 6), Vector2(12, h + 6)), WOOD)
	draw_rect(Rect2(Vector2(cx + hw - 2, gy - h - 6), Vector2(12, h + 6)), WOOD)
	draw_rect(Rect2(Vector2(cx - hw - 18, gy - h - 18), Vector2(2 * hw + 36, 14)), WOOD)
	draw_rect(Rect2(Vector2(cx - hw - 18, gy - h - 18), Vector2(2 * hw + 36, 3)), WOOD_LIGHT)
	draw_line(Vector2(cx - hw + 2, gy - h + 18), Vector2(cx - hw + 20, gy - h), WOOD_DARK, 4.0)
	draw_line(Vector2(cx + hw - 2, gy - h + 18), Vector2(cx + hw - 20, gy - h), WOOD_DARK, 4.0)
	_lantern(Vector2(cx + 44, gy - 80))
	_board(Vector2(cx, gy - h - 34), tr("STRUCT_MINE_PORTAL"), 72.0)


## The east village gate: two posts, a roofed beam, a hanging lantern and the
## board pointing on to the forest.
func _draw_village_gate() -> void:
	var cx := _gx()
	var gy := _gy()
	var half := 52.0
	var h := 118.0
	for sx in [-1.0, 1.0]:
		var px: float = cx + sx * half
		draw_rect(Rect2(Vector2(px - 6, gy - h), Vector2(12, h)), WOOD)
		draw_rect(Rect2(Vector2(px - 6, gy - h), Vector2(3, h)), WOOD_LIGHT)
		draw_rect(Rect2(Vector2(px - 9, gy - 10), Vector2(18, 10)), STONE)
	draw_rect(Rect2(Vector2(cx - half - 18, gy - h - 4), Vector2(2 * half + 36, 12)), WOOD)
	draw_colored_polygon(PackedVector2Array([Vector2(cx - half - 26, gy - h - 4), Vector2(cx + half + 26, gy - h - 4),
		Vector2(cx + half + 12, gy - h - 22), Vector2(cx - half - 12, gy - h - 22)]), Color("3c4552"))
	draw_line(Vector2(cx - half - 26, gy - h - 4), Vector2(cx + half + 26, gy - h - 4), Color("596579"), 2.0)
	draw_line(Vector2(cx - 22, gy - h + 8), Vector2(cx - 22, gy - h + 22), ROPE, 1.0)
	draw_line(Vector2(cx + 22, gy - h + 8), Vector2(cx + 22, gy - h + 22), ROPE, 1.0)
	_board(Vector2(cx, gy - h + 32), tr("STRUCT_EAST_GATE"), 80.0)
	_lantern(Vector2(cx - 46, gy - h + 20))


## The tower road fence at the forest's end. Closed (crossed planks, a seal
## notice) until the tower is opened to Lian; then the gate stands open.
func _draw_tower_fence() -> void:
	var cx := _gx()
	var gy := _gy()
	var open := GameState.has_flag("TOWER_ACCESS_READY")
	for i in range(-3, 4):
		if open and absi(i) <= 1:
			continue
		var px := cx + i * 18.0
		draw_rect(Rect2(Vector2(px - 3, gy - 62), Vector2(6, 62)), WOOD)
		draw_colored_polygon(PackedVector2Array([Vector2(px - 3, gy - 62), Vector2(px + 3, gy - 62), Vector2(px, gy - 70)]), WOOD)
	draw_line(Vector2(cx - 60, gy - 44), Vector2(cx + 60, gy - 44), WOOD_DARK, 4.0)
	draw_line(Vector2(cx - 60, gy - 20), Vector2(cx + 60, gy - 20), WOOD_DARK, 4.0)
	if open:
		draw_rect(Rect2(Vector2(cx + 30, gy - 58), Vector2(8, 56)), WOOD_LIGHT)  # the gate leaf, swung aside
	else:
		draw_line(Vector2(cx - 26, gy - 58), Vector2(cx + 26, gy - 6), WOOD_LIGHT, 5.0)
		draw_line(Vector2(cx + 26, gy - 58), Vector2(cx - 26, gy - 6), WOOD_LIGHT, 5.0)
		draw_rect(Rect2(Vector2(cx - 8, gy - 40), Vector2(16, 12)), Color("c9b98e"))
		draw_rect(Rect2(Vector2(cx - 3, gy - 37), Vector2(6, 6)), Color("9a2f2a"))  # the town's red seal
	_board(Vector2(cx, gy - 86), tr("STRUCT_TOWER_ROAD"), 72.0)
	_lantern(Vector2(cx - 30, gy - 58))
