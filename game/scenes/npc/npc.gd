class_name Npc
extends Node2D
## Visible NPC body. Walks along the area's ground profile toward location
## anchors when NpcDirector requests a validated MOVE step, then reports
## arrival. Location truth lives in GameState; this only animates it.

const WALK_SPEED := 70.0

var npc_id := ""
var area: Node = null
var interactable: Interactable
var _target_x := NAN
## A companion keeps pace with Lian (her run speed), other NPCs walk.
var speed_mult := 1.0
var _target_location := ""
var _sprite: AnimatedSprite2D


## Formal art: sprites/npc_<id> (idle, walk, talk; A-Che also idle_weak).
func art_dir() -> String:
	return ArtSprites.ROOT + "/sprites/npc_" + npc_id.trim_prefix("NPC_").to_lower()


## The strip for what this NPC is doing now.
func art_anim() -> String:
	var sf := _sprite.sprite_frames
	var a := "idle"
	if is_walking():
		a = "walk"
	elif _is_speaking():
		a = "talk"
	elif npc_id == "NPC_CHE" and not GameState.has_flag("CHE_ARRIVED_TOWN"):
		a = "idle_weak"  # trapped or just rescued, until he is home
	return a if sf.has_animation(a) else "idle"


func _is_speaking() -> bool:
	var box := get_tree().get_first_node_in_group("dialogue_box")
	return box != null and box.active and String(box.current_speaker) == npc_id


func _process(_delta: float) -> void:
	if _sprite != null and _sprite.has_meta("art_dir"):
		var a := art_anim()
		if _sprite.animation != a:
			_sprite.play(a)


func setup(id: String, sheet_path: String, area_node: Node) -> void:
	npc_id = id
	area = area_node
	var art := ArtSprites.sprite(art_dir())
	if art != null:
		_sprite = art
		_sprite.play("idle")
		add_child(_sprite)
		_add_interactable(id)
		return
	_sprite = AnimatedSprite2D.new()
	var sf := SpriteFrames.new()
	sf.set_animation_speed("default", 2.0)
	var tex: Texture2D = load(sheet_path)
	for i in 2:
		var at := AtlasTexture.new()
		at.atlas = tex
		at.region = Rect2(i * 48, 0, 48, 64)
		sf.add_frame("default", at)
	_sprite.sprite_frames = sf
	_sprite.position = Vector2(0, -32)
	_sprite.play("default")
	add_child(_sprite)
	_add_interactable(id)


func _add_interactable(id: String) -> void:
	interactable = Interactable.new()
	interactable.action_key = "ACT_TALK"
	interactable.label_key = WorldRegistry.npc(id).get("name_key", "")
	interactable.setup(40, 60)
	add_child(interactable)


func walk_to(location_id: String, x: float) -> void:
	_target_location = location_id
	_target_x = x


func is_walking() -> bool:
	return not is_nan(_target_x)


func _physics_process(delta: float) -> void:
	if is_nan(_target_x):
		return
	var dx := _target_x - position.x
	# Off-screen catch-up: an NPC who "went ahead" should not arrive long after
	# the player. On-screen movement stays at normal walking speed.
	var speed := WALK_SPEED * speed_mult
	var p := get_tree().get_first_node_in_group("player") as Node2D
	if p != null and absf(p.global_position.x - global_position.x) > 640.0:
		speed *= 5.0
	if absf(dx) <= speed * delta:
		position.x = _target_x
		_target_x = NAN
		NpcDirector.report_arrived(npc_id, _target_location)
	else:
		position.x += signf(dx) * speed * delta
		_sprite.flip_h = dx < 0
	if area != null and area.has_method("ground_y_at"):
		position.y = area.ground_y_at(position.x)
