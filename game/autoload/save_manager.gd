extends Node
## Browser-first local persistence via user:// (IndexedDB on Web).
## Write order: tmp -> verify -> rotate main to .bak -> rename tmp to main,
## with rollback if a rename fails. Load falls back to the backup when the
## main file is corrupt. Imports are validated and written to disk BEFORE they
## replace the running game, so a bad or unwritable import changes nothing.
## Test entry points are redirected to a per-process sandbox (TestSandbox).

signal saved(ok: bool, reason: String)
signal load_warning(text_key: String)
## Web: "checking" -> "ok" | "failed" for the copy the browser really stored.
signal persist_changed(state: String)

const AUTOSAVE_MIN_INTERVAL := 2.0

var dir := "user://saves"
var main_path := "user://saves/slot_1.json"
var backup_path := "user://saves/slot_1.bak.json"
var tmp_path := "user://saves/slot_1.tmp.json"
var sandboxed := false
var autosave_enabled := true
var last_error := ""
## Test-only fault injection: "write" or "rename" fails the next save.
var fail_next := ""
var _pending_reason := ""
var _last_save_time := -100.0
var _held := false

## Web persistence check. On the Web, user:// is in memory and Godot syncs it
## to IndexedDB afterwards, reporting a failed sync only to the console. So
## after each save the game reads its own slot back from IndexedDB (read
## only) and compares the SHA-256 of the stored bytes with what it wrote; if
## the browser did not store it, the player is told and the save is retried.
## A retry rewrites exactly the text that failed (a snapshot), never the live
## state; a newer save or import replaces that snapshot; abandoning it
## restores the in-memory slot files to the last version known to be stored.
## The check runs while the game is paused (pause menu, decisive saves).
const PERSIST_RETRY_SEC := 5.0
var persist_check := OS.has_feature("web")
var persist_state := ""        # "" | "checking" | "ok" | "failed"
## What the check is about: "save" or "import" (the player sees different text).
var check_reason := ""
## Test hook: Callable(path, sha) -> "checking" | "ok" | "failed" (replaces the browser check).
var persist_probe: Callable
var _written_sha := ""
var _pending_text := ""   # the text being verified / retried (snapshot)
var _stored_main := ""    # last main-slot text known to be stored ("" = no main slot)
var _stored_bak := ""     # the backup text that went with it ("" = no backup)
## What the store holds before anything unverified was written:
## "known" (_stored_* describe it, "" meaning confirmed absent) or "unknown"
## (a slot file existed but could not be read). Captured when the slot
## directory is set, i.e. at start-up, when the Web build's in-memory files
## have just been filled from IndexedDB; updated by every verified save/load.
var baseline := "unknown"
var _gen := 0             # check generation: late answers of older checks are ignored
var _persist_retry_at := -1.0
var _persist_next_poll := 0.0
var _pclock := 0.0  # frame time (not wall clock): polls and retries follow the game's own time


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # the persistence check must not stop while paused
	if TestSandbox.active():
		use_sandbox()
	else:
		_set_dir("user://saves")


## Redirects every path to this process's test sandbox (idempotent).
func use_sandbox() -> void:
	TestSandbox.force()
	sandboxed = true
	_set_dir(TestSandbox.root().path_join("saves"))


func _set_dir(d: String) -> void:
	dir = d
	main_path = d.path_join("slot_1.json")
	backup_path = d.path_join("slot_1.bak.json")
	tmp_path = d.path_join("slot_1.tmp.json")
	DirAccess.make_dir_recursive_absolute(d)
	capture_baseline()


## Records what the slot files hold right now as the stored baseline.
func capture_baseline() -> void:
	var ok := true
	_stored_main = ""
	_stored_bak = ""
	if FileAccess.file_exists(main_path):
		_stored_main = _read(main_path)
		ok = ok and _stored_main != ""
	if FileAccess.file_exists(backup_path):
		_stored_bak = _read(backup_path)
		ok = ok and _stored_bak != ""
	baseline = "known" if ok else "unknown"


func _process(delta: float) -> void:
	_pclock += delta
	_persist_tick()
	if _held or get_tree().paused:
		return  # autosaves wait for unpaused play
	if _pending_reason != "" and _now() - _last_save_time >= AUTOSAVE_MIN_INTERVAL:
		var r := _pending_reason
		_pending_reason = ""
		save_game(r)


func request_autosave(reason: String) -> void:
	if autosave_enabled and not _held:
		_pending_reason = reason


## Decisive saves (Boss victory, resolution): drop any queued autosave and
## block new ones until released, so only the decisive save itself (or, if the
## player abandons, nothing) reaches the disk. Waiting at the failure prompt
## can then never change what retry or "title without saving" means.
func hold_autosaves() -> void:
	_held = true
	_pending_reason = ""


func release_autosaves() -> void:
	_held = false
	_pending_reason = ""


func autosaves_held() -> bool:
	return _held


func pending_autosave() -> String:
	return _pending_reason


