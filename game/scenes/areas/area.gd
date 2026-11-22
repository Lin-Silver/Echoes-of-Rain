class_name GameArea
extends Node2D
## Builds a playable area from res://data/world/areas/<id>.json:
## ASCII tile map ('#' solid, '=' one-way plank), parallax background, rain,
## warm lamp lights, decor, interactables, story triggers and NPC bodies.

signal trigger_entered(trigger: Dictionary)

const PLACEHOLDER_DIR := "res://assets/placeholder/"
const NPC_SHEETS := {
	"NPC_LING": "placeholder_npc_ling.png",
	"NPC_QI": "placeholder_npc_qi.png",
	"NPC_YAN": "placeholder_npc_yan.png",
	"NPC_GU": "placeholder_npc_gu.png",
	"NPC_CHE": "placeholder_npc_che.png",
}

var def: Dictionary = {}
var tile := 32
var size_px := Vector2.ZERO
var npcs := {}          # npc_id -> Npc
var interactables := {} # id -> Interactable
var enemies: Array[Enemy] = []
var _ground_cache := {}
var _rain: CPUParticles2D
var _tiles: TileMapLayer
var rows: Array = []
const GROUND_ROW := 14


func load_area(area_id: String) -> void:
	var f := FileAccess.open("res://data/world/areas/%s.json" % area_id, FileAccess.READ)
	def = JSON.parse_string(f.get_as_text())
	tile = int(def["tile_size"])
	rows = def["map"].duplicate()
	for ct in def.get("conditional_tiles", []):
		if GameState.has_flag(ct["flag"]):
			_set_row_chars(ct)
	size_px = Vector2(rows[0].length() * tile, rows.size() * tile)
	_build_background()
	_build_tiles(rows)
	_build_tile_art()
	_build_structures()
	_build_decor()
	_build_checkpoint_art()
	_build_triggers()
	if not def.get("no_rain", false):
		_build_rain()
	_build_near_and_fog()
	_build_lift()
	_build_breakables()
	_build_hazards()
	var cm := CanvasModulate.new()
	var pal: Dictionary = def.get("palette", {})
	cm.color = Color(String(pal.get("modulate", "9eadcc")))
	add_child(cm)


func _set_row_chars(ct: Dictionary) -> void:
	var r: String = rows[int(ct["row"])]
	for x in range(int(ct["from"]), int(ct["to"]) + 1):
		r[x] = String(ct["char"])
	rows[int(ct["row"])] = r


## Applies a conditional tile change live (e.g. the repaired bridge).
func apply_conditional(flag: String) -> void:
	for ct in def.get("conditional_tiles", []):
		if ct["flag"] == flag:
			_set_row_chars(ct)
			for x in range(int(ct["from"]), int(ct["to"]) + 1):
				if ct["char"] == ".":  # opened passage
					_tiles.erase_cell(Vector2i(x, int(ct["row"])))
					var below := int(ct["row"]) + 1
					if below < rows.size() and rows[below][x] == "#":  # newly exposed floor: surface tile
						_tiles.set_cell(Vector2i(x, below), 0, Vector2i(0, 0))
				else:
					_tiles.set_cell(Vector2i(x, int(ct["row"])), 0, Vector2i(2 if ct["char"] == "=" else 0, 0))
	_ground_cache.clear()
	paint_tile_art()


func tile_x_pos(tx: float) -> float:
	return tx * tile + tile / 2.0


func anchor_x(anchor: String) -> float:
	return float(def["anchors"].get(anchor, 0)) * tile + tile / 2.0


## World x for an NPC standing at a registry location in this area.
func location_x(npc_id: String, location_id: String) -> float:
	var loc := WorldRegistry.location(location_id)
	return anchor_x(String(loc.get("anchor", ""))) + float(def["npc_offsets"].get(npc_id, 0))


## True when the point is inside a solid ('#') tile. Planks do not count.
func solid_at(p: Vector2) -> bool:
	var r := int(floor(p.y / tile))
	var c := int(floor(p.x / tile))
	if r < 0 or r >= rows.size() or c < 0 or c >= String(rows[0]).length():
		return false
	return String(rows[r])[c] == "#"


## The last point before a wall on the straight line from `from` to `to`
## (`to` itself when nothing solid is in between). Area spells stop there.
func clear_point(from: Vector2, to: Vector2) -> Vector2:
	var steps := maxi(1, int(ceil(from.distance_to(to) / 8.0)))
	var last := from
	for i in range(1, steps + 1):
		var p := from.lerp(to, float(i) / steps)
		if solid_at(p):
			return last
		last = p
	return to


func has_location(location_id: String) -> bool:
	var loc := WorldRegistry.location(location_id)
	return not loc.is_empty() and loc["area"] == def["id"] and def["anchors"].has(loc["anchor"])


