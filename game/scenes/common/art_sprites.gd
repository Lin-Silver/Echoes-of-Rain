class_name ArtSprites
extends RefCounted
## Loads the formal sprite art (game/assets/art, docs/art/Animation_Integration_Spec.md §3)
## into Godot animations. A manifest gives `frame_size` in WORLD units and
## `density` source pixels per world unit: frames are cut on the source grid
## and drawn at 1 / density, so collision, hit boxes and positions stay in
## world units. Callers keep their placeholder when a set is missing.

const ROOT := "res://assets/art"
static var _manifests := {}
static var _frames := {}


## The manifest of a sprite or VFX folder, or {} when there is none.
static func manifest(dir: String) -> Dictionary:
	if _manifests.has(dir):
		return _manifests[dir]
	var m := {}
	var path := dir.path_join("manifest.json")
	if FileAccess.file_exists(path):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if parsed is Dictionary and parsed.has("frame_size") and parsed.has("animations"):
			m = parsed
	_manifests[dir] = m
	return m


static func density(m: Dictionary) -> int:
	return maxi(int(m.get("density", 1)), 1)


## Frames for every animation in a manifest whose strip exists. Animations
## keep their manifest names, fps and loop flags.
static func frames(dir: String) -> SpriteFrames:
	if _frames.has(dir):
		return _frames[dir]
	var m := manifest(dir)
	if m.is_empty():
		return null
	var d := density(m)
	var fw := int(m["frame_size"][0]) * d
	var fh := int(m["frame_size"][1]) * d
	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	for anim in m["animations"].keys():
		var def: Dictionary = m["animations"][anim]
		var path := dir.path_join(String(def.get("file", "")))
		if not ResourceLoader.exists(path):
			continue
		var tex: Texture2D = load(path)
		var n := int(def.get("frames", 1))
		if tex.get_width() != fw * n or tex.get_height() != fh:
			push_warning("Art strip %s is %dx%d, expected %dx%d" % [path, tex.get_width(), tex.get_height(), fw * n, fh])
			continue
		sf.add_animation(anim)
		sf.set_animation_speed(anim, float(def.get("fps", 10)))
		sf.set_animation_loop(anim, bool(def.get("loop", false)))
		for i in n:
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2(i * fw, 0, fw, fh)
			sf.add_frame(anim, at)
	if sf.get_animation_names().is_empty():
		return null
	_frames[dir] = sf
	return sf


## An AnimatedSprite2D for a folder, feet on the parent's origin (anchor
## feet_bottom_center), or null when the art is missing.
static func sprite(dir: String) -> AnimatedSprite2D:
	var sf := frames(dir)
	if sf == null:
		return null
	var m := manifest(dir)
	var s := AnimatedSprite2D.new()
	s.sprite_frames = sf
	s.scale = Vector2.ONE / float(density(m))
	s.position = Vector2(0, -float(m["frame_size"][1]) / 2.0)
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.set_meta("art_dir", dir)
	return s


## Seconds an animation lasts at its own fps (0 when unknown).
static func duration(dir: String, anim: String) -> float:
	var def: Dictionary = manifest(dir).get("animations", {}).get(anim, {})
	if def.is_empty():
		return 0.0
	return float(def.get("frames", 1)) / maxf(float(def.get("fps", 10)), 0.001)


## One VFX strip (a file inside a VFX folder) as a one-shot additive sprite,
## or null. The folder's manifest supplies frame size, density and fps for the
## animation whose file matches.
static func vfx(path: String) -> AnimatedSprite2D:
	var dir := path.get_base_dir()
	var m := manifest(dir)
	if m.is_empty():
		return null
	var anim := ""
	for a in m["animations"].keys():
		if dir.path_join(String(m["animations"][a].get("file", ""))) == path:
			anim = a
			break
	if anim == "":
		return null
	var s := sprite(dir)
	if s == null or not s.sprite_frames.has_animation(anim):
		return null
	s.sprite_frames.set_animation_loop(anim, false)
	s.animation = anim
	if String(m.get("blend", m["animations"][anim].get("blend", ""))) == "add":
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		s.material = mat
	return s
