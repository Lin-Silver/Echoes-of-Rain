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


## --- Props and buildings ------------------------------------------------------

## The art folder for a placeholder sprite name ("placeholder_prop_chest.png"
## -> props/chest, "placeholder_building_library.png" -> buildings/library).
static func dir_for_placeholder(sprite_name: String) -> String:
	var stem := sprite_name.get_basename()
	if stem.begins_with("placeholder_prop_"):
		return ROOT + "/props/" + stem.trim_prefix("placeholder_prop_")
	if stem.begins_with("placeholder_building_"):
		return ROOT + "/buildings/" + stem.trim_prefix("placeholder_building_")
	return ""


## States that mean "not lit" (the glow layer stays off).
const DARK_STATES := ["inactive", "off", "untuned", "closed"]


## A prop or building: Body (one state strip) and, when the set has one, an
## additive Glow. Bottom centre on the origin. null when the art is missing.
static func prop(dir: String, state: String = "") -> Node2D:
	if dir == "":
		return null
	var sf := frames(dir)
	if sf == null:
		return null
	var m := manifest(dir)
	var n := Node2D.new()
	n.name = "Art"
	n.set_meta("art_dir", dir)
	for part in ["Body", "Glow"]:
		if part == "Glow" and not sf.has_animation("glow"):
			continue
		var s := AnimatedSprite2D.new()
		s.name = part
		s.sprite_frames = sf
		s.scale = Vector2.ONE / float(density(m))
		s.position = Vector2(0, -float(m["frame_size"][1]) / 2.0)
		s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		if part == "Glow":
			var mat := CanvasItemMaterial.new()
			mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
			s.material = mat
			s.play("glow")
		n.add_child(s)
	set_prop_state(n, state)
	return n


## Shows `state` if the set has it, else its resting strip.
static func set_prop_state(n: Node2D, state: String) -> void:
	var body: AnimatedSprite2D = n.get_node("Body")
	var sf := body.sprite_frames
	var a := state
	if a == "" or not sf.has_animation(a):
		a = ""
		for c in ["idle", "body", "loop", "closed", "off", "inactive", "untuned"]:
			if sf.has_animation(c):
				a = c
				break
		if a == "":
			for c in sf.get_animation_names():
				if c != "glow":
					a = c
					break
	if body.animation != a or not body.is_playing():
		body.play(a)
	n.set_meta("art_state", a)
	if n.has_node("Glow"):
		(n.get_node("Glow") as CanvasItem).visible = not DARK_STATES.has(a)


## --- Effects ---------------------------------------------------------------------

## An effect from vfx/<set> centred on `at` (in the parent's space). One-shot
## strips free themselves when done; looping ones stay until freed. null when
## the art is missing (the game then simply shows no effect).
static func burst(parent: Node, set: String, anim: String, at: Vector2, flip: bool = false, size: float = 1.0, z: int = 4) -> AnimatedSprite2D:
	if parent == null or not is_instance_valid(parent):
		return null
	var dir := ROOT + "/vfx/" + set
	var sf := frames(dir)
	if sf == null or not sf.has_animation(anim):
		return null
	var m := manifest(dir)
	var s := AnimatedSprite2D.new()
	s.name = "Fx_" + anim
	s.sprite_frames = sf
	s.scale = Vector2.ONE * size / float(density(m))
	s.position = at
	s.flip_h = flip
	s.z_index = z
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if String(m.get("blend", "")) == "add":
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		s.material = mat
	if not sf.get_animation_loop(anim):
		s.animation_finished.connect(s.queue_free)
	parent.add_child(s)
	s.play(anim)
	return s


## --- Interface ---------------------------------------------------------------------

static var _halves := {}


## A 2x-density UI image shown at its true size (halved with nearest), or null.
static func half_texture(path: String) -> Texture2D:
	if _halves.has(path):
		return _halves[path]
	var t: Texture2D = null
	if ResourceLoader.exists(path):
		var img: Image = (load(path) as Texture2D).get_image()
		if img != null:
			img.resize(maxi(img.get_width() / 2, 1), maxi(img.get_height() / 2, 1), Image.INTERPOLATE_NEAREST)
			t = ImageTexture.create_from_image(img)
	_halves[path] = t
	return t


## A 9-slice panel from ui/<name>.png with the margins in ui/<name>.json.
static func nine(name: String) -> StyleBoxTexture:
	var tex := half_texture(ROOT + "/ui/" + name + ".png")
	var json_path := ROOT + "/ui/" + name + ".json"
	if tex == null or not FileAccess.file_exists(json_path):
		return null
	var spec: Variant = JSON.parse_string(FileAccess.get_file_as_string(json_path))
	var mg: Dictionary = spec.get("margins", {}) if spec is Dictionary else {}
	var d := float(spec.get("density", 2)) if spec is Dictionary else 2.0
	var sb := StyleBoxTexture.new()
	sb.texture = tex
	for side in [[SIDE_LEFT, "left"], [SIDE_RIGHT, "right"], [SIDE_TOP, "top"], [SIDE_BOTTOM, "bottom"]]:
		var m := float(mg.get(side[1], 16)) / d
		sb.set_texture_margin(side[0], m)
		sb.set_content_margin(side[0], m + 2.0)
	return sb


## A 32 px icon (ui/icons/<kind>/<id>.png, 64 px source), or null.
static func icon(kind: String, id: String) -> Texture2D:
	return half_texture(ROOT + "/ui/icons/%s/%s.png" % [kind, id])
