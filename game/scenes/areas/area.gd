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
	_build_decor()
	_build_triggers()
	if not def.get("no_rain", false):
		_build_rain()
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


func tile_x_pos(tx: float) -> float:
	return tx * tile + tile / 2.0


func anchor_x(anchor: String) -> float:
	return float(def["anchors"].get(anchor, 0)) * tile + tile / 2.0


## World x for an NPC standing at a registry location in this area.
func location_x(npc_id: String, location_id: String) -> float:
	var loc := WorldRegistry.location(location_id)
	return anchor_x(String(loc.get("anchor", ""))) + float(def["npc_offsets"].get(npc_id, 0))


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
	n.position = Vector2(x, ground_y_at(x))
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
	n.position = Vector2(x, ground_y_at(x))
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
			s.position.y = ground_y_at(spawn_point().x) - 540.0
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
		var s := Sprite2D.new()
		s.texture = load(PLACEHOLDER_DIR + i["sprite"])
		s.offset = Vector2(0, -s.texture.get_height() / 2.0)
		it.add_child(s)
	add_child(it)
	interactables[i["id"]] = it
	return it


## Spawns interactables whose flag condition became true since the load.
func refresh_interactables() -> Array:
	var out: Array = []
	for i in def.get("interactables", []):
		if not interactables.has(i["id"]) and flags_allow(i):
			out.append(_spawn_interactable(i))
	return out


func _build_decor() -> void:
	for d in def.get("decor", []):
		if not flags_allow(d) or qa_isolated("decor"):
			continue
		var s := Sprite2D.new()
		s.texture = load(PLACEHOLDER_DIR + d["sprite"])
		s.centered = false
		var x := float(d["tile_x"]) * tile + tile / 2.0
		var gy := float(d["tile_y"]) * tile if d.has("tile_y") else ground_y_at(x)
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
