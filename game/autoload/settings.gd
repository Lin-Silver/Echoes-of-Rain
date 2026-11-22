extends Node
## Player-facing settings persisted to user://settings.cfg (separate from game saves).

signal changed(key: String)

const REAL_PATH := "user://settings.cfg"
const SUPPORTED_LOCALES := ["en", "zh_CN"]

var values := {
	"locale": "en",
	"quest_tracker": true,
	"map_markers": true,
	"rain_density": 1.0,
	"screen_shake": true,
	"master_volume": 0.8,
	"music_volume": 0.8,
	"ambience_volume": 0.8,
	"sfx_volume": 0.8,
	"ui_volume": 0.8,
	"mute": false,
	"ai_enabled": true,
	"gateway_url": "http://127.0.0.1:8787",
	"difficulty": "standard",
}


## Fixed in the build, not player settings (R20): never read from or written
## to settings.cfg, so a value stored by an older version is ignored. Tests may
## still set them in memory. Difficulty is Standard only (user decision
## 2026-11-19): no settings row, no other value.
const FIXED_KEYS := ["gateway_url", "difficulty"]

## Tests use a sandboxed settings file and never read or write the player's.
var path := REAL_PATH


func _ready() -> void:
	if TestSandbox.active():
		use_sandbox()
		return
	load_settings()


func use_sandbox() -> void:
	TestSandbox.force()
	path = TestSandbox.root().path_join("settings.cfg")
	DirAccess.make_dir_recursive_absolute(TestSandbox.root())


func get_value(key: String, default_value: Variant = null) -> Variant:
	return values.get(key, default_value)


func set_value(key: String, value: Variant) -> void:
	if key == "locale" and not SUPPORTED_LOCALES.has(value):
		push_warning("Unsupported locale: %s" % value)
		return
	values[key] = value
	save_settings()
	changed.emit(key)


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return
	for key in values.keys():
		if FIXED_KEYS.has(key):
			continue
		if cfg.has_section_key("settings", key):
			var v: Variant = cfg.get_value("settings", key)
			if typeof(v) == typeof(values[key]) or (typeof(values[key]) == TYPE_FLOAT and typeof(v) == TYPE_INT):
				values[key] = v
	if not SUPPORTED_LOCALES.has(values["locale"]):
		values["locale"] = "en"


func save_settings() -> void:
	var cfg := ConfigFile.new()
	for key in values.keys():
		if not FIXED_KEYS.has(key):
			cfg.set_value("settings", key, values[key])
	cfg.save(path)
