class_name Interactable
extends Area2D
## A thing the player can use with the interact key. The owner decides what
## happens via the `handler` callable (receives this node and the player).

var action_key := "ACT_EXAMINE"
var label_key := ""
var enabled := true
## Among overlapping targets the highest priority wins, then the nearest.
## A companion walking at Lian's side yields to doors, pillars and devices.
var target_priority := 0
const PRIORITY_COMPANION := -1
## A usable travel pillar outranks people standing beside it (R15): the
## first E at a pillar that can take Lian somewhere opens the travel menu.
const PRIORITY_TRAVEL := 1
## Optional: the priority depends on game state (evaluated at each refresh).
var priority_fn: Callable
var handler: Callable
var _rect: RectangleShape2D


func setup(width: float, height: float) -> void:
	collision_layer = 2
	collision_mask = 0
	monitoring = false
	var shape := CollisionShape2D.new()
	_rect = RectangleShape2D.new()
	_rect.size = Vector2(width, height)
	shape.shape = _rect
	shape.position = Vector2(0, -height / 2.0)
	add_child(shape)


func set_width(width: float) -> void:
	if _rect != null:
		_rect.size.x = width


func interact(player: Node) -> void:
	if enabled and handler.is_valid():
		handler.call(self, player)


func prompt_text() -> String:
	var name_part := tr(action_key)
	if label_key != "":
		name_part = "%s %s" % [tr(action_key), tr(label_key)]
	return tr("PROMPT_INTERACT") % [InputConfig.key_label("interact"), name_part]


func priority() -> int:
	return int(priority_fn.call()) if priority_fn.is_valid() else target_priority