## Walkable surface y under x: the first solid tile that has open air above
## it (so cave ceilings are skipped), or a plank at/below the area's ground
## line (creek/bridge). Canopy planks are ignored so NPCs stay on paths.
func ground_y_at(x: float) -> float:
	var col := clampi(int(x / tile), 0, rows[0].length() - 1)
	if _ground_cache.has(col):
		return _ground_cache[col]
	var y := size_px.y
	var ground_row := int(def.get("ground_row", GROUND_ROW))
	for r in rows.size():
		var c: String = rows[r][col]
		var open_above: bool = r == 0 or rows[r - 1][col] != "#"
		if r == 0 and c == "#":
			continue
		if open_above and (c == "#" or (c == "=" and r >= ground_row)):
			y = r * tile
			break
	_ground_cache[col] = y
	return y


## Ground for NPCs walking their errands: like ground_y_at, but over a
## walkway (the town's trestle across the mine head) they stay on its deck.
func npc_ground_y_at(x: float) -> float:
	var col := int(x / tile)
	for w in def.get("npc_walkways", []):
		if col >= int(w["from"]) and col <= int(w["to"]):
			return float(w["row"]) * tile
	return ground_y_at(x)


func spawn_point(spawn_tag: String = "") -> Vector2:
	var tx: float = float(def.get("spawns", {}).get(spawn_tag, def["player_spawn_tile"][0]))
	return Vector2(tile_x_pos(tx), ground_y_at(tile_x_pos(tx)))


func spawn_npcs() -> void:
	for npc_id in def.get("npc_ids", []):
		spawn_npc(npc_id)


## A companion's body at an explicit x (she travels with Lian, not by anchor).
func spawn_npc_at(npc_id: String, x: float) -> Npc:
	if npcs.has(npc_id):
		return npcs[npc_id]
	var n := Npc.new()
	n.name = npc_id
	add_child(n)
	n.setup(npc_id, PLACEHOLDER_DIR + NPC_SHEETS.get(npc_id, "placeholder_npc_townsfolk.png"), self)
	n.position = Vector2(x, npc_ground_y_at(x))
	npcs[npc_id] = n
	return n


## One NPC body at its state location; null if unavailable or elsewhere.
func spawn_npc(npc_id: String) -> Npc:
	if npcs.has(npc_id):
		return npcs[npc_id]
	var st := GameState.npc(npc_id)
	if st.is_empty() or not StateOps.npc_available(GameState.data, npc_id):
		return null
	if not has_location(st["location_id"]):
		return null
	var n := Npc.new()
	n.name = npc_id
	add_child(n)
	n.setup(npc_id, PLACEHOLDER_DIR + NPC_SHEETS.get(npc_id, "placeholder_npc_townsfolk.png"), self)
	var x := location_x(npc_id, st["location_id"])
	n.position = Vector2(x, npc_ground_y_at(x))
	npcs[npc_id] = n
	return n


## --- Diagnostic isolation (Web, opt-in) --------------------------------------
## Only with BOTH ?qa_observe=1 and ?qa_isolate=a,b,... in the page URL (a QA
## rendering bisect): the listed content is not spawned. Keys: phantom,
## wolves, new_enemies, enemies, decor, background, rain. Never active in
## normal play; no game state is changed by it.
static var _qa_iso: Variant = null


static func qa_isolated(what: String) -> bool:
	if _qa_iso == null:
		_qa_iso = []
		if OS.has_feature("web"):
			var q := String(JavaScriptBridge.eval("(function(){const p=new URLSearchParams(location.search);return p.get('qa_observe')==='1'?(p.get('qa_isolate')||''):'';})()", true))
			_qa_iso = Array(q.split(",", false))
	return (_qa_iso as Array).has(what)


const _NEW_FOES := ["MOSS_SHELL", "THORN_VINE", "FOREST_ROOTBINDER"]


func spawn_enemies() -> void:
	for e in def.get("enemies", []):
		var kind := String(e["kind"])
		if qa_isolated("enemies") or (qa_isolated("wolves") and kind == "RAIN_WOLF") or (qa_isolated("new_enemies") and _NEW_FOES.has(kind)):
			continue
		var en := EnemyTypes.create(String(e["kind"]))
		if en == null:
			continue
		if e.has("unless_flag") and GameState.has_flag(e["unless_flag"]):
			en.free()
			continue
		en.spawn_id = String(e.get("id", ""))
		var x := float(e["tile_x"]) * tile + tile / 2.0
		en.position = Vector2(x, float(e["tile_y"]) * tile if e.has("tile_y") else ground_y_at(x))
		add_child(en)
		enemies.append(en)


func _build_background() -> void:
	if qa_isolated("background"):
		return
	# Lowest level first: a higher level's opaque far layer is drawn later and
	# covers where the lower copy reaches up behind it.
	var grounds := background_grounds()
	grounds.sort()
	grounds.reverse()
	for ground in grounds:
		_build_background_at(ground)


## Ground lines the background art stands on: the start level, plus the lower
## level of a two-level area (`ground_row`, the mine). Without the second, the
## mine's lower level had no background at all (R22 fix).
func background_grounds() -> Array:
	var out: Array = [ground_y_at(spawn_point().x)]
	if def.has("ground_row") and not out.has(float(def["ground_row"]) * tile):
		out.append(float(def["ground_row"]) * tile)
	return out


