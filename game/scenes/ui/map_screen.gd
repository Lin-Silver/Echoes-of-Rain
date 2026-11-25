class_name MapScreen
extends CanvasLayer
## Explored-area map (M). GDD #30 / §2: the map records terrain, entrances,
## checkpoints and travel nodes the player has actually SEEN; an unseen hidden
## route is never shown in advance. Drawn from each area's own tile map.
## Opening it pauses the game; M or Esc closes it, Left/Right (A/D) or the
## area tabs switch between areas already visited.

signal closed

## Seen terrain is stored per area as chunk indices (CHUNK x CHUNK tiles),
## row-major over the area's chunk grid: world.explored[area_id] = [int, ...].
const CHUNK := 4
## Areas in the order the tabs list them (the dream is not a place on the map).
const AREA_ORDER := ["town", "forest", "mine", "archive", "tower", "tower_inner", "tower_core"]
## Doors that are interactables rather than exits: handler -> area behind them.
const DOOR_TARGETS := {"tower_road": "tower", "tower_hatch": "tower_inner", "c24_core_door": "tower_core"}
const GROUND_ROW := 14  # GameArea.GROUND_ROW

const COL_FOG := Color(0.55, 0.62, 0.72, 0.06)  # unexplored: a faint tint, no terrain
const COL_AIR := Color(0.09, 0.12, 0.17, 1.0)
const COL_ROCK := Color(0.27, 0.32, 0.38, 1.0)
const COL_SURFACE := Color(0.62, 0.68, 0.72, 1.0)
const COL_PLANK := Color(0.72, 0.56, 0.34, 1.0)
const COL_EXIT := Color("7fc8a9")
const COL_CHECK := Color("e0b05a")
const COL_TRAVEL := Color("8fb4ff")
const COL_NPC := Color("e8e4d8")
const COL_PLAYER := Color("ff6b5a")

var area_id := ""          ## area being shown
var current_area := ""     ## where Lian is
var player_pos := Vector2.INF  ## her position in px (current area only)
var player_facing := 1
var npc_pos := {}          ## npc_id -> px position of bodies in the current area
## R23: where the guide points in the current area (px), and the area the
## objective itself is in (starred in the route graph).
var objective_pos := Vector2.INF
var objective_area := ""

var _areas: Array = []
var _canvas: Control
var _overlay: Control
var _t := 0.0
var _title: Label
var _tabs: Control
var _legend: Label

static var _defs := {}


## --- Exploration record (called by the world while playing) -----------------

static func area_def(id: String) -> Dictionary:
	if not _defs.has(id):
		var path := "res://data/world/areas/%s.json" % id
		_defs[id] = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else {}
	return _defs[id]


static func grid_size(def: Dictionary) -> Vector2i:
	var rows: Array = def.get("map", [])
	return Vector2i(String(rows[0]).length(), rows.size()) if not rows.is_empty() else Vector2i.ZERO


## Marks every chunk inside `view_px` (the camera's view, in area pixels) as
## seen. Returns true if anything new was recorded.
static func record_view(id: String, view_px: Rect2) -> bool:
	if not AREA_ORDER.has(id):
		return false
	var def := area_def(id)
	var g := grid_size(def)
	if g == Vector2i.ZERO:
		return false
	var tile := float(def.get("tile_size", 32))
	var cw := ceili(g.x / float(CHUNK))
	var ch := ceili(g.y / float(CHUNK))
	var c0 := Vector2i(clampi(floori(view_px.position.x / tile / CHUNK), 0, cw - 1), clampi(floori(view_px.position.y / tile / CHUNK), 0, ch - 1))
	var c1 := Vector2i(clampi(floori(view_px.end.x / tile / CHUNK), 0, cw - 1), clampi(floori(view_px.end.y / tile / CHUNK), 0, ch - 1))
	var all: Dictionary = GameState.data["world"]["explored"]
	if not all.has(id):
		all[id] = []
	var seen: Array = all[id]
	var added := false
	for cy in range(c0.y, c1.y + 1):
		for cx in range(c0.x, c1.x + 1):
			var idx := cy * cw + cx
			if not seen.has(idx):
				seen.append(idx)
				added = true
	return added


