extends Node2D
## Isolated sprite test-fitting (docs/art/Animation_Integration_Spec.md §4).
##   godot --path game res://tests/anim_preview.tscn -- --sprites=res://assets/art/sprites/<char> --out=<dir>
##     [--vfx=res://assets/art/vfx/<set>]   overlays that set's animation of the same name, frame-synced
## Without --sprites it previews the current placeholder sheet (as a smoke test).
##
## Manifests give `frame_size` in WORLD units and an optional `density` (source
## pixels per world unit, default 1): strips are sliced at frame_size × density
## and drawn at 1 / density, so boxes and the grid stay in world units.
## Every box comes from the game's own constants (player/enemy shapes,
## CombatRules.WARRIOR.combo with the hitbox scaling PlayerCombat applies,
## skills.json), never a copy, so the preview cannot drift from the game.
## Output: <anim>.png at its key frame (whole view) and contact_sheet.png
## (every frame of every animation, one row per animation).

const PLAYER_BODY := [Vector2(18, 50), Vector2(0, -25)]      # player.gd: shape size, position
const PLAYER_HURT := [Vector2(16, 46), Vector2(0, -24)]      # player.gd: Hurtbox
const PLAYER_HIT_BASE := [Vector2(40, 30), Vector2(28, -28)]  # player_combat.gd: _hitbox.setup
const SKILL_ORIGIN := Vector2(0, -26)                          # player_combat.gd _cast: origin
const CELL := Vector2(176, 112)   # contact-sheet cell in world units
const CELL_FOOT := Vector2(88, 96)  # where the foot anchor sits inside a cell

var out_dir := ""
var errors: Array[String] = []
var _key_events := ["hit", "release", "telegraph_end", "takeoff"]


func _ready() -> void:
	var sprites_dir := ""
	var vfx_dir := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--sprites="):
			sprites_dir = a.trim_prefix("--sprites=")
		elif a.begins_with("--out="):
			out_dir = a.trim_prefix("--out=")
		elif a.begins_with("--vfx="):
			vfx_dir = a.trim_prefix("--vfx=")
	DirAccess.make_dir_recursive_absolute(out_dir)
	var manifest := _placeholder_manifest() if sprites_dir == "" else _load_manifest(sprites_dir)
	var vfx := {} if vfx_dir == "" else _load_manifest(vfx_dir)
	if manifest.is_empty() or (vfx_dir != "" and vfx.is_empty()):
		_finish()
		return
	await _preview(manifest, sprites_dir, vfx, vfx_dir)
	_finish()


func _finish() -> void:
	for e in errors:
		print(e)
	print("ANIM_PREVIEW: %d error(s)" % errors.size())
	get_tree().quit(0 if errors.is_empty() else 1)


func _placeholder_manifest() -> Dictionary:
	return {"character": "lian", "frame_size": [48, 64], "_sheet": "res://assets/placeholder/placeholder_lian.png",
		"animations": {"idle": {"start": 0, "frames": 2, "fps": 3}, "run": {"start": 2, "frames": 4, "fps": 10},
			"jump": {"start": 6, "frames": 1, "fps": 1}, "dodge": {"start": 8, "frames": 1, "fps": 1}}}


func _load_manifest(dir: String) -> Dictionary:
	var f := FileAccess.open(dir.path_join("manifest.json"), FileAccess.READ)
	if f == null:
		errors.append("MISSING_MANIFEST " + dir)
		return {}
	var m: Variant = JSON.parse_string(f.get_as_text())
	if typeof(m) != TYPE_DICTIONARY:
		errors.append("BAD_MANIFEST " + dir)
		return {}
	var d := float(m.get("density", 1))
	if d < 1.0 or d != floorf(d):
		errors.append("BAD_DENSITY %s: %s (a whole number >= 1)" % [dir, m.get("density")])
		return {}
	return SaveCodec.normalize(m)


static func density_of(manifest: Dictionary) -> int:
	return int(manifest.get("density", 1))


## Frames of one animation as AtlasTextures over the SOURCE pixel grid.
func _frames_for(manifest: Dictionary, dir: String, anim: String) -> Array:
	var d := density_of(manifest)
	var fw: int = int(manifest["frame_size"][0]) * d
	var fh: int = int(manifest["frame_size"][1]) * d
	var def: Dictionary = manifest["animations"][anim]
	var n := int(def["frames"])
	var tex: Texture2D
	var start := 0
	if manifest.has("_sheet"):
		tex = load(manifest["_sheet"])
		start = int(def["start"])
	else:
		var path := dir.path_join(String(def["file"]))
		if not ResourceLoader.exists(path):
			errors.append("MISSING_ANIM %s (%s)" % [anim, path])
			return []
		tex = load(path)
		if tex.get_width() != fw * n or tex.get_height() != fh:
			errors.append("SIZE_MISMATCH %s: %dx%d, expected %dx%d (%d frames of %dx%d source px = %s world x density %d)" % [
				anim, tex.get_width(), tex.get_height(), fw * n, fh, n, fw, fh, str(manifest["frame_size"]), d])
			return []
	for ev in def.get("events", {}).keys():
		var at := int(def["events"][ev])
		if at < 1 or at > n:
			errors.append("BAD_EVENT %s.%s = %d (frames are 1..%d)" % [anim, ev, at, n])
	var out: Array = []
	for i in n:
		var at := AtlasTexture.new()
		at.atlas = tex
		at.region = Rect2((start + i) * fw, 0, fw, fh)
		out.append(at)
	return out