func _build_background_at(ground: float) -> void:
	var pal: Dictionary = def.get("palette", {})
	for layer in [[pal.get("bg_far", "placeholder_bg_far.png"), 0.15], [pal.get("bg_mid", "placeholder_bg_mid.png"), 0.45]]:
		var p := Parallax2D.new()
		p.scroll_scale = Vector2(layer[1], 1.0)
		p.repeat_size = Vector2(960, 0)
		p.repeat_times = 3
		p.z_index = -10
		var s := Sprite2D.new()
		s.texture = load(PLACEHOLDER_DIR + layer[0])
		# Formal art (game/assets/art/backgrounds/<area>_far|_mid.png, 1920x1080
		# at 2x density) replaces the placeholder layer when it is there.
		var art := "res://assets/art/backgrounds/%s_%s.png" % [def["id"], "far" if layer[1] < 0.3 else "mid"]
		s.centered = false
		s.position = Vector2(0, size_px.y - 540)
		if ResourceLoader.exists(art):
			s.texture = load(art)
			s.scale = Vector2(0.5, 0.5)
			s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			# The art's bottom edge is street level (the mid layer's terrace wall).
			s.position.y = ground - 540.0
			if layer[1] < 0.3:
				_haze(p, s)
			else:
				# A busy mid layer is dimmed a little so characters stand out.
				var spread: float = haze_for(s.texture)[2]
				var k := clampf(1.0 - (spread - 24.0) * 0.01, 0.75, 1.0)
				s.modulate = Color(k, k, k * 1.02)
		p.add_child(s)
		add_child(p)


## Busy far layers compete with 48x64 characters and attack warnings, so a
## far layer is blended toward its own average colour in proportion to its
## measured contrast (luminance spread): the calm town far layer (about 13)
## is left alone, the busiest (about 46) gets the most haze.
const HAZE_FROM := 14.0
const HAZE_PER_UNIT := 0.012
const HAZE_MAX := 0.45


static func haze_for(tex: Texture2D) -> Array:
	var img := tex.get_image()
	if img == null:
		return [Color.BLACK, 0.0, 0.0]
	var sum := Color(0, 0, 0, 0)
	var lum: Array = []
	for gy in 12:
		for gx in 16:
			var c := img.get_pixel(int((gx + 0.5) * img.get_width() / 16.0), int((gy + 0.5) * img.get_height() / 12.0))
			sum += c
			lum.append(c.get_luminance() * 255.0)
	var n := float(lum.size())
	var mean := 0.0
	for v in lum:
		mean += v / n
	var var_ := 0.0
	for v in lum:
		var_ += (v - mean) * (v - mean) / n
	var avg := Color(sum.r / n, sum.g / n, sum.b / n, 1.0)
	return [avg, clampf((sqrt(var_) - HAZE_FROM) * HAZE_PER_UNIT, 0.0, HAZE_MAX), sqrt(var_)]


func _haze(p: Parallax2D, s: Sprite2D) -> void:
	var h := haze_for(s.texture)
	if float(h[1]) <= 0.0:
		return
	var veil := ColorRect.new()
	veil.name = "Haze"
	veil.color = Color(h[0], float(h[1]))
	veil.position = s.position
	veil.size = Vector2(960, 540)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(veil)
	p.set_meta("haze", float(h[1]))


## --- Tile art ---------------------------------------------------------------
## The collision layer stays as it was; when tiles/<area>.png exists it is
## hidden and a second, visual-only layer paints the art, picking each cell's
## role (tiles_<area>.json, 22 roles) from its solid neighbours.
var _tile_art: TileMapLayer
## Fill, sides and undersides on their own darker layer, so the walkable
## surface reads first and the repeating fill pattern recedes.
var _tile_fill: TileMapLayer
const FILL_SHADE := Color(0.6, 0.6, 0.66)
## Open cells below the lowest walking line (pits, the gap under a bridge)
## have no background art behind them (it ends at the walking line); a dim
## earth wall stands there instead of the bare clear colour.
var _tile_back: TileMapLayer
const BACK_SHADE := Color(0.27, 0.27, 0.31)
var _tile_roles := {}


func _build_tile_art() -> void:
	var tex_path := ArtSprites.ROOT + "/tiles/%s.png" % def["id"]
	var json_path := ArtSprites.ROOT + "/tiles/tiles_%s.json" % def["id"]
	if not ResourceLoader.exists(tex_path) or not FileAccess.file_exists(json_path):
		return
	var spec: Variant = JSON.parse_string(FileAccess.get_file_as_string(json_path))
	if not spec is Dictionary:
		return
	var src_size := Vector2i(int(spec["source_tile_size"][0]), int(spec["source_tile_size"][1]))
	var ts := TileSet.new()
	ts.tile_size = src_size
	var src := TileSetAtlasSource.new()
	src.texture = load(tex_path)
	src.texture_region_size = src_size
	for t in spec["tiles"]:
		if t["use"] != null:
			src.create_tile(Vector2i(int(t["x"]), int(t["y"])))
			_tile_roles[String(t["use"])] = Vector2i(int(t["x"]), int(t["y"]))
	ts.add_source(src, 0)
	_tile_art = TileMapLayer.new()
	_tile_art.name = "GroundArt"
	_tile_art.tile_set = ts
	_tile_art.scale = Vector2(float(tile) / src_size.x, float(tile) / src_size.y)
	_tile_art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_tile_art.collision_enabled = false
	_tile_art.z_index = _tiles.z_index
	add_child(_tile_art)
	_tile_fill = _tile_art.duplicate()
	_tile_fill.name = "GroundFillArt"
	_tile_fill.modulate = FILL_SHADE
	_tile_fill.material = fill_fade_material()
	add_child(_tile_fill)
	_tile_back = _tile_fill.duplicate()
	_tile_back.name = "PitBackArt"
	_tile_back.modulate = BACK_SHADE
	_tile_back.z_index = -6  # behind decor and the fog band
	add_child(_tile_back)
	_tiles.visible = false
	paint_tile_art()