static func explored_set(id: String) -> Dictionary:
	var out := {}
	for i in GameState.data["world"]["explored"].get(id, []):
		out[int(i)] = true
	return out


static func is_seen(seen: Dictionary, def: Dictionary, tile_pos: Vector2i) -> bool:
	var cw := ceili(grid_size(def).x / float(CHUNK))
	return seen.has(int(tile_pos.y / CHUNK) * cw + int(tile_pos.x / CHUNK))


## The area's rows with the conditional tiles that are in effect (e.g. the
## repaired forest bridge), as GameArea builds them.
static func area_rows(def: Dictionary) -> Array:
	var rows: Array = def.get("map", []).duplicate()
	for ct in def.get("conditional_tiles", []):
		if GameState.has_flag(String(ct["flag"])):
			var r: String = rows[int(ct["row"])]
			for x in range(int(ct["from"]), int(ct["to"]) + 1):
				r[x] = String(ct["char"])
			rows[int(ct["row"])] = r
	return rows


## Walkable row under a column (GameArea.ground_y_at, in tiles).
static func ground_row_at(def: Dictionary, rows: Array, col: int) -> int:
	col = clampi(col, 0, String(rows[0]).length() - 1)
	var gr := int(def.get("ground_row", GROUND_ROW))
	for r in rows.size():
		var c: String = String(rows[r])[col]
		var open_above: bool = r == 0 or String(rows[r - 1])[col] != "#"
		if r == 0 and c == "#":
			continue
		if open_above and (c == "#" or (c == "=" and r >= gr)):
			return r
	return rows.size() - 1


## Marker list for an area: {kind, tile: Vector2i, label}. Only fixed places
## from the area data and the registry; what is shown is filtered by `seen`.
static func markers(id: String) -> Array:
	var def := area_def(id)
	var rows := area_rows(def)
	var out: Array = []
	var w: Dictionary = GameState.data["world"]
	var at := func(tx: int, ty: Variant) -> Vector2i:
		return Vector2i(tx, int(ty) if ty != null else ground_row_at(def, rows, tx) - 1)
	for e in def.get("exits", []):
		out.append({"kind": "exit", "tile": at.call(int(e["tile_x"]), e.get("tile_y")), "label": _area_name(String(e.get("target_area", "")))})
	for i in def.get("interactables", []):
		var h := String(i.get("handler", ""))
		if DOOR_TARGETS.has(h):
			out.append({"kind": "exit", "tile": at.call(int(i["tile_x"]), i.get("tile_y")), "label": _area_name(DOOR_TARGETS[h])})
	var reg := WorldRegistry.data()
	for cp_id in reg.get("checkpoints", {}).keys():
		var cp: Dictionary = reg["checkpoints"][cp_id]
		if cp["area"] == id:
			out.append({"kind": "checkpoint", "tile": at.call(int(cp["tile_x"]), null), "label": "", "active": w["activated_respawn"].has(cp_id)})
	for ft_id in reg.get("travel_nodes", {}).keys():
		var ft: Dictionary = reg["travel_nodes"][ft_id]
		if ft["area"] == id:
			out.append({"kind": "travel", "tile": at.call(int(ft["tile_x"]), null), "label": tr_key(String(ft["name_key"])), "active": w["activated_fast_travel"].has(ft_id)})
	return out


static func tr_key(k: String) -> String:
	return TranslationServer.translate(k)


static func _area_name(id: String) -> String:
	return tr_key(String(WorldRegistry.data().get("areas", {}).get(id, {}).get("name_key", id)))


