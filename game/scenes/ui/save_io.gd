class_name SaveIO
extends RefCounted
## User-visible export/import of the complete save.
## Web: browser download + <input type=file> picker via JavaScriptBridge.
## Desktop: writes to user://exports and imports through a FileDialog.

const EXPORT_NAME := "echoes_of_rain_save.json"

static var _js_callback: JavaScriptObject


## Returns a translated status message.
static func export_save() -> String:
	var text := SaveManager.export_text()
	if OS.has_feature("web"):
		JavaScriptBridge.download_buffer(text.to_utf8_buffer(), EXPORT_NAME, "application/json")
		return TranslationServer.translate("SAVE_EXPORTED_DOWNLOAD")
	DirAccess.make_dir_recursive_absolute("user://exports")
	var stamp := Time.get_datetime_string_from_system(false).replace(":", "-")
	var path := "user://exports/save_%s.json" % stamp
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return TranslationServer.translate("SAVE_FAILED")
	f.store_string(text)
	f.close()
	return TranslationServer.translate("SAVE_EXPORTED_TO") % ProjectSettings.globalize_path(path)


## Opens a picker; calls on_done(message: String, ok: bool) when finished.
static func import_save(host: Node, on_done: Callable) -> void:
	if OS.has_feature("web"):
		_js_callback = JavaScriptBridge.create_callback(func(args: Array) -> void:
			_finish_import(String(args[0]) if args.size() > 0 else "", on_done))
		JavaScriptBridge.eval("""
			window.eorPickSave = function(cb) {
				// One hidden input kept in the document (not detached) so the
				// browser treats it normally and test tools can target it.
				var old = document.getElementById('eor-import-input');
				if (old) { old.remove(); }
				var input = document.createElement('input');
				input.type = 'file';
				input.id = 'eor-import-input';
				input.accept = '.json,application/json';
				input.style.display = 'none';
				document.body.appendChild(input);
				input.onchange = function() {
					var file = input.files && input.files[0];
					if (!file) { cb(''); return; }
					if (file.size > 2 * 1024 * 1024) { cb(''); return; }
					var reader = new FileReader();
					reader.onload = function() { cb(String(reader.result)); };
					reader.onerror = function() { cb(''); };
					reader.readAsText(file);
				};
				input.click();
			};
		""", true)
		JavaScriptBridge.get_interface("window").eorPickSave(_js_callback)
		return
	var dlg := FileDialog.new()
	dlg.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	dlg.access = FileDialog.ACCESS_FILESYSTEM
	dlg.filters = PackedStringArray(["*.json ; Save files"])
	dlg.use_native_dialog = true
	dlg.file_selected.connect(func(path: String) -> void:
		var f := FileAccess.open(path, FileAccess.READ)
		_finish_import(f.get_as_text() if f else "", on_done)
		dlg.queue_free())
	dlg.canceled.connect(dlg.queue_free)
	host.add_child(dlg)
	dlg.popup_centered_ratio(0.6)


static func _finish_import(text: String, on_done: Callable) -> void:
	if text == "":
		on_done.call(TranslationServer.translate("SAVE_IMPORT_FAILED") % "empty", false)
		return
	var r := SaveManager.import_text(text)
	if r["ok"]:
		# Web: loaded for this session now; "survives a refresh" only once stored.
		var key := "SAVE_IMPORT_SESSION" if SaveManager.persist_state == "checking" else ("SAVE_IMPORT_SESSION_ONLY" if SaveManager.persist_state == "session" else "SAVE_IMPORT_OK")
		on_done.call(TranslationServer.translate(key), true)
	else:
		on_done.call(TranslationServer.translate("SAVE_IMPORT_FAILED") % r["error"], false)