## The ground fill fades darker toward the top and bottom edges of the
## screen, so the band below the walking line (a third of the view since the
## R24 framing) recedes instead of repeating one pattern edge to edge.
const FILL_FADE_SHADER := """
shader_type canvas_item;
uniform float bottom_from = 0.72;
uniform float top_to = 0.22;
uniform float strength = 0.6;
void fragment() {
	vec4 c = texture(TEXTURE, UV) * COLOR;
	float k = max(smoothstep(bottom_from, 1.0, SCREEN_UV.y), 1.0 - smoothstep(0.0, top_to, SCREEN_UV.y));
	c.rgb *= 1.0 - strength * k;
	COLOR = c;
}
"""
static var _fill_fade: ShaderMaterial


static func fill_fade_material() -> ShaderMaterial:
	if _fill_fade == null:
		var sh := Shader.new()
		sh.code = FILL_FADE_SHADER
		_fill_fade = ShaderMaterial.new()
		_fill_fade.shader = sh
	return _fill_fade


func _solid_at(r: int, c: int) -> bool:
	if r < 0:
		return false
	if r >= rows.size() or c < 0 or c >= String(rows[r]).length():
		return true  # past the map edge counts as more ground (no side walls at borders)
	return String(rows[r])[c] == "#"


## The tile role of one map cell ("" for empty space).
func tile_role(r: int, c: int) -> String:
	var row := String(rows[r])
	var ch := row[c]
	if ch == "=":
		var l := c > 0 and row[c - 1] == "="
		var rt := c + 1 < row.length() and row[c + 1] == "="
		return "plank_middle" if l == rt else ("plank_left" if rt else "plank_right")
	if ch != "#":
		return ""
	var up := _solid_at(r - 1, c)
	var lf := _solid_at(r, c - 1)
	var rt2 := _solid_at(r, c + 1)
	if not up:
		if lf and rt2:
			return "ground_top_middle"
		if rt2:
			return "ground_top_left"
		if lf:
			return "ground_top_right"
		return "ground_top_isolated"
	if not _solid_at(r + 1, c):
		return "underside"
	if not lf:
		return "side_left"
	if not rt2:
		return "side_right"
	return "fill_a" if (r * 7 + c * 3) % 5 != 0 else "fill_b"


func paint_tile_art() -> void:
	if _tile_art == null:
		return
	_tile_art.clear()
	_tile_fill.clear()
	_tile_back.clear()
	var art_bottom: float = background_grounds().max()
	for r in rows.size():
		for c in String(rows[r]).length():
			var role := tile_role(r, c)
			if role != "" and _tile_roles.has(role):
				var surface := role.begins_with("ground_top") or role.begins_with("plank")
				(_tile_art if surface else _tile_fill).set_cell(Vector2i(c, r), 0, _tile_roles[role])
			if String(rows[r])[c] != "#" and r * tile >= art_bottom:
				var back := "fill_a" if (r * 7 + c * 3) % 5 != 0 else "fill_b"
				if _tile_roles.has(back):
					_tile_back.set_cell(Vector2i(c, r), 0, _tile_roles[back])
	# Ground below the map's last (solid) row, for the view's lower margin.
	var width := String(rows[rows.size() - 1]).length()
	for r in range(rows.size(), rows.size() + VIEW_PAD_ROWS):
		for c in width:
			var fill := "fill_a" if (r * 7 + c * 3) % 5 != 0 else "fill_b"
			if _tile_roles.has(fill):
				_tile_fill.set_cell(Vector2i(c, r), 0, _tile_roles[fill])


## The view may run this many rows below the map, so the ground line sits
## about two thirds down the screen even in one-screen-high areas; those rows
## are painted as more ground (paint_tile_art) and are never walkable.
const VIEW_PAD_ROWS := 6


## Lowest y the camera may show.
func view_bottom() -> float:
	return size_px.y + VIEW_PAD_ROWS * tile


## Foreground (town, forest, mine) in front of the action, and a slow fog
## band in the rainy outdoor areas. The strip stands in the ground band below
## the walking line (its top just reaches it), solid rather than see-through:
## at half opacity across the action it read as ghosted props.
const NEAR_ALPHA := 1.0
## Nearest to the eye, so a little darker than the lit walking line.
const NEAR_SHADE := 0.72
const NEAR_HEIGHT := 180.0
## How far below the lowest walking line the strip's bottom edge sits.
const NEAR_BELOW := 172.0
## Where Lian walks below the street (the mine head steps, the forest dip) the
## strip would stand in front of her: it fades while she is behind it.
const NEAR_FADED := 0.3
const NEAR_COVER := 24.0  # feet this far below the strip's top count as behind it
var _near: Sprite2D