## Areas with anything seen, in tab order.
static func visited_areas() -> Array:
	var all: Dictionary = GameState.data["world"]["explored"]
	return AREA_ORDER.filter(func(a: String) -> bool: return not all.get(a, []).is_empty())


## --- Screen -------------------------------------------------------------------

func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	_areas = visited_areas()
	if area_id == "" or not _areas.has(area_id):
		area_id = current_area if _areas.has(current_area) else (_areas[0] if not _areas.is_empty() else current_area)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var panel := PanelContainer.new()
	panel.name = "MapPanel"
	panel.theme = UiTheme.theme
	var art := ArtSprites.nine("menus/map")
	if art == null:
		art = ArtSprites.nine("menus/journal")
	if art != null:
		panel.add_theme_stylebox_override("panel", art)
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.offset_left = 40
	panel.offset_right = -40
	panel.offset_top = 24
	panel.offset_bottom = -24
	add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	panel.add_child(v)
	_title = Label.new()
	_title.name = "Title"
	_title.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_title.add_theme_font_size_override("font_size", 24)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_title)
	# R23: the area tabs are the route graph itself (how the places connect).
	_tabs = Control.new()
	_tabs.name = "Routes"
	_tabs.custom_minimum_size = Vector2(0, 62)
	_tabs.draw.connect(_draw_routes)
	_tabs.resized.connect(_place_route_buttons)
	v.add_child(_tabs)
	for a in _areas:
		var b := Button.new()
		b.name = "Tab_" + a
		b.text = _area_name(a)
		b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", 13)
		b.pressed.connect(func() -> void: show_area(a))
		_tabs.add_child(b)
	_canvas = Control.new()
	_canvas.name = "Canvas"
	_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_canvas.custom_minimum_size = Vector2(0, 290)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_map)
	_canvas.clip_contents = true
	v.add_child(_canvas)
	_overlay = Control.new()
	_overlay.name = "Overlay"
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.draw.connect(_draw_markers)
	_canvas.add_child(_overlay)
	_legend = Label.new()
	_legend.name = "Legend"
	_legend.text = "MAP_LEGEND"
	_legend.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_legend.add_theme_color_override("font_color", UiTheme.COLOR_DIM)
	v.add_child(_legend)
	if OS.has_feature("web") and DisplayServer.is_touchscreen_available():
		# Web touch device: no keyboard — a visible Back button takes the
		# place of the key hint.
		var back := Button.new()
		back.name = "Back"
		back.text = tr("MENU_BACK")
		back.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		back.focus_mode = Control.FOCUS_NONE
		back.custom_minimum_size = Vector2(0, 42)
		back.pressed.connect(close)
		v.add_child(back)
	else:
		var hint := Label.new()
		hint.text = "MAP_HINT"
		hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hint.add_theme_color_override("font_color", UiTheme.COLOR_DIM)
		v.add_child(hint)
	show_area(area_id)


func show_area(id: String) -> void:
	area_id = id
	var here := " · %s" % tr("MAP_YOU_ARE_HERE") if id == current_area else ""
	_title.text = (_area_name(id) + here) if _areas.has(id) else tr("MAP_NOTHING_YET")
	for b in _tabs.get_children():
		(b as Button).modulate = UiTheme.COLOR_ACCENT if b.name == "Tab_" + id else Color.WHITE
	_canvas.queue_redraw()
	_overlay.queue_redraw()
	_tabs.queue_redraw()


func _process(delta: float) -> void:
	_t += delta
	if _overlay != null:
		_overlay.queue_redraw()


## --- Route graph (the tabs) -----------------------------------------------------

## Where each area sits in the graph: [fraction of the width, row].
const GRAPH := {"town": [0.2, 0], "forest": [0.42, 0], "tower": [0.62, 0], "tower_inner": [0.79, 0], "tower_core": [0.94, 0],
	"archive": [0.1, 1], "mine": [0.3, 1]}
const GRAPH_EDGES := [["town", "forest"], ["forest", "tower"], ["tower", "tower_inner"], ["tower_inner", "tower_core"],
	["town", "archive"], ["town", "mine"]]