## Body and hurt boxes [size, centre] for this character.
static func body_boxes(character: String) -> Array:
	if character.contains("wolf"):
		var b := Vector2(40, 26)  # EnemyTypes.RainWolf.configure body_size; enemy.gd hurtbox = body
		return [[b, Vector2(0, -b.y / 2.0)], [b, Vector2(0, -b.y / 2.0)]]
	return [PLAYER_BODY, PLAYER_HURT]


## Attack area [size, centre] in world units for an animation, from the
## game's constants; empty when the animation has none.
static func attack_box(character: String, anim: String) -> Array:
	if character.contains("wolf"):
		if anim == "pounce":  # enemy.gd: _hitbox.setup(body + 12 wide, centred half-height up)
			return [Vector2(40 + 12, 26), Vector2(0, -13)]
		return []
	var combo: Array = CombatRules.WARRIOR["combo"]
	if anim.begins_with("attack_") and anim.trim_prefix("attack_").is_valid_int():
		var i := int(anim.trim_prefix("attack_")) - 1
		if i < 0 or i >= combo.size():
			return []
		# PlayerCombat._warrior scales the whole Hitbox node by reach / base
		# size, so the shape's offset scales with it.
		var reach: Vector2 = combo[i]["reach"]
		var s := reach / PLAYER_HIT_BASE[0]
		return [reach, PLAYER_HIT_BASE[1] * s]
	match anim:
		"skill_heavy":   # _cast heavy_strike: _enemies_in(pos + (34, -26), half (30, 24))
			return [Vector2(60, 48), Vector2(34, -26)]
		"skill_multi":   # multi_strike: _enemies_in(pos + (36, -26), half (32, 24))
			return [Vector2(64, 48), Vector2(36, -26)]
		"skill_spin":    # spin W_A03: half (radius, radius * 0.6) around the origin
			var r := float(SkillRules.skill("W_A03").get("radius", 56))
			return [Vector2(r, r * 0.6) * 2.0, SKILL_ORIGIN]
		"skill_area":    # area_ahead M_A02: centred `distance` ahead, half (radius, radius)
			var s2 := SkillRules.skill("M_A02")
			var r2 := float(s2.get("radius", 40))
			return [Vector2(r2, r2) * 2.0, SKILL_ORIGIN + Vector2(float(s2.get("distance", 80)), 0)]
		"skill_ring":    # self_ring M_A03: half (radius, radius * 0.6) around the origin
			var r3 := float(SkillRules.skill("M_A03").get("radius", 60))
			return [Vector2(r3, r3 * 0.6) * 2.0, SKILL_ORIGIN]
	return []