func update_near_fade(feet_y: float, delta: float) -> void:
	if _near == null:
		return
	var behind := feet_y > _near.position.y + NEAR_COVER
	_near.modulate.a = move_toward(_near.modulate.a, NEAR_FADED if behind else NEAR_ALPHA, delta * 4.0)


func _build_near_and_fog() -> void:
	if qa_isolated("background"):
		return
	var near := ArtSprites.ROOT + "/backgrounds/%s_near.png" % def["id"]
	if ResourceLoader.exists(near):
		var p := Parallax2D.new()
		p.name = "Near"
		p.scroll_scale = Vector2(1.2, 1.0)
		p.repeat_size = Vector2(960, 0)
		p.repeat_times = 3
		p.z_index = 6
		var s := Sprite2D.new()
		s.texture = load(near)
		s.centered = false
		s.scale = Vector2(0.5, 0.5)
		s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var bottom := float(background_grounds().max()) + NEAR_BELOW
		s.position = Vector2(0, bottom - NEAR_HEIGHT)
		s.modulate = Color(NEAR_SHADE, NEAR_SHADE, NEAR_SHADE * 1.05, NEAR_ALPHA)
		p.add_child(s)
		add_child(p)
		_near = s
	var fog := ArtSprites.ROOT + "/weather/fog.png"
	if not def.get("no_rain", false) and ResourceLoader.exists(fog):
		var f := Parallax2D.new()
		f.name = "Fog"
		f.scroll_scale = Vector2(0.6, 1.0)
		f.repeat_size = Vector2(960, 0)
		f.repeat_times = 3
		f.z_index = -5
		var fs := Sprite2D.new()
		fs.texture = load(fog)
		fs.centered = false
		fs.scale = Vector2(0.5, 0.5)
		fs.position = Vector2(0, ground_y_at(spawn_point().x) - 270.0)
		fs.modulate.a = 0.55
		f.add_child(fs)
		add_child(f)


func _build_tiles(rows: Array) -> void:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(tile, tile)
	ts.add_physics_layer()
	ts.set_physics_layer_collision_layer(0, 1)
	var src := TileSetAtlasSource.new()
	src.texture = load(def["tileset"])
	src.texture_region_size = Vector2i(tile, tile)
	for i in 5:
		src.create_tile(Vector2i(i, 0))
	ts.add_source(src, 0)
	var h := tile / 2.0
	for i in [0, 1]:
		var td := src.get_tile_data(Vector2i(i, 0), 0)
		td.add_collision_polygon(0)
		td.set_collision_polygon_points(0, 0, PackedVector2Array([Vector2(-h, -h), Vector2(h, -h), Vector2(h, h), Vector2(-h, h)]))
	var plank := src.get_tile_data(Vector2i(2, 0), 0)
	plank.add_collision_polygon(0)
	plank.set_collision_polygon_points(0, 0, PackedVector2Array([Vector2(-h, -h), Vector2(h, -h), Vector2(h, -h + 8), Vector2(-h, -h + 8)]))
	plank.set_collision_polygon_one_way(0, 0, true)
	var layer := TileMapLayer.new()
	_tiles = layer
	layer.name = "Ground"
	layer.tile_set = ts
	for r in rows.size():
		var row: String = rows[r]
		for c in row.length():
			match row[c]:
				"#":
					var exposed: bool = r == 0 or rows[r - 1][c] != "#"
					layer.set_cell(Vector2i(c, r), 0, Vector2i(0 if exposed else 1, 0))
				"=":
					layer.set_cell(Vector2i(c, r), 0, Vector2i(2, 0))
	add_child(layer)


## Art state of an interactable prop from the game's records: chests open
## once looted, travel pillars light once activated. "" = resting state.
func prop_state(i: Dictionary) -> String:
	var w: Dictionary = GameState.data["world"]
	match String(i.get("handler", "")):
		"chest":
			return "open" if GameState.has_event("CHEST:%s:%s" % [def["id"], i["id"]]) else "closed"
		"travel_node":
			return "active" if w["activated_fast_travel"].has(String(i.get("arg", ""))) else "inactive"
		"tower_anchor":
			return "active" if w["activated_fast_travel"].has("FT_TOWER_FORECOURT") else "inactive"
		"n03_cabinet":
			return "open" if GameState.has_flag("N03_KIT") else "closed"
	return ""


## Re-reads the art state of every prop after a committed event.
func refresh_prop_states(_event_id: String = "") -> void:
	for id in interactables.keys():
		var it: Node = interactables[id]
		if not is_instance_valid(it):
			continue
		if it.has_meta("art"):
			ArtSprites.set_prop_state(it.get_meta("art"), prop_state(it.get_meta("def")))
		if String(it.get_meta("def").get("handler", "")) == "chest":  # an emptied chest is looked at, not opened
			it.action_key = "ACT_EXAMINE" if prop_state(it.get_meta("def")) == "open" else "ACT_OPEN"
	for cp in _checkpoint_art.keys():
		ArtSprites.set_prop_state(_checkpoint_art[cp], "active" if GameState.data["world"]["activated_respawn"].has(cp) else "inactive")


