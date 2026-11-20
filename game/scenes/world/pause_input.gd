extends Node
## Keeps global keys (Esc / L / Tab) working while the tree is paused, so the
## same key that opened the pause menu also closes it. Routes to the World.

var world: Node


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


## The read-only QA snapshot keeps updating while the game is paused (the
## World's own physics step does not run then).
func _process(_delta: float) -> void:
	if world != null and world.has_method("update_pointer"):
		world.update_pointer()
	if world != null and world.get("_qa_observe") and get_tree().paused and Engine.get_process_frames() % 4 == 0:
		world._publish_qa()


func _unhandled_input(event: InputEvent) -> void:
	if world != null and world.has_method("handle_global_input"):
		world.handle_global_input(event)