func has_save() -> bool:
	return FileAccess.file_exists(main_path) or FileAccess.file_exists(backup_path)


func is_persistent() -> bool:
	return not force_not_persistent and OS.is_userfs_persistent()


func _checks() -> bool:
	return persist_probe.is_valid() or (persist_check and is_persistent())


## Web, and the platform reports that user:// is not kept (private mode,
## blocked storage): a save exists for this session only, never "stored".
var force_not_persistent := false  # test hook
func session_only() -> bool:
	return not persist_probe.is_valid() and persist_check and not is_persistent()


func save_game(reason: String = "manual") -> bool:
	_last_save_time = _now()
	var text := SaveCodec.encode(GameState.data)
	var err := _write_text(text)
	if err == "":
		if session_only():
			check_reason = "save"
			_set_persist("session")
		elif _checks():
			_start_persist_check(text, "save")
		else:
			_mark_stored(text)
	return _report(err == "", reason, err)


## Saves and, on the Web, waits for the browser's stored copy to be verified.
## true only when the save is really kept. The game stays paused meanwhile
## where the caller pauses it; this keeps polling while paused.
func save_and_confirm(reason: String) -> bool:
	if not save_game(reason):
		return false
	while persist_state == "checking":
		await get_tree().process_frame
	return persist_state != "failed" and persist_state != "session"


## The player leaves without keeping the unverified save (e.g. "title without
## saving"): no retry may write it later, and the in-memory slot files go back
## to the last version known to be stored, so a later sync cannot persist the
## abandoned events and Continue cannot load them.
##   known, a stored slot   -> main and backup go back to it;
##   known, no stored slot  -> the slot files are removed (Continue is off);
##   unknown                -> the abandoned main is removed, the backup (the
##                             version before it) is left for Continue.
func abandon_unsaved() -> void:
	_gen += 1
	_persist_retry_at = -1.0
	var abandoned := _pending_text
	_pending_text = ""
	_pending_reason = ""  # a queued autosave would re-encode the abandoned state
	_remove(tmp_path)
	if abandoned != "":
		if baseline == "known":
			_put(main_path, _stored_main)
			_put(backup_path, _stored_bak)
		elif _read(main_path) == abandoned:
			_remove(main_path)
	_set_persist("")


func stored_main_text() -> String:
	return _stored_main


## Writes text to path, or removes the file when text is "" (confirmed absent).
func _put(path: String, text: String) -> void:
	if text == "":
		_remove(path)
	elif _read(path) != text:
		_write(path, text)


func _mark_stored(text: String) -> void:
	_stored_main = text
	_stored_bak = _read(backup_path) if FileAccess.file_exists(backup_path) else ""
	baseline = "known"


func _start_persist_check(text: String, why: String) -> void:
	_gen += 1
	_pending_text = text
	check_reason = why
	_set_persist("checking")
	_persist_retry_at = -1.0
	_persist_next_poll = _pclock + 0.25
	if not persist_probe.is_valid() and OS.has_feature("web"):
		JavaScriptBridge.eval(_PERSIST_JS % [JSON.stringify(ProjectSettings.globalize_path(main_path)), JSON.stringify(_written_sha), _gen], true)


func _persist_status() -> String:
	if persist_probe.is_valid():
		return String(persist_probe.call(main_path, _written_sha))
	if OS.has_feature("web"):
		# Only the answer of THIS check counts (a late answer of an older one is ignored).
		return String(JavaScriptBridge.eval("(window.__eor_persist && window.__eor_persist.gen === %d) ? window.__eor_persist.status : 'checking'" % _gen, true))
	return "ok"


func _persist_tick() -> void:
	if persist_state == "checking" and _pclock >= _persist_next_poll:
		_persist_next_poll = _pclock + 0.25
		var st := _persist_status()
		if st == "ok":
			_mark_stored(_pending_text)
			_pending_text = ""
			_set_persist("ok")
		elif st == "failed":
			_set_persist("failed")
			push_warning("Save not stored by the browser (IndexedDB); retrying in %.0f s" % PERSIST_RETRY_SEC)
			_persist_retry_at = _pclock + PERSIST_RETRY_SEC
	elif persist_state == "failed" and _persist_retry_at > 0.0 and _pclock >= _persist_retry_at:
		_retry()


## Rewrites the snapshot that failed (not the live state: events committed
## since - or held back for a decisive save - are not slipped in). A retry
## whose own write fails schedules the next one; recovery never stops.
func _retry() -> void:
	_persist_retry_at = -1.0
	if _pending_text == "":
		return
	var err := _write_text(_pending_text)
	_report(err == "", "persist_retry", err)
	if err == "":
		_start_persist_check(_pending_text, check_reason)
	else:
		_persist_retry_at = _pclock + PERSIST_RETRY_SEC


func _set_persist(st: String) -> void:
	if st != persist_state:
		persist_state = st
		persist_changed.emit(st)