func _route_center(a: String) -> Vector2:
	var g: Array = GRAPH.get(a, [0.5, 0])
	return Vector2(float(g[0]) * _tabs.size.x, 15.0 + float(g[1]) * 32.0)


func _place_route_buttons() -> void:
	for b in _tabs.get_children():
		var a := String(b.name).trim_prefix("Tab_")
		(b as Button).reset_size()
		(b as Button).position = _route_center(a) - (b as Button).size / 2.0


func _draw_routes() -> void:
	_place_route_buttons()
	for e in GRAPH_EDGES:
		if not (_areas.has(e[0]) and _areas.has(e[1])):
			continue
		var p0 := _route_center(e[0])
		var p1 := _route_center(e[1])
		_tabs.draw_line(p0, p1, Color(UiTheme.COLOR_BORDER, 0.9), 2.0)
		for i in range(1, 4):
			_tabs.draw_circle(p0.lerp(p1, i / 4.0), 1.6, UiTheme.COLOR_DIM)
	if objective_area != "" and _areas.has(objective_area):
		var b: Button = _tabs.get_node_or_null("Tab_" + objective_area)
		if b != null:
			_star(_tabs, b.position + Vector2(b.size.x - 2, 2), 6.0, COL_GOAL)


func cycle(step: int) -> void:
	if _areas.is_empty():
		return
	var i := _areas.find(area_id)
	show_area(_areas[posmod(i + step, _areas.size())])


func close() -> void:
	closed.emit()


func _input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.is_echo():
		return
	if event.is_action_pressed("map") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		close()
	elif event.is_action_pressed("move_left") or event.is_action_pressed("ui_left"):
		get_viewport().set_input_as_handled()
		cycle(-1)
	elif event.is_action_pressed("move_right") or event.is_action_pressed("ui_right"):
		get_viewport().set_input_as_handled()
		cycle(1)


## Fit the whole area into the canvas at a whole-pixel scale per tile.
func _layout(def: Dictionary) -> Dictionary:
	var g := grid_size(def)
	var box := _canvas.size
	var s := maxi(2, floori(minf(box.x / maxf(g.x, 1), box.y / maxf(g.y, 1))))
	var origin := ((box - Vector2(g.x * s, g.y * s)) / 2.0).floor()
	return {"s": s, "o": origin}


## Terrain colours per area (surface, rock) so each place reads as itself.
const PALETTES := {"town": [Color("b8a888"), Color("4a4a52")], "forest": [Color("7fb08a"), Color("3d4a40")],
	"mine": [Color("b08a6a"), Color("4a3e38")], "archive": [Color("a89a80"), Color("443e3a")],
	"tower": [Color("9aa6c0"), Color("3e4452")], "tower_inner": [Color("9aa6c0"), Color("3a3f4c")],
	"tower_core": [Color("a0b4d8"), Color("363c4c")]}
const COL_GOAL := Color("f2c66b")


