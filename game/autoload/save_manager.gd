extends Node
## Browser-first local persistence via user:// (IndexedDB on Web).
## Write order: tmp -> verify -> rotate main to .bak -> rename tmp to main.
## Load falls back to the backup when the main file is corrupt.

signal saved(ok: bool, reason: String)
signal load_warning(text_key: String)

const DIR := "user://saves"
const MAIN := "user://saves/slot_1.json"
const BACKUP := "user://saves/slot_1.bak.json"
const TMP := "user://saves/slot_1.tmp.json"
const AUTOSAVE_MIN_INTERVAL := 2.0

var autosave_enabled := true
var _pending_reason := ""
var _last_save_time := -100.0
var last_error := ""


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(DIR)


func _process(_delta: float) -> void:
	if _pending_reason != "" and _now() - _last_save_time >= AUTOSAVE_MIN_INTERVAL:
		var r := _pending_reason
		_pending_reason = ""
		save_game(r)


func request_autosave(reason: String) -> void:
	if autosave_enabled:
		_pending_reason = reason


func has_save() -> bool:
	return FileAccess.file_exists(MAIN) or FileAccess.file_exists(BACKUP)


func is_persistent() -> bool:
	return OS.is_userfs_persistent()


func save_game(reason: String = "manual") -> bool:
	_last_save_time = _now()
	var text := SaveCodec.encode(GameState.data)
	if not _write(TMP, text):
		return _report(false, reason, "write_failed")
	# Verify what actually landed on disk before replacing the main slot.
	var check := SaveCodec.decode(_read(TMP))
	if not check["ok"]:
		return _report(false, reason, "verify_failed:" + String(check["error"]))
	if FileAccess.file_exists(MAIN):
		if FileAccess.file_exists(BACKUP):
			DirAccess.remove_absolute(BACKUP)
		DirAccess.rename_absolute(MAIN, BACKUP)
	if DirAccess.rename_absolute(TMP, MAIN) != OK:
		return _report(false, reason, "rename_failed")
	return _report(true, reason, "")


## Returns { ok, error, used_backup, migrated_from }.
func load_game() -> Dictionary:
	var main := SaveCodec.decode(_read(MAIN)) if FileAccess.file_exists(MAIN) else {"ok": false, "error": "no_main"}
	if main["ok"]:
		GameState.load_state(main["state"])
		return {"ok": true, "error": "", "used_backup": false, "migrated_from": main["migrated_from"]}
	var bak := SaveCodec.decode(_read(BACKUP)) if FileAccess.file_exists(BACKUP) else {"ok": false, "error": "no_backup"}
	if bak["ok"]:
		GameState.load_state(bak["state"])
		load_warning.emit("SAVE_RESTORED_FROM_BACKUP")
		return {"ok": true, "error": String(main["error"]), "used_backup": true, "migrated_from": bak["migrated_from"]}
	return {"ok": false, "error": String(main["error"]), "used_backup": false, "migrated_from": -1}


func export_text() -> String:
	return SaveCodec.encode(GameState.data)


## Validates an imported save; on success it replaces the current slot.
func import_text(text: String) -> Dictionary:
	var r := SaveCodec.decode(text)
	if not r["ok"]:
		return {"ok": false, "error": r["error"]}
	GameState.load_state(r["state"])
	var ok := save_game("import")
	return {"ok": ok, "error": "" if ok else last_error}


func delete_all() -> void:
	for p in [MAIN, BACKUP, TMP]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)


func _report(ok: bool, reason: String, err: String) -> bool:
	last_error = err
	if not ok:
		push_warning("Save failed (%s): %s" % [reason, err])
	saved.emit(ok, reason)
	return ok


func _write(path: String, text: String) -> bool:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(text)
	f.close()
	return true


func _read(path: String) -> String:
	var f := FileAccess.open(path, FileAccess.READ)
	return "" if f == null else f.get_as_text()


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0
