extends SceneTree
## Prints the directories Godot actually resolved for this launch (user data,
## config = editor settings, data), so a wrapper can refuse to run anything
## whose saves or editor settings would land outside the project's isolated
## folder. Usage: godot --headless --path game --script res://tests/print_paths.gd


func _init() -> void:
	print("PATHS user=", OS.get_user_data_dir(), " config=", OS.get_config_dir(), " data=", OS.get_data_dir())
	quit(0)