func _draw_map() -> void:
	if not _areas.has(area_id):
		return
	var def := area_def(area_id)
	var rows := area_rows(def)
	var seen := explored_set(area_id)
	var lay := _layout(def)
	var s: int = lay["s"]
	var o: Vector2 = lay["o"]
	var g := grid_size(def)
	var pal: Array = PALETTES.get(area_id, [COL_SURFACE, COL_ROCK])
	var full := Rect2(o, Vector2(g.x * s, g.y * s))
	# frame: a dark mat, a fine border and brass corners
	_canvas.draw_rect(full.grow(6), Color(0.03, 0.04, 0.06, 0.9))
	_canvas.draw_rect(full.grow(3), UiTheme.COLOR_BORDER, false, 1.0)
	for c in [full.position, Vector2(full.end.x, full.position.y), full.end, Vector2(full.position.x, full.end.y)]:
		_canvas.draw_rect(Rect2(c - Vector2(4, 4), Vector2(8, 8)), UiTheme.COLOR_ACCENT, false, 1.5)
	# unexplored: dim with fine hatching
	_canvas.draw_rect(full, COL_FOG)
	for k in range(0, int(full.size.x + full.size.y), 10):
		var a := full.position + Vector2(minf(k, full.size.x), maxf(0.0, k - full.size.x))
		var b := full.position + Vector2(maxf(0.0, k - full.size.y), minf(k, full.size.y))
		_canvas.draw_line(a, b, Color(1, 1, 1, 0.025), 1.0)
	var depth := {}  # rows below the nearest surface, per column (for rock shading)
	for r in g.y:
		var row: String = rows[r]
		var sky := COL_AIR.lerp(Color(0.16, 0.2, 0.27), clampf(1.0 - float(r) / g.y, 0.0, 1.0) * 0.6)
		for c in g.x:
			var ch := row[c]
			depth[c] = int(depth.get(c, -1)) + 1 if ch == "#" else -1
			if not is_seen(seen, def, Vector2i(c, r)):
				continue
			var rect := Rect2(o + Vector2(c * s, r * s), Vector2(s, s))
			match ch:
				"#":
					var d := int(depth[c])
					_canvas.draw_rect(rect, Color(pal[1]).darkened(clampf(d * 0.06, 0.0, 0.45)))
					if d == 0:
						_canvas.draw_rect(Rect2(rect.position, Vector2(s, maxf(1.0, s / 3.0))), pal[0])
				"=":
					_canvas.draw_rect(rect, sky)
					_canvas.draw_rect(Rect2(rect.position, Vector2(s, maxf(1.0, s / 3.0))), COL_PLANK)
				_:
					_canvas.draw_rect(rect, sky)


## Markers, people, Lian and the objective: redrawn every frame (they pulse).
func _draw_markers() -> void:
	if not _areas.has(area_id):
		return
	var def := area_def(area_id)
	var seen := explored_set(area_id)
	var lay := _layout(def)
	var s: int = lay["s"]
	var o: Vector2 = lay["o"]
	var font: Font = UiTheme.font if UiTheme.font != null else ThemeDB.fallback_font
	_placed.clear()
	var tile := float(def.get("tile_size", 32))
	var show_markers := bool(Settings.get_value("map_markers", true))
	if show_markers:
		for m in markers(area_id):
			var t: Vector2i = m["tile"]
			if not is_seen(seen, def, t):
				continue  # never reveal a place before it has been seen
			var p := o + Vector2(t.x * s + s / 2.0, t.y * s + s / 2.0)
			match String(m["kind"]):
				"exit":
					_door(p)
					_label(font, p + Vector2(0, s + 16), String(m["label"]), COL_EXIT, 1)  # below the ground line
				"checkpoint":
					if m["active"]:
						_overlay.draw_circle(p, 6.0, Color(COL_CHECK, 0.25))
						_overlay.draw_circle(p, 3.5, COL_CHECK)
					_overlay.draw_arc(p, 4.5, 0, TAU, 14, COL_CHECK, 1.5)
				"travel":
					var d := PackedVector2Array([p + Vector2(0, -7), p + Vector2(6, 0), p + Vector2(0, 7), p + Vector2(-6, 0)])
					if m["active"]:
						_overlay.draw_circle(p, 9.0, Color(COL_TRAVEL, 0.18 + 0.08 * sin(_t * 3.0)))
						_overlay.draw_colored_polygon(d, COL_TRAVEL)
					d.append(d[0])
					_overlay.draw_polyline(d, COL_TRAVEL.lightened(0.3), 1.5)
		if area_id == current_area:
			for npc_id in npc_pos.keys():
				var np: Vector2 = npc_pos[npc_id]
				var nt := Vector2i(int(np.x / tile), maxi(0, int(np.y / tile) - 1))
				if not is_seen(seen, def, nt):
					continue
				var q := o + np / tile * s + Vector2(0, -s - 4)
				_badge(font, q, String(npc_id))
				var nm := tr(WorldRegistry.npc(npc_id).get("name_key", npc_id))
				if nm.length() > 1:  # a one-character name is already on the badge
					_label(font, q + Vector2(0, -11), nm, Npc.color_of(npc_id).lightened(0.2))
			if objective_pos != Vector2.INF:
				var gp := o + objective_pos / tile * s + Vector2(0, -s * 2.0)
				_star(_overlay, gp, 7.0 + 1.5 * sin(_t * 4.0), COL_GOAL)
	if area_id == current_area and player_pos != Vector2.INF:
		var pp := o + player_pos / tile * s + Vector2(0, -s)
		var f := float(player_facing)
		var arrow := PackedVector2Array([pp + Vector2(7 * f, 0), pp + Vector2(-5 * f, -6), pp + Vector2(-2 * f, 0), pp + Vector2(-5 * f, 6)])
		_overlay.draw_circle(pp, 9.0 + 2.0 * sin(_t * 4.0), Color(COL_PLAYER, 0.18))
		_overlay.draw_colored_polygon(arrow, COL_PLAYER)
		arrow.append(arrow[0])
		_overlay.draw_polyline(arrow, Color(1, 0.9, 0.85), 1.0)


