extends Node2D
## Isolated sprite test-fitting (docs/Animation_Integration_Spec.md §4).
##   godot --path game res://tests/anim_preview.tscn -- --sprites=res://assets/sprites/<char> --out=<dir>
## Without --sprites it previews the current placeholder sheet (as a smoke test).
## Draws a 32px grid, foot line, body/hurt boxes and the active hitbox, and
## saves one PNG per animation at its key frame.

const BOXES := {
	"lian": {"body": Vector2(18, 50), "hurt": Vector2(16, 46)},
	"rain_wolf": {"body": Vector2(40, 26), "hurt": Vector2(40, 26)},
}
const HITBOXES := {
	"attack_1": [Vector2(40, 30), Vector2(28, -28)],
	"attack_2": [Vector2(44, 30), Vector2(28, -28)],
	"attack_3": [Vector2(52, 34), Vector2(28, -28)],
	"pounce": [Vector2(52, 26), Vector2(0, -13)],
}

var out_dir := ""
var errors: Array[String] = []


func _ready() -> void:
	var sprites_dir := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--sprites="):
			sprites_dir = a.trim_prefix("--sprites=")
		elif a.begins_with("--out="):
			out_dir = a.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(out_dir)
	var manifest := _placeholder_manifest() if sprites_dir == "" else _load_manifest(sprites_dir)
	if manifest.is_empty():
		_finish()
		return
	await _preview(manifest, sprites_dir)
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
		errors.append("BAD_MANIFEST")
		return {}
	return SaveCodec.normalize(m)


func _frames_for(manifest: Dictionary, dir: String, anim: String) -> Array:
	var fw: int = manifest["frame_size"][0]
	var fh: int = manifest["frame_size"][1]
	var def: Dictionary = manifest["animations"][anim]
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
		if tex.get_width() != fw * int(def["frames"]) or tex.get_height() != fh:
			errors.append("SIZE_MISMATCH %s: %dx%d, expected %dx%d" % [anim, tex.get_width(), tex.get_height(), fw * int(def["frames"]), fh])
	var out: Array = []
	for i in int(def["frames"]):
		var at := AtlasTexture.new()
		at.atlas = tex
		at.region = Rect2((start + i) * fw, 0, fw, fh)
		out.append(at)
	return out


func _preview(manifest: Dictionary, dir: String) -> void:
	var fh: int = manifest["frame_size"][1]
	var key := "rain_wolf" if String(manifest["character"]).contains("wolf") else "lian"
	var origin := Vector2(480, 320)
	var grid := _grid()
	add_child(grid)
	var cam := Camera2D.new()
	cam.position = origin + Vector2(0, -fh / 2.0)
	cam.zoom = Vector2(3, 3)
	add_child(cam)
	cam.make_current()
	var spr := Sprite2D.new()
	spr.position = origin + Vector2(0, -fh / 2.0)
	spr.scale = Vector2.ONE
	add_child(spr)
	var overlay := Node2D.new()
	add_child(overlay)
	for anim in manifest["animations"].keys():
		var frames := _frames_for(manifest, dir, anim)
		if frames.is_empty():
			continue
		var def: Dictionary = manifest["animations"][anim]
		var hit := int(def.get("events", {}).get("hit", 1)) - 1
		for c in overlay.get_children():
			c.queue_free()
		_box(overlay, origin, BOXES[key]["body"], Vector2.ZERO, Color(0.2, 1, 0.3, 0.9))
		_box(overlay, origin, BOXES[key]["hurt"], Vector2.ZERO, Color(0.3, 0.6, 1, 0.9))
		if HITBOXES.has(anim):
			_box(overlay, origin, HITBOXES[anim][0], HITBOXES[anim][1] + Vector2(0, HITBOXES[anim][0].y / 2.0), Color(1, 0.25, 0.2, 0.9))
		for i in frames.size():
			spr.texture = frames[i]
			await get_tree().create_timer(1.0 / maxf(float(def.get("fps", 10)), 1.0)).timeout
		spr.texture = frames[clampi(hit, 0, frames.size() - 1)]
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out_dir.path_join("%s.png" % anim))
		print("PREVIEW ", anim, " frames=", frames.size())


func _grid() -> Node2D:
	var n := Node2D.new()
	for x in range(0, 961, 32):
		var l := Line2D.new()
		l.points = PackedVector2Array([Vector2(x, 0), Vector2(x, 540)])
		l.width = 1
		l.default_color = Color(1, 1, 1, 0.08)
		n.add_child(l)
	for y in range(0, 541, 32):
		var l := Line2D.new()
		l.points = PackedVector2Array([Vector2(0, y), Vector2(960, y)])
		l.width = 1
		l.default_color = Color(1, 1, 1, 0.12 if y == 320 else 0.08)
		n.add_child(l)
	var foot := Line2D.new()
	foot.points = PackedVector2Array([Vector2(380, 320), Vector2(580, 320)])
	foot.width = 1
	foot.default_color = Color(1, 0.85, 0.3)
	n.add_child(foot)
	return n


## Draws an outline box whose bottom-centre sits at origin + offset.
func _box(parent: Node, origin: Vector2, size: Vector2, offset: Vector2, col: Color) -> void:
	var l := Line2D.new()
	var tl := origin + offset + Vector2(-size.x / 2.0, -size.y)
	l.points = PackedVector2Array([tl, tl + Vector2(size.x, 0), tl + size, tl + Vector2(0, size.y), tl])
	l.width = 1
	l.default_color = col
	parent.add_child(l)
