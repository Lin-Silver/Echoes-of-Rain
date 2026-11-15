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
	"NPC_GU": "placeholder_npc_townsfolk.png",
}

var def: Dictionary = {}
var tile := 32
var size_px := Vector2.ZERO
var npcs := {}          # npc_id -> Npc
var interactables := {} # id -> Interactable
var enemies: Array[Enemy] = []
var _ground_cache := {}
var _rain: CPUParticles2D


func load_area(area_id: String) -> void:
	var f := FileAccess.open("res://data/world/areas/%s.json" % area_id, FileAccess.READ)
	def = JSON.parse_string(f.get_as_text())
	tile = int(def["tile_size"])
	var rows: Array = def["map"]
	size_px = Vector2(rows[0].length() * tile, rows.size() * tile)
	_build_background()
	_build_tiles(rows)
	_build_decor()
	_build_triggers()
	_build_rain()
	var cm := CanvasModulate.new()
	cm.color = Color(0.62, 0.68, 0.8)
	add_child(cm)


func anchor_x(anchor: String) -> float:
	return float(def["anchors"].get(anchor, 0)) * tile + tile / 2.0


## World x for an NPC standing at a registry location in this area.
func location_x(npc_id: String, location_id: String) -> float:
	var loc := WorldRegistry.location(location_id)
	return anchor_x(String(loc.get("anchor", ""))) + float(def["npc_offsets"].get(npc_id, 0))


func has_location(location_id: String) -> bool:
	var loc := WorldRegistry.location(location_id)
	return not loc.is_empty() and loc["area"] == def["id"] and def["anchors"].has(loc["anchor"])


## Top surface y of the first solid tile in the column under x.
func ground_y_at(x: float) -> float:
	var col := clampi(int(x / tile), 0, def["map"][0].length() - 1)
	if _ground_cache.has(col):
		return _ground_cache[col]
	var y := size_px.y
	for r in def["map"].size():
		if def["map"][r][col] == "#":
			y = r * tile
			break
	_ground_cache[col] = y
	return y


func spawn_point() -> Vector2:
	var t: Array = def["player_spawn_tile"]
	return Vector2(t[0] * tile + tile / 2.0, ground_y_at(t[0] * tile))


func spawn_npcs() -> void:
	for npc_id in def.get("npc_ids", []):
		var st := GameState.npc(npc_id)
		if st.is_empty() or not StateOps.npc_available(GameState.data, npc_id):
			continue
		if not has_location(st["location_id"]):
			continue
		var n := Npc.new()
		n.name = npc_id
		add_child(n)
		n.setup(npc_id, PLACEHOLDER_DIR + NPC_SHEETS.get(npc_id, "placeholder_npc_townsfolk.png"), self)
		var x := location_x(npc_id, st["location_id"])
		n.position = Vector2(x, ground_y_at(x))
		npcs[npc_id] = n


func spawn_enemies() -> void:
	for e in def.get("enemies", []):
		var en := EnemyTypes.create(String(e["kind"]))
		if en == null:
			continue
		var x := float(e["tile_x"]) * tile + tile / 2.0
		en.position = Vector2(x, ground_y_at(x))
		add_child(en)
		enemies.append(en)


func _build_background() -> void:
	for layer in [["placeholder_bg_far.png", 0.15], ["placeholder_bg_mid.png", 0.45]]:
		var p := Parallax2D.new()
		p.scroll_scale = Vector2(layer[1], 1.0)
		p.repeat_size = Vector2(960, 0)
		p.repeat_times = 3
		p.z_index = -10
		var s := Sprite2D.new()
		s.texture = load(PLACEHOLDER_DIR + layer[0])
		s.centered = false
		s.position = Vector2(0, size_px.y - 540)
		p.add_child(s)
		add_child(p)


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


func _build_decor() -> void:
	for d in def.get("decor", []):
		var s := Sprite2D.new()
		s.texture = load(PLACEHOLDER_DIR + d["sprite"])
		s.centered = false
		var x := float(d["tile_x"]) * tile + tile / 2.0
		s.position = Vector2(x - s.texture.get_width() / 2.0, ground_y_at(x) - s.texture.get_height())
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
	for e in def.get("extras", []):
		var s := Sprite2D.new()
		var at := AtlasTexture.new()
		at.atlas = load(PLACEHOLDER_DIR + e["sprite"])
		at.region = Rect2(0, 0, 48, 64)
		s.texture = at
		var x := float(e["tile_x"]) * tile + tile / 2.0
		s.position = Vector2(x, ground_y_at(x) - 32)
		s.flip_h = e.get("flip", false)
		if e.has("modulate"):
			s.modulate = Color(String(e["modulate"]))
		add_child(s)
	for i in def.get("interactables", []):
		var it := Interactable.new()
		it.name = "I_" + i["id"]
		it.action_key = i.get("action", "ACT_EXAMINE")
		it.set_meta("def", i)
		var x := float(i["tile_x"]) * tile + tile / 2.0
		it.position = Vector2(x, ground_y_at(x))
		it.setup(48, 64)
		add_child(it)
		interactables[i["id"]] = it


func _build_triggers() -> void:
	for t in def.get("triggers", []):
		var a := Area2D.new()
		a.collision_layer = 0
		a.collision_mask = 1
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		var x0 := float(t["from_tile"]) * tile
		var x1 := float(t["to_tile"] + 1) * tile
		rect.size = Vector2(x1 - x0, size_px.y)
		shape.shape = rect
		shape.position = Vector2((x0 + x1) / 2.0, size_px.y / 2.0)
		a.add_child(shape)
		a.body_entered.connect(func(body: Node) -> void:
			if body is Player:
				trigger_entered.emit(t))
		add_child(a)


func _build_rain() -> void:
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
	Settings.changed.connect(func(key: String) -> void:
		if key == "rain_density":
			apply_rain_density())


func apply_rain_density() -> void:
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