var _checkpoint_art := {}


## Checkpoints had no visual; the art gives them a post that lights when used.
func _build_checkpoint_art() -> void:
	for cp in def.get("checkpoints", []):
		var art := ArtSprites.prop(ArtSprites.ROOT + "/props/checkpoint")
		if art == null:
			return
		var x := tile_x_pos(float(cp["tile_x"]))
		art.position = Vector2(x, ground_y_at(x))
		art.z_index = -1
		add_child(art)
		_checkpoint_art[String(cp["id"])] = art
	refresh_prop_states()
	if not GameState.state_changed.is_connected(refresh_prop_states):
		GameState.state_changed.connect(refresh_prop_states)


func _add_lamp_light(at: Vector2) -> void:
	var l := PointLight2D.new()
	l.texture = _light_texture()
	l.color = Color(1.0, 0.78, 0.45)
	l.energy = 0.9
	l.texture_scale = 2.2
	l.position = at
	add_child(l)


## Optional "if_flag" / "unless_flag" on decor and interactables.
static func flags_allow(d: Dictionary) -> bool:
	if d.has("if_flag") and not GameState.has_flag(d["if_flag"]):
		return false
	return not (d.has("unless_flag") and GameState.has_flag(d["unless_flag"]))


func _spawn_interactable(i: Dictionary) -> Interactable:
	var it := Interactable.new()
	it.name = "I_" + i["id"]
	it.action_key = i.get("action", "ACT_EXAMINE")
	if i.has("label"):
		it.action_key = i["label"]
	it.set_meta("def", i)
	var x := tile_x_pos(float(i["tile_x"]))
	it.position = Vector2(x, float(i["tile_y"]) * tile if i.has("tile_y") else ground_y_at(x))
	it.setup(48, 64)
	if i.has("sprite"):
		var art := ArtSprites.prop(ArtSprites.dir_for_placeholder(String(i["sprite"])), prop_state(i))
		if art != null:
			it.add_child(art)
			it.set_meta("art", art)
		else:
			var s := Sprite2D.new()
			s.texture = load(PLACEHOLDER_DIR + i["sprite"])
			s.offset = Vector2(0, -s.texture.get_height() / 2.0)
			it.add_child(s)
	add_child(it)
	interactables[i["id"]] = it
	if it.action_key.ends_with("_ASK"):
		_add_ask_banner(it)
	return it


## A way on to another place asks first: walking up to it shows a floating
## "Go to ...?" banner over it (the E prompt below still does the going).
const BANNER_RANGE := 3.5  # tiles


func _add_ask_banner(it: Interactable) -> void:
	var b := Label.new()
	b.name = "AskBanner"
	b.text = it.action_key
	b.theme = UiTheme.theme
	b.add_theme_font_size_override("font_size", 14)
	b.add_theme_color_override("font_color", Color("f3e7c9"))
	b.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	b.add_theme_constant_override("outline_size", 4)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.1, 0.14, 0.78)
	sb.border_color = Color("c9a45c")
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(3)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	b.add_theme_stylebox_override("normal", sb)
	b.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.z_index = 20
	b.modulate.a = 0.0
	b.visible = false
	b.reset_size()
	b.position = Vector2(-b.size.x / 2.0, -150)
	it.add_child(b)


## Fades the ask banners in near Lian and out when she walks away.
func update_banners(player_pos: Vector2, delta: float) -> void:
	for it in interactables.values():
		if not is_instance_valid(it) or not it.has_node("AskBanner"):
			continue
		var b: Label = it.get_node("AskBanner")
		var near: bool = absf(it.position.x - player_pos.x) < BANNER_RANGE * tile and absf(it.position.y - player_pos.y) < 3.0 * tile
		b.modulate.a = move_toward(b.modulate.a, 1.0 if near else 0.0, delta * 4.0)
		b.visible = b.modulate.a > 0.01
		if b.visible:
			b.position.x = -b.size.x / 2.0
			b.position.y = -150.0 + sin(Time.get_ticks_msec() / 400.0) * 2.0


## Spawns interactables whose flag condition became true since the load.
## `live_only`: just those marked "live" (they may appear at any commit).
func refresh_interactables(live_only: bool = false) -> Array:
	var out: Array = []
	for i in def.get("interactables", []):
		if live_only and not i.get("live", false):
			continue
		if not interactables.has(i["id"]) and flags_allow(i):
			out.append(_spawn_interactable(i))
	return out


## Built pieces drawn from the area data (the mine head's trestle and portal,
## the village gate, the sealed tower fence). See area_structure.gd.
func _build_structures() -> void:
	for st in def.get("structures", []):
		var n := AreaStructure.new()
		n.setup(st, tile)
		add_child(n)