## Polls IndexedDB ('/userfs', store FILE_DATA, key = the slot's absolute path)
## until the stored bytes hash to what was written, for up to ~5 s.
const _PERSIST_JS := """(function (path, want, gen) {
  const st = window.__eor_persist = {status: 'checking', gen: gen};
  let n = 0;
  const hex = b => Array.from(new Uint8Array(b)).map(x => x.toString(16).padStart(2, '0')).join('');
  function again() { if (st !== window.__eor_persist) return; if (++n >= 18) st.status = 'failed'; else setTimeout(poll, 300); }
  function poll() {
    if (st !== window.__eor_persist) return;
    let r;
    try { r = indexedDB.open('/userfs'); } catch (e) { again(); return; }
    r.onerror = again;
    r.onsuccess = function (e) {
      const db = e.target.result; let g;
      try { g = db.transaction(['FILE_DATA'], 'readonly').objectStore('FILE_DATA').get(path); } catch (err) { db.close(); again(); return; }
      g.onerror = function () { db.close(); again(); };
      g.onsuccess = function () {
        db.close();
        const v = g.result;
        if (!v || !v.contents) { again(); return; }
        crypto.subtle.digest('SHA-256', v.contents).then(function (h) { if (hex(h) === want) st.status = 'ok'; else again(); }, again);
      };
    };
  }
  setTimeout(poll, 200);
})(%s, %s, %d);"""


## Writes a state to the slot transactionally. Returns "" or an error code.
## On any failure the previous main and backup files are left as they were.
func _write_state(state: Dictionary) -> String:
	return _write_text(SaveCodec.encode(state))


func _write_text(text: String) -> String:
	_written_sha = text.sha256_text()
	if fail_next == "write" or not _write(tmp_path, text):
		fail_next = ""
		_remove(tmp_path)
		return "write_failed"
	var check := SaveCodec.decode(_read(tmp_path))
	if not check["ok"]:
		_remove(tmp_path)
		return "verify_failed:" + String(check["error"])
	var had_main := FileAccess.file_exists(main_path)
	var old_backup := _read(backup_path) if FileAccess.file_exists(backup_path) else ""
	if had_main:
		_remove(backup_path)
		if DirAccess.rename_absolute(main_path, backup_path) != OK:
			_restore_backup(old_backup)
			_remove(tmp_path)
			return "rotate_failed"
	var rename_err := ERR_CANT_CREATE if fail_next == "rename" else DirAccess.rename_absolute(tmp_path, main_path)
	fail_next = ""
	if rename_err != OK:
		# Roll back: previous main returns, previous backup is restored.
		if had_main:
			DirAccess.rename_absolute(backup_path, main_path)
			_restore_backup(old_backup)
		_remove(tmp_path)
		return "rename_failed"
	return ""


func _restore_backup(text: String) -> void:
	if text != "":
		_write(backup_path, text)


## Returns { ok, error, used_backup, migrated_from }. Never replaces the
## running game unless a slot decodes completely.
func load_game() -> Dictionary:
	var main_text := _read(main_path) if FileAccess.file_exists(main_path) else ""
	var main := SaveCodec.decode(main_text) if main_text != "" else {"ok": false, "error": "no_main"}
	if main["ok"]:
		GameState.load_state(main["state"])
		_mark_stored(main_text)  # what was loaded is what the store holds
		return {"ok": true, "error": "", "used_backup": false, "migrated_from": main["migrated_from"]}
	var bak := SaveCodec.decode(_read(backup_path)) if FileAccess.file_exists(backup_path) else {"ok": false, "error": "no_backup"}
	if bak["ok"]:
		GameState.load_state(bak["state"])
		load_warning.emit("SAVE_RESTORED_FROM_BACKUP")
		return {"ok": true, "error": String(main["error"]), "used_backup": true, "migrated_from": bak["migrated_from"]}
	return {"ok": false, "error": String(main["error"]), "used_backup": false, "migrated_from": -1}


func export_text() -> String:
	return SaveCodec.encode(GameState.data)


## Validates an imported save and writes it to the slot; only then does it
## replace the running game. Any failure leaves memory and disk untouched.
func import_text(text: String) -> Dictionary:
	var r := SaveCodec.decode(text)
	if not r["ok"]:
		return {"ok": false, "error": r["error"]}
	var itext := SaveCodec.encode(r["state"])
	var err := _write_text(itext)
	if err != "":
		_report(false, "import", err)
		return {"ok": false, "error": err}
	if session_only():
		check_reason = "import"
		_set_persist("session")
	elif _checks():
		_start_persist_check(itext, "import")  # replaces any snapshot still waiting
	else:
		_mark_stored(itext)
	GameState.load_state(r["state"])
	_report(true, "import", "")
	return {"ok": true, "error": ""}


## Deletes the slot files. Outside a sandbox this is only reachable from
## explicit player actions; tests can only ever delete their sandbox files.
func delete_all() -> void:
	for p in [main_path, backup_path, tmp_path]:
		_remove(p)
	capture_baseline()


func _remove(p: String) -> void:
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
