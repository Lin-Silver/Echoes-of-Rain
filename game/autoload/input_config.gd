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
	"pause": [KEY_ESCAPE],
	"ui_advance": [KEY_ENTER, KEY_KP_ENTER, KEY_E, KEY_SPACE, "mouse_left"],
}


func _ready() -> void:
	for action in DEFAULTS.keys():
		if InputMap.has_action(action):
			InputMap.action_erase_events(action)
		else:
			InputMap.add_action(action, 0.2)
		for binding in DEFAULTS[action]:
			InputMap.action_add_event(action, _make_event(binding))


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