func _build_decor() -> void:
	for d in def.get("decor", []):
		if not flags_allow(d) or qa_isolated("decor"):
			continue
		var x := float(d["tile_x"]) * tile + tile / 2.0
		var gy := float(d["tile_y"]) * tile if d.has("tile_y") else ground_y_at(x)
		var art := ArtSprites.prop(ArtSprites.dir_for_placeholder(String(d["sprite"])))
		if art != null:
			art.position = Vector2(x, gy)
			art.z_index = int(d.get("z", -1))
			if d.has("modulate"):  # e.g. the forest collector's bright brass, dimmed into the rain
				art.modulate = Color(String(d["modulate"]))
			add_child(art)
			if d.get("light", false) and not art.has_node("Glow"):
				_add_lamp_light(Vector2(x, gy - 80.0))
			continue
		var s := Sprite2D.new()
		s.texture = load(PLACEHOLDER_DIR + d["sprite"])
		s.centered = false
		s.position = Vector2(x - s.texture.get_width() / 2.0, gy - s.texture.get_height())
		s.z_index = int(d.get("z", -1))
		add_child(s)
		if d.get("light", false):
			var l := PointLight2D.new()
			l.texture = _light_texture()
			l.color = Color(1.0, 0.78, 0.45)
			l.energy = 0.9
			l.texture_scale = 2.2
			l.position = Vector2(x, s.position.y + 10)
			add_child(l)
	var folk := 0
	for e in def.get("extras", []):
		var x := float(e["tile_x"]) * tile + tile / 2.0
		# Townsfolk art: the three looks in turn (sprites/npc_townsfolk_a..c).
		var art := ArtSprites.sprite(ArtSprites.ROOT + "/sprites/npc_townsfolk_" + "abc"[folk % 3]) \
			if String(e["sprite"]).contains("townsfolk") else null
		if art != null:
			folk += 1
			art.position.y += ground_y_at(x)
			art.position.x = x
			art.flip_h = e.get("flip", false)
			art.play("idle")
			add_child(art)
			continue
		var s := Sprite2D.new()
		var at := AtlasTexture.new()
		at.atlas = load(PLACEHOLDER_DIR + e["sprite"])
		at.region = Rect2(0, 0, 48, 64)
		s.texture = at
		s.position = Vector2(x, ground_y_at(x) - 32)
		s.flip_h = e.get("flip", false)
		if e.has("modulate"):
			s.modulate = Color(String(e["modulate"]))
		add_child(s)
	var specials: Array = []
	for e in def.get("exits", []):
		specials.append(e.merged({"handler": "exit", "action": "ACT_TRAVEL"}))
	for c in def.get("chests", []):
		specials.append(c.merged({"handler": "chest", "action": "ACT_OPEN"}))
	for pk in def.get("pickups", []):
		if not GameState.has_event("PICK:%s:%s" % [def["id"], pk["id"]]):
			specials.append(pk.merged({"handler": "pickup", "action": "ACT_GATHER"}))
	for i in def.get("interactables", []) + specials:
		if flags_allow(i):
			_spawn_interactable(i)
	for ph in def.get("phantoms", []):
		if not qa_isolated("phantom"):
			_spawn_phantom(tile_x_pos(float(ph["tile_x"])))


## F02: a translucent figure repeating a hand-raise. Purely visual; it cannot
## be talked to and changes nothing (limited sensory echo, not a ghost).
func _spawn_phantom(x: float) -> void:
	var s := Sprite2D.new()
	var at := AtlasTexture.new()
	at.atlas = load(PLACEHOLDER_DIR + "placeholder_npc_townsfolk.png")
	at.region = Rect2(0, 0, 48, 64)
	s.texture = at
	s.modulate = Color(0.7, 0.85, 1.0, 0.35)
	s.position = Vector2(x, ground_y_at(x) - 32)
	add_child(s)
	var tw := s.create_tween().set_loops()
	tw.tween_property(s, "position:y", s.position.y - 6, 0.6)
	tw.tween_property(s, "position:y", s.position.y, 0.6)
	tw.tween_interval(0.8)


## --- Mine machinery ----------------------------------------------------------

## Lift: a moving platform. Stuck between levels until M_LIFT_FIXED; then it
## rests at the top or bottom (MINE_LIFT_DOWN flag) and rides on request.
var lift: AnimatableBody2D
var lift_moving := false
signal lift_arrived(at_bottom: bool)


func lift_y(which: String) -> float:
	var l: Dictionary = def["lift"]
	return float(l[which + "_row"]) * tile


func _build_lift() -> void:
	if not def.has("lift"):
		return
	var l: Dictionary = def["lift"]
	lift = AnimatableBody2D.new()
	lift.name = "Lift"
	lift.collision_layer = 1
	lift.sync_to_physics = true
	var w: float = float(l["width_tiles"]) * tile
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(w, 16)
	shape.shape = rect
	shape.position = Vector2(0, 8)
	lift.add_child(shape)
	var art := ArtSprites.prop(ArtSprites.ROOT + "/props/lift")
	if art != null:
		art.position = Vector2(0, 16)
		art.scale.x = w / float(ArtSprites.manifest(ArtSprites.ROOT + "/props/lift")["frame_size"][0])
		lift.add_child(art)
	else:
		var s := Sprite2D.new()
		s.texture = load(PLACEHOLDER_DIR + "placeholder_prop_lift.png")
		s.position = Vector2(0, 8)
		lift.add_child(s)
	var which := "stuck"
	if GameState.has_flag("M_LIFT_FIXED"):
		which = "bottom" if GameState.has_flag("MINE_LIFT_DOWN") else "top"
	lift.position = Vector2(tile_x_pos(float(l["tile_x"])), lift_y(which))
	add_child(lift)