func _preview(manifest: Dictionary, dir: String, vfx: Dictionary, vfx_dir: String) -> void:
	var character := String(manifest["character"])
	var d := density_of(manifest)
	var origin := Vector2(480, 320)
	add_child(_grid())
	var cam := Camera2D.new()
	cam.position = origin + Vector2(0, -40)
	cam.zoom = Vector2(3, 3)
	add_child(cam)
	cam.make_current()
	var spr := _sprite(origin, manifest)
	var fx := _sprite(origin, vfx) if not vfx.is_empty() else null
	if fx:
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD if String(vfx.get("blend", "")) == "add" else CanvasItemMaterial.BLEND_MODE_MIX
		fx.material = mat
	var overlay := Node2D.new()
	add_child(overlay)
	var label := Label.new()
	label.add_theme_font_size_override("font_size", 8)
	label.position = origin + Vector2(-CELL_FOOT.x + 2, -CELL_FOOT.y + 1)
	add_child(label)
	var rows: Array = []   # [anim, Array[Image]]
	var widest := 0
	for anim in manifest["animations"].keys():
		var frames := _frames_for(manifest, dir, anim)
		if frames.is_empty():
			continue
		var fx_frames: Array = []
		if fx and vfx["animations"].has(anim):
			fx_frames = _frames_for(vfx, vfx_dir, anim)
			if not fx_frames.is_empty() and fx_frames.size() != frames.size():
				errors.append("VFX_FRAMES %s: %d sprite frames, %d effect frames" % [anim, frames.size(), fx_frames.size()])
		var def: Dictionary = manifest["animations"][anim]
		var key := 0
		for ev in _key_events:
			if def.get("events", {}).has(ev):
				key = int(def["events"][ev]) - 1
				break
		for c in overlay.get_children():
			c.queue_free()
		var boxes := body_boxes(character)
		_box(overlay, origin, boxes[0][0], boxes[0][1], Color(0.2, 1, 0.3, 0.9))
		_box(overlay, origin, boxes[1][0], boxes[1][1], Color(0.3, 0.6, 1, 0.9))
		var atk := attack_box(character, anim)
		var images: Array = []
		for i in frames.size():
			spr.texture = frames[i]
			if fx:
				fx.texture = fx_frames[i] if i < fx_frames.size() else null
			# The attack area is drawn on the frames where the game's hit is live:
			# from the key (hit/release) frame to the end of the strip.
			var live := not atk.is_empty() and i >= key
			for c in overlay.get_children():
				if c.has_meta("attack"):
					c.queue_free()
			if live:
				_box(overlay, origin, atk[0], atk[1], Color(1, 0.25, 0.2, 0.9)).set_meta("attack", true)
			label.text = "%s %02d%s" % [anim, i + 1, "  *" if i == key and def.has("events") else ""]
			await RenderingServer.frame_post_draw
			var img := get_viewport().get_texture().get_image()
			images.append(_crop_cell(img, origin))
			if i == key:
				img.save_png(out_dir.path_join("%s.png" % anim))
		rows.append([anim, images])
		widest = maxi(widest, images.size())
		print("PREVIEW ", anim, " frames=", frames.size(), " density=", d, " key=", key + 1,
			(" vfx=%d" % fx_frames.size()) if not fx_frames.is_empty() else "")
	if rows.is_empty():
		return
	var cw: int = (rows[0][1][0] as Image).get_width()
	var ch: int = (rows[0][1][0] as Image).get_height()
	var sheet := Image.create(cw * widest, ch * rows.size(), false, Image.FORMAT_RGBA8)
	sheet.fill(Color(0.08, 0.1, 0.13))
	for r in rows.size():
		for i in rows[r][1].size():
			var im: Image = rows[r][1][i]
			sheet.blit_rect(im, Rect2i(0, 0, cw, ch), Vector2i(i * cw, r * ch))
	sheet.save_png(out_dir.path_join("contact_sheet.png"))
	print("CONTACT_SHEET ", rows.size(), " rows")


func _sprite(origin: Vector2, manifest: Dictionary) -> Sprite2D:
	var s := Sprite2D.new()
	var d := density_of(manifest)
	var fh := float(manifest["frame_size"][1])
	# Centred texture, bottom edge on the foot line: frame_size is in world units.
	s.position = origin + Vector2(0, -fh / 2.0)
	s.scale = Vector2.ONE / float(d)
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(s)
	return s


## The CELL around the foot anchor, cut from the rendered view.
func _crop_cell(img: Image, origin: Vector2) -> Image:
	var vp := get_viewport()
	var k := Vector2(img.get_size()) / vp.get_visible_rect().size
	var ct := vp.get_canvas_transform()
	var a: Vector2 = (ct * (origin - CELL_FOOT)) * k
	var b: Vector2 = (ct * (origin - CELL_FOOT + CELL)) * k
	var r := Rect2i(Vector2i(a.round()), Vector2i((b - a).round())).intersection(Rect2i(Vector2i.ZERO, img.get_size()))
	var cell := img.get_region(r)
	# 2 px per world unit = 1 px per source pixel of the 2x art (nearest, so
	# pixels stay sharp; box lines are drawn wide enough to survive).
	cell.resize(int(CELL.x * 2), int(CELL.y * 2), Image.INTERPOLATE_NEAREST)
	return cell


func _grid() -> Node2D:
	var n := Node2D.new()
	for x in range(0, 961, 32):
		var l := Line2D.new()
		l.points = PackedVector2Array([Vector2(x, 0), Vector2(x, 540)])
		l.width = 0.67
		l.default_color = Color(1, 1, 1, 0.08)
		n.add_child(l)
	for y in range(0, 541, 32):
		var l := Line2D.new()
		l.points = PackedVector2Array([Vector2(0, y), Vector2(960, y)])
		l.width = 0.67
		l.default_color = Color(1, 1, 1, 0.12 if y == 320 else 0.08)
		n.add_child(l)
	var foot := Line2D.new()
	foot.points = PackedVector2Array([Vector2(380, 320), Vector2(580, 320)])
	foot.width = 0.34
	foot.default_color = Color(1, 0.85, 0.3)
	n.add_child(foot)
	return n


## Outline box of `size` centred at origin + centre (world units).
func _box(parent: Node, origin: Vector2, size: Vector2, centre: Vector2, col: Color) -> Line2D:
	var l := Line2D.new()
	var tl := origin + centre - size / 2.0
	l.points = PackedVector2Array([tl, tl + Vector2(size.x, 0), tl + size, tl + Vector2(0, size.y), tl])
	l.width = 0.67
	l.default_color = col
	parent.add_child(l)
	return l
