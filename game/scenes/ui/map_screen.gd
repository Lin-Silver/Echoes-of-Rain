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
var npc_pos := {}          ## npc_id -> px position of bodies in the current area

var _areas: Array = []
var _canvas: Control
var _title: Label
var _tabs: HBoxContainer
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
	_tabs = HBoxContainer.new()
	_tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	_tabs.add_theme_constant_override("separation", 6)
	v.add_child(_tabs)
	for a in _areas:
		var b := Button.new()
		b.name = "Tab_" + a
		b.text = _area_name(a)
		b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(func() -> void: show_area(a))
		_tabs.add_child(b)
	_canvas = Control.new()
	_canvas.name = "Canvas"
	_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_canvas.custom_minimum_size = Vector2(0, 300)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_map)
	v.add_child(_canvas)
	_legend = Label.new()
	_legend.name = "Legend"
	_legend.text = "MAP_LEGEND"
	_legend.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_legend.add_theme_color_override("font_color", UiTheme.COLOR_DIM)
	v.add_child(_legend)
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
	_canvas.draw_rect(Rect2(o - Vector2(2, 2), Vector2(g.x * s, g.y * s) + Vector2(4, 4)), UiTheme.COLOR_BORDER, false, 1.0)
	_canvas.draw_rect(Rect2(o, Vector2(g.x * s, g.y * s)), COL_FOG)
	for r in g.y:
		var row: String = rows[r]
		for c in g.x:
			if not is_seen(seen, def, Vector2i(c, r)):
				continue
			var rect := Rect2(o + Vector2(c * s, r * s), Vector2(s, s))
			match row[c]:
				"#":
					var surface: bool = r > 0 and String(rows[r - 1])[c] != "#"
					_canvas.draw_rect(rect, COL_ROCK)
					if surface:
						_canvas.draw_rect(Rect2(rect.position, Vector2(s, maxf(1.0, s / 4.0))), COL_SURFACE)
				"=":
					_canvas.draw_rect(rect, COL_AIR)
					_canvas.draw_rect(Rect2(rect.position, Vector2(s, maxf(1.0, s / 3.0))), COL_PLANK)
				_:
					_canvas.draw_rect(rect, COL_AIR)
	var font: Font = UiTheme.font if UiTheme.font != null else ThemeDB.fallback_font
	_placed.clear()
	var show_markers := bool(Settings.get_value("map_markers", true))
	if show_markers:
		for m in markers(area_id):
			var t: Vector2i = m["tile"]
			if not is_seen(seen, def, t):
				continue  # never reveal a place before it has been seen
			var p := o + Vector2(t.x * s + s / 2.0, t.y * s + s / 2.0)
			match String(m["kind"]):
				"exit":
					_canvas.draw_rect(Rect2(p - Vector2(4, 6), Vector2(8, 12)), COL_EXIT, false, 2.0)
					_label(font, p + Vector2(0, s + 16), String(m["label"]), COL_EXIT, 1)  # below the ground line
				"checkpoint":
					if m["active"]:
						_canvas.draw_circle(p, 4.0, COL_CHECK)
					_canvas.draw_arc(p, 4.0, 0, TAU, 12, COL_CHECK, 1.5)
				"travel":
					var d := PackedVector2Array([p + Vector2(0, -6), p + Vector2(5, 0), p + Vector2(0, 6), p + Vector2(-5, 0)])
					if m["active"]:
						_canvas.draw_colored_polygon(d, COL_TRAVEL)
					d.append(d[0])
					_canvas.draw_polyline(d, COL_TRAVEL, 1.5)
		if area_id == current_area:
			var tile := float(def.get("tile_size", 32))
			for npc_id in npc_pos.keys():
				var np: Vector2 = npc_pos[npc_id]
				var nt := Vector2i(int(np.x / tile), maxi(0, int(np.y / tile) - 1))
				if not is_seen(seen, def, nt):
					continue
				var q := o + np / tile * s + Vector2(0, -s)
				_canvas.draw_circle(q, 3.0, COL_NPC)
				_label(font, q + Vector2(0, -8), tr(WorldRegistry.npc(npc_id).get("name_key", npc_id)), COL_NPC)
	if area_id == current_area and player_pos != Vector2.INF:
		var tile := float(def.get("tile_size", 32))
		var pp := o + player_pos / tile * s + Vector2(0, -s)
		_canvas.draw_colored_polygon(PackedVector2Array([pp + Vector2(0, -7), pp + Vector2(5, 3), pp + Vector2(-5, 3)]), COL_PLAYER)


var _placed: Array[Rect2] = []


## A centred name at `at` (baseline). If it would cover a label already drawn,
## it moves a line further in `dir` (-1 up, 1 down) until it is clear.
func _label(font: Font, at: Vector2, text: String, col: Color, dir: int = -1) -> void:
	if text == "" or font == null:
		return
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
	var pos := at + Vector2(-w / 2.0, 0)
	pos.x = clampf(pos.x, 2.0, _canvas.size.x - w - 2.0)
	for i in 4:
		var r := Rect2(pos + Vector2(-2, -12), Vector2(w + 4, 14))
		if not _placed.any(func(q: Rect2) -> bool: return q.intersects(r)):
			break
		pos.y += 14.0 * dir
	_placed.append(Rect2(pos + Vector2(-2, -12), Vector2(w + 4, 14)))
	_canvas.draw_string_outline(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 3, Color(0, 0, 0, 0.9))
	_canvas.draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, col)
