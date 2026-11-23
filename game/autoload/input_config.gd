extends Node
## Registers the default input map at startup (supports later remapping).
## Key layout follows GDD §3 draft with the J/L conflict resolved:
## J = attack, L = journal.

const DEFAULTS := {
	"move_left": [KEY_A, KEY_LEFT],
	"move_right": [KEY_D, KEY_RIGHT],
	"move_up": [KEY_W, KEY_UP],
	"move_down": [KEY_S, KEY_DOWN],
	"jump": [KEY_SPACE],
	"attack": [KEY_J, "mouse_left"],
	"dodge": [KEY_SHIFT, KEY_K],
	"skill_1": [KEY_1],
	"skill_2": [KEY_2],
	"skill_3": [KEY_3],
	"ultimate": [KEY_4, KEY_R],
	"block": [KEY_Q],
	"interact": [KEY_E],
	"inventory": [KEY_TAB],
	"map": [KEY_M],
	"journal": [KEY_L],
	"quests": [KEY_O],
	"pause": [KEY_ESCAPE],
	"ui_advance": [KEY_ENTER, KEY_KP_ENTER, KEY_E, KEY_SPACE, "mouse_left"],
}


## Web: kept alive while the browser holds the blur listeners.
var _js_blur: JavaScriptObject


func _ready() -> void:
	for action in DEFAULTS.keys():
		if InputMap.has_action(action):
			InputMap.action_erase_events(action)
		else:
			InputMap.add_action(action, 0.2)
		for binding in DEFAULTS[action]:
			InputMap.action_add_event(action, _make_event(binding))
	if OS.has_feature("web"):
		_js_blur = JavaScriptBridge.create_callback(func(_args: Array) -> void: release_held_keys())
		JavaScriptBridge.get_interface("window").addEventListener("blur", _js_blur)
		var canvas: Variant = JavaScriptBridge.get_interface("document").getElementById("canvas")
		if canvas != null:
			canvas.addEventListener("blur", _js_blur)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		release_held_keys()


## R21: a key released while the game did not have focus (Alt+Tab, a click
## outside the game) never reaches it. Forget every held key on focus loss, so
## Alt cannot stay "held" (pointer out, clicks not attacking) and Lian does
## not keep running.
func release_held_keys() -> void:
	var keys: Array = [KEY_ALT, KEY_SHIFT, KEY_CTRL, KEY_META]
	for action in DEFAULTS.keys():
		for b in DEFAULTS[action]:
			if typeof(b) == TYPE_INT and not keys.has(b):
				keys.append(b)
	for k in keys:
		if Input.is_key_pressed(k) or Input.is_physical_key_pressed(k):
			var e := InputEventKey.new()
			e.keycode = k
			e.physical_keycode = k
			e.pressed = false
			Input.parse_input_event(e)
	Input.flush_buffered_events()
	for a in InputMap.get_actions():
		if Input.is_action_pressed(a):
			Input.action_release(a)


func _make_event(binding: Variant) -> InputEvent:
	if typeof(binding) == TYPE_STRING and binding == "mouse_left":
		var mb := InputEventMouseButton.new()
		mb.button_index = MOUSE_BUTTON_LEFT
		return mb
	var ev := InputEventKey.new()
	ev.physical_keycode = binding
	return ev


## Human-readable key label for prompts, e.g. "E".
func key_label(action: String) -> String:
	for ev in InputMap.action_get_events(action):
		if ev is InputEventKey:
			return OS.get_keycode_string(ev.physical_keycode)
	return "?"