## A way out: a small arched door.
func _door(p: Vector2) -> void:
	var r := Rect2(p - Vector2(5, 5), Vector2(10, 11))
	_overlay.draw_rect(r, Color(COL_EXIT, 0.25))
	_overlay.draw_arc(p + Vector2(0, -5), 5.0, PI, TAU, 10, COL_EXIT, 2.0)
	_overlay.draw_line(r.position, r.position + Vector2(0, 11), COL_EXIT, 2.0)
	_overlay.draw_line(r.position + Vector2(10, 0), r.position + Vector2(10, 11), COL_EXIT, 2.0)


## A person: a disc in their colour with the first character of their name.
func _badge(font: Font, at: Vector2, npc_id: String) -> void:
	var col := Npc.color_of(npc_id)
	_overlay.draw_circle(at, 7.5, Color(0, 0, 0, 0.8))
	_overlay.draw_circle(at, 6.5, col)
	var ch := tr(WorldRegistry.npc(npc_id).get("name_key", npc_id)).substr(0, 1)
	var w := font.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
	_overlay.draw_string(font, at + Vector2(-w / 2.0, 4), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.1, 0.08, 0.06))


func _star(ci: CanvasItem, at: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var rr := r if i % 2 == 0 else r * 0.45
		pts.append(at + Vector2.from_angle(-PI / 2.0 + i * PI / 5.0) * rr)
	ci.draw_circle(at, r * 1.6, Color(col, 0.18))
	ci.draw_colored_polygon(pts, col)
	pts.append(pts[0])
	ci.draw_polyline(pts, Color(0.2, 0.14, 0.05), 1.0)


var _placed: Array[Rect2] = []


## A centred name at `at` (baseline). If it would cover a label already drawn,
## it moves a line further in `dir` (-1 up, 1 down) until it is clear.
func _label(font: Font, at: Vector2, text: String, col: Color, dir: int = -1) -> void:
	if text == "" or font == null:
		return
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
	var pos := at + Vector2(-w / 2.0, 0)
	pos.x = clampf(pos.x, 2.0, _overlay.size.x - w - 2.0)
	for i in 4:
		var r := Rect2(pos + Vector2(-2, -12), Vector2(w + 4, 14))
		if not _placed.any(func(q: Rect2) -> bool: return q.intersects(r)):
			break
		pos.y += 14.0 * dir
	_placed.append(Rect2(pos + Vector2(-2, -12), Vector2(w + 4, 14)))
	_overlay.draw_string_outline(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 3, Color(0, 0, 0, 0.9))
	_overlay.draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, col)
