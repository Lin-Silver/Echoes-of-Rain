extends Node
## Localization: loads UI strings and dialogue lines from JSON data into
## TranslationServer so tr(key) works everywhere. Default locale is English.
## Data format: { "KEY": { "en": "...", "zh_CN": "..." } } for UI, and dialogue
## files with "lines": { "C02-01": { "speaker": "NPC_LING", "en": "...", "zh_CN": "..." } }.

signal locale_changed(locale: String)

const UI_FILE := "res://data/i18n/ui.json"
const DIALOGUE_DIR := "res://data/dialogue"

## line_id -> { speaker, en, zh_CN, ... }
var lines := {}
## scene_id -> sequence dictionary
var sequences := {}
var _translations := {}


func _ready() -> void:
	for locale in Settings.SUPPORTED_LOCALES:
		var t := Translation.new()
		t.locale = locale
		_translations[locale] = t
	_load_table(UI_FILE)
	_load_dialogue_dir()
	for t in _translations.values():
		TranslationServer.add_translation(t)
	apply_locale(Settings.get_value("locale", "en"))
	Settings.changed.connect(_on_setting_changed)


func apply_locale(locale: String) -> void:
	TranslationServer.set_locale(locale)
	locale_changed.emit(locale)


func current_locale() -> String:
	return TranslationServer.get_locale()


## Returns the localized text of a dialogue line id, or the id when missing.
func line_text(line_id: String) -> String:
	return tr(line_id)


func line_speaker(line_id: String) -> String:
	return String(lines.get(line_id, {}).get("speaker", ""))


func has_line(line_id: String) -> bool:
	return lines.has(line_id)


func _on_setting_changed(key: String) -> void:
	if key == "locale":
		apply_locale(Settings.get_value("locale", "en"))


func _load_table(path: String) -> void:
	var data: Variant = _read_json(path)
	if typeof(data) != TYPE_DICTIONARY:
		push_error("Loc: cannot read %s" % path)
		return
	for key in data.keys():
		_add_entry(key, data[key])


func _load_dialogue_dir() -> void:
	var dir := DirAccess.open(DIALOGUE_DIR)
	if dir == null:
		push_error("Loc: dialogue dir missing")
		return
	var files := dir.get_files()
	files.sort()
	for f in files:
		# Exported builds may list remapped names; accept .json only.
		if not f.ends_with(".json"):
			continue
		var data: Variant = _read_json(DIALOGUE_DIR + "/" + f)
		if typeof(data) != TYPE_DICTIONARY:
			push_error("Loc: bad dialogue file %s" % f)
			continue
		var file_lines: Dictionary = data.get("lines", {})
		for id in file_lines.keys():
			if lines.has(id):
				push_error("Loc: duplicate line id %s" % id)
			lines[id] = file_lines[id]
			_add_entry(id, file_lines[id])
		var file_sequences: Dictionary = data.get("sequences", {})
		for sid in file_sequences.keys():
			sequences[sid] = file_sequences[sid]


func _add_entry(key: String, entry: Variant) -> void:
	if typeof(entry) != TYPE_DICTIONARY:
		return
	for locale in _translations.keys():
		var text: String = entry.get(locale, entry.get("en", key))
		_translations[locale].add_message(key, text)


static func _read_json(path: String) -> Variant:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return null
	return JSON.parse_string(f.get_as_text())
