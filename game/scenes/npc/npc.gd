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
## A companion walks where Lian walks (down into the mine head too); other
## NPCs keep to the town's back trestle over it (area npc_walkways).
var follows_player := false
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


## R23 markers over the head: the story's next person gets a bobbing gold
## marker; anyone gets a small nameplate when Lian is close.
var _objective := false
## R25: the objective of a quest the player chose to track (not the main one).
var chosen_objective := false
var _mark_t := 0.0
var _plate: Label
const PLATE_RANGE := 110.0
## Each main character's colour (map badges and nameplates share it).
const COLORS := {"NPC_LING": Color("e8a3b4"), "NPC_QI": Color("9fc3e8"), "NPC_YAN": Color("e0a060"),
	"NPC_LI": Color("8fd0a0"), "NPC_GU": Color("c9b48a"), "NPC_CHE": Color("f0d070")}


static func color_of(id: String) -> Color:
	return COLORS.get(id, Color("e8e4d8"))


func set_objective(on: bool) -> void:
	if _objective != on:
		_objective = on
		queue_redraw()


func _draw() -> void:
	if not _objective:
		return
	var y := -86.0 + sin(_mark_t * 3.2) * 3.0
	var c := Color("f2c66b")
	draw_circle(Vector2(0, y), 11.0, Color(c, 0.18))
	var d := PackedVector2Array([Vector2(0, y - 9), Vector2(7, y), Vector2(0, y + 9), Vector2(-7, y)])
	draw_colored_polygon(d, Color("2a2216"))
	var inner := PackedVector2Array([Vector2(0, y - 7), Vector2(5, y), Vector2(0, y + 7), Vector2(-5, y)])
	draw_colored_polygon(inner, c)
	draw_rect(Rect2(Vector2(-1, y - 4), Vector2(2, 5)), Color("2a2216"))
	draw_rect(Rect2(Vector2(-1, y + 2.5), Vector2(2, 2)), Color("2a2216"))


func _update_plate(delta: float) -> void:
	if _plate == null:
		_plate = Label.new()
		_plate.name = "Nameplate"
		_plate.text = WorldRegistry.npc(npc_id).get("name_key", npc_id)
		_plate.theme = UiTheme.theme
		_plate.add_theme_font_size_override("font_size", 11)
		_plate.add_theme_color_override("font_color", color_of(npc_id).lightened(0.25))
		_plate.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
		_plate.add_theme_constant_override("outline_size", 4)
		_plate.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_plate.modulate.a = 0.0
		_plate.z_index = 10
		add_child(_plate)
	var p := get_tree().get_first_node_in_group("player") as Node2D
	var near := p != null and p.global_position.distance_to(global_position) < PLATE_RANGE and not _is_speaking()
	_plate.modulate.a = move_toward(_plate.modulate.a, 1.0 if near else 0.0, delta * 5.0)
	_plate.visible = _plate.modulate.a > 0.01
	if _plate.visible:
		_plate.reset_size()
		_plate.position = Vector2(-_plate.size.x / 2.0, -(104.0 if _objective else 82.0))


func _process(delta: float) -> void:
	_mark_t += delta
	if _objective:
		queue_redraw()
	_update_plate(delta)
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
	# R25: the person a quest the player chose in the quest log leads to is one
	# step ahead of a door or sign beside them, so E reaches them first. (The
	# main story's people keep the authored order: the notice board before Ling.)
	interactable.priority_fn = func() -> int:
		return interactable.target_priority + (1 if chosen_objective else 0)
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
		position.y = area.ground_y_at(position.x) if follows_player else area.npc_ground_y_at(position.x)