## Moves the lift to the other end over a few seconds (physics-synced).
func ride_lift() -> void:
	if lift == null or lift_moving:
		return
	lift_moving = true
	var to_bottom: bool = absf(lift.position.y - lift_y("top")) < 2.0
	var target := lift_y("bottom") if to_bottom else lift_y("top")
	var tw := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tw.tween_property(lift, "position:y", target, absf(target - lift.position.y) / 160.0)
	await tw.finished
	lift_moving = false
	lift_arrived.emit(to_bottom)


func move_lift_to(which: String) -> void:
	if lift == null:
		return
	lift_moving = true
	var tw := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tw.tween_property(lift, "position:y", lift_y(which), 1.2)
	await tw.finished
	lift_moving = false


## Breakable obstacles (指定障碍): solid until destroyed by any attack.
func _build_breakables() -> void:
	for b in def.get("breakables", []):
		if GameState.has_event("BREAK:%s:%s" % [def["id"], b["id"]]):
			continue
		var rock := EnemyTypes.BreakableRock.new()
		rock.name = "Breakable_" + String(b["id"])
		rock.configure_from(b, tile)
		rock.position = Vector2(float(b["tile_x"]) * tile + float(b["width_tiles"]) * tile / 2.0, (float(b["bottom_row"]) + 1) * tile)
		add_child(rock)
		enemies.append(rock)


## Falling-rock hazards: a visible warning, then a short damage column.
func _build_hazards() -> void:
	for h in def.get("hazards", []):
		var hz := RockfallHazard.new()
		hz.name = "Hazard_" + String(h["id"])
		hz.setup(h, tile_x_pos(float(h["tile_x"])), ground_y_at(tile_x_pos(float(h["tile_x"]))))
		add_child(hz)


func _build_triggers() -> void:
	for cp in def.get("checkpoints", []):
		def["triggers"].append({"id": "cp_" + cp["id"], "from_tile": cp["tile_x"] - 1, "to_tile": cp["tile_x"] + 1, "handler": "checkpoint", "arg": cp["id"]})
	for t in def.get("triggers", []):
		var a := Area2D.new()
		a.collision_layer = 0
		a.collision_mask = 1
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		var x0 := float(t["from_tile"]) * tile
		var x1 := float(t["to_tile"] + 1) * tile
		var y0: float = float(t["min_row"]) * tile if t.has("min_row") else 0.0
		var y1: float = (float(t["max_row"]) + 1) * tile if t.has("max_row") else size_px.y
		rect.size = Vector2(x1 - x0, y1 - y0)
		shape.shape = rect
		shape.position = Vector2((x0 + x1) / 2.0, (y0 + y1) / 2.0)
		a.add_child(shape)
		a.body_entered.connect(func(body: Node) -> void:
			if body is Player:
				trigger_entered.emit(t))
		add_child(a)


func _build_rain() -> void:
	if qa_isolated("rain"):
		return
	_rain = CPUParticles2D.new()
	_rain.name = "Rain"
	var img := Image.create(1, 12, false, Image.FORMAT_RGBA8)
	for y in 12:
		img.set_pixel(0, y, Color(0.75, 0.85, 1.0, 0.15 + 0.05 * y))
	_rain.texture = ImageTexture.create_from_image(img)
	_rain.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_rain.emission_rect_extents = Vector2(620, 4)
	_rain.direction = Vector2(-0.18, 1)
	_rain.spread = 2.0
	_rain.initial_velocity_min = 700.0
	_rain.initial_velocity_max = 820.0
	_rain.gravity = Vector2.ZERO
	_rain.lifetime = 0.85
	_rain.preprocess = 1.0
	_rain.local_coords = false
	_rain.z_index = 5
	apply_rain_density()
	add_child(_rain)
	Settings.changed.connect(_on_setting_changed)


func _on_setting_changed(key: String) -> void:
	if key == "rain_density":
		apply_rain_density()


func _exit_tree() -> void:
	if Settings.changed.is_connected(_on_setting_changed):
		Settings.changed.disconnect(_on_setting_changed)


func apply_rain_density() -> void:
	if _rain == null:
		return
	var d := float(Settings.get_value("rain_density", 1.0))
	_rain.emitting = d > 0.01
	_rain.amount = maxi(int(420 * d), 1)


## Keeps the rain emitter just above the visible screen.
func follow_camera(cam_center: Vector2) -> void:
	if _rain:
		_rain.global_position = cam_center + Vector2(60, -300)


static var _light_tex: Texture2D


static func _light_texture() -> Texture2D:
	if _light_tex == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		var gt := GradientTexture2D.new()
		gt.gradient = g
		gt.fill = GradientTexture2D.FILL_RADIAL
		gt.fill_from = Vector2(0.5, 0.5)
		gt.fill_to = Vector2(1.0, 0.5)
		gt.width = 128
		gt.height = 128
		_light_tex = gt
	return _light_tex
