class_name TestSandbox
extends RefCounted
## Detects test entry points so saves and settings are redirected to a
## per-process scratch directory and the player's real slot/settings are never
## read, written or deleted. Detection is automatic (command line), so it does
## not depend on anyone setting APPDATA by hand:
##   * any scene or --script argument under res://tests/ or a tests/ folder
##   * environment variable EOR_TEST_SANDBOX=1
## Test scripts additionally call SaveManager.use_sandbox() themselves.

static var _forced := false


static func active() -> bool:
	if _forced or OS.get_environment("EOR_TEST_SANDBOX") == "1":
		return true
	for a in OS.get_cmdline_args():
		var s := String(a).replace("\\", "/")
		if s.begins_with("res://tests/") or s.contains("/game/tests/") or (s.contains("/tests/") and s.ends_with(".gd")):
			return true
	return false


static func force() -> void:
	_forced = true


static func root() -> String:
	return "user://test_sandbox/%d" % OS.get_process_id()


## Removes this process's sandbox directory (called when a test run ends).
static func cleanup() -> void:
	_remove_tree(root())


static func _remove_tree(path: String) -> void:
	var d := DirAccess.open(path)
	if d == null:
		return
	for f in d.get_files():
		d.remove(f)
	for sub in d.get_directories():
		_remove_tree(path.path_join(sub))
	DirAccess.remove_absolute(path)
