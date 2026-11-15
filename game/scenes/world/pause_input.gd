extends Node
## Keeps global keys (Esc / L / Tab) working while the tree is paused, so the
## same key that opened the pause menu also closes it. Routes to the World.

var world: Node


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _unhandled_input(event: InputEvent) -> void:
	if world != null and world.has_method("handle_global_input"):
		world.handle_global_input(event)
