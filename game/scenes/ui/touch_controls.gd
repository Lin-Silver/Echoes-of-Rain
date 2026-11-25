## TouchControls — player-control overlay for touch / mobile-web builds.
##
## Integration (game/scenes/world/world.gd, inside World._ready):
##     var tc: CanvasLayer = preload("res://scenes/ui/touch_controls.gd").new()
##     tc.world = self
##     if OS.has_feature("web"):
##         tc.touch_device_hint = DisplayServer.is_touchscreen_available()
##     add_child(tc)
##
## Design notes
## - Logical playfield is 960 x 540; every control is laid out in those
##   coordinates on a full-rect root under a layer-15 CanvasLayer.
## - Buttons are pure visual skins (mouse_filter = IGNORE). Real input is
##   read from InputEventScreenTouch / InputEventScreenDrag in _input and
##   translated into InputEventAction through Input.parse_input_event().
##   Normal engine action ownership (InputMap -> player) is preserved and
##   no parallel mouse-attack path is added; keyboard/desktop input is
##   never touched.
## - Each touch ID is tracked independently (up to _MAX_TOUCHES at once).
##   Dragging a touch out of the button that started it releases that
##   action. A normal finger release does NOT clear the player's pressed
##   edges, so a fast second finger (fast jump, follow-up action) still
##   works; edges are cleared only on cancelled touches, focus loss,
##   modal UI and world exit (i.e. _release_all() only).
## - The overlay is visible only while world is valid, not
##   world.ui_modal() (dialogue / menus, which run with get_tree().paused)
##   and either a touch device was hinted by World (touch_device_hint) or
##   a real touch event was seen (_saw_touch). PROCESS_MODE_ALWAYS keeps
##   reacting while paused.
## - Per-class buttons use world.player.combat.class_id ("WARRIOR",
##   "MAGE", "UNCHOSEN"): "block" is WARRIOR only; "skill_1/2/3" and
##   "ultimate" are WARRIOR/MAGE only.
## - Web builds only: a retained capture-phase DOM `touchcancel` listener on
##   the engine canvas runs `_release_all()`. The compiled engine folds a
##   cancelled touch into a plain release, so without the guard a holding
##   mage would fire its pending spell on that edge.

extends CanvasLayer

const _LAYOUT_SIZE := Vector2i(960, 540)
const _MAX_TOUCHES := 8

## World node, set by the integrator before add_child.
var world: Node = null
## Set by World._ready on web builds; a real touch event also enables the
## overlay via _saw_touch, so this hint is not required for the overlay to
## ever appear on a touch device.
var touch_device_hint := false

var _root: Control
var _buttons: Array = []             # entries: {node: Button, action: String}
var _touch_button: Dictionary = {}   # touch id (int) -> Button
var _touch_action: Dictionary = {}   # touch id (int) -> action name (String)
var _saw_touch := false
var _touch_canvas: JavaScriptObject
var _touch_cancel_callback: JavaScriptObject


func _ready() -> void:
	layer = 15
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = _build_root()
	_install_touchcancel_guard()


func _process(_delta: float) -> void:
	var want := false
	if _world_usable():
		want = not _ui_modal() and (touch_device_hint or _saw_touch)
		if want:
			_refresh_button_visibility()
		# Switch the HUD to its touch layout (no key hint, no menu row, the
		# skill bar centered). Guard the whole thing: during teardown the
		# world or its HUD may already be freed. The result stays a Variant
		# so the property write is dynamic (Hud owns touch_mode).
		var hud: Variant = _world_hud()
		if hud != null:
			hud.touch_mode = touch_device_hint or _saw_touch
	if _root.visible != want:
		_root.visible = want
		if not want:
			# Hiding the overlay (modal UI, world exit, ...) releases every
			# latched action so none survives the hidden state.
			_release_all()


## The world's HUD, or null if the world (or the HUD) is gone: _process runs
## with PROCESS_MODE_ALWAYS, so it can outlive the world during teardown.
func _world_hud() -> Variant:
	if not is_instance_valid(world):
		return null
	var hud: Variant = world.get("hud")
	return hud if is_instance_valid(hud) else null


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		_saw_touch = true
		if _root.visible:
			if t.pressed:
				_touch_down(t)
			else:
				# Release events also cover OS-cancelled touches
				# (t.cancel == true): drop the mapping and synthesize the
				# action release so nothing stays latched.
				_release_touch(t.index)
	elif event is InputEventScreenDrag:
		_drag_moved(event as InputEventScreenDrag)


func _notification(what: int) -> void:
	# Application / window focus loss: never leave an action latched.
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		_release_all()


func _exit_tree() -> void:
	_release_all()
	_remove_touchcancel_guard()


# ---------------------------------------------------------------- input


func _touch_down(t: InputEventScreenTouch) -> void:
	if _touch_button.size() >= _MAX_TOUCHES:
		return
	for entry in _buttons:
		var node: Button = entry.node
		if not node.visible:
			continue
		if not node.get_global_rect().has_point(t.position):
			continue
		if _touch_action.has(t.index):
			# One touch drives one action at a time.
			return
		var action: String = entry.action
		if _touch_action.values().has(action):
			return
		_touch_button[t.index] = node
		_touch_action[t.index] = action
		_set_button_feedback(node, true)
		_apply_action(action, true)
		return


func _drag_moved(d: InputEventScreenDrag) -> void:
	if not _touch_button.has(d.index):
		return
	var node: Control = _touch_button[d.index]
	if is_instance_valid(node) and not node.get_global_rect().has_point(d.position):
		# The drag left the button that started this touch: release it.
		_release_touch(d.index)


func _release_touch(id: int) -> void:
	var action: String = _touch_action.get(id, "")
	var node: Button = _touch_button.get(id, null)
	_touch_action.erase(id)
	_touch_button.erase(id)
	if is_instance_valid(node):
		_set_button_feedback(node, false)
	if action != "":
		_apply_action(action, false)
	# NOTE: a normal release intentionally does NOT clear the player's
	# pressed edges — a second finger must still be able to start a fast
	# jump / follow-up action. Edges are cleared only in _release_all().


func _release_all() -> void:
	# A touchcancel arriving while a mage holds attack/skill must not fire a
	# spell on the synthesized release edge: drop any pending charge first.
	var p: Variant = _player()
	if is_instance_valid(p) and is_instance_valid(p.combat):
		for a in _touch_action.values():
			if a == "attack" or a in ["skill_1", "skill_2", "skill_3"]:
				p.combat.cancel_touch_charge()
				break
	for id in _touch_action.keys():
		_release_touch(id)
	_clear_pressed_edges()


func _apply_action(action: String, pressed: bool) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = pressed
	ev.strength = 1.0 if pressed else 0.0
	Input.parse_input_event(ev)


func _set_button_feedback(node: Button, active: bool) -> void:
	node.add_theme_stylebox_override("normal", _skin(active))


func _clear_pressed_edges() -> void:
	var p: Variant = _player()
	if is_instance_valid(p) and p.has_method("clear_pressed_edges"):
		p.clear_pressed_edges()


func _install_touchcancel_guard() -> void:
	if not OS.has_feature("web"):
		return
	_touch_canvas = JavaScriptBridge.get_interface("document").getElementById("canvas")
	if _touch_canvas == null:
		return
	_touch_cancel_callback = JavaScriptBridge.create_callback(func(_args: Array) -> void: _release_all())
	_touch_canvas.addEventListener("touchcancel", _touch_cancel_callback, true)


func _remove_touchcancel_guard() -> void:
	if _touch_canvas != null and _touch_cancel_callback != null:
		_touch_canvas.removeEventListener("touchcancel", _touch_cancel_callback, true)
	_touch_canvas = null
	_touch_cancel_callback = null


# --------------------------------------------------------------- helpers


func _world_usable() -> bool:
	# world is typed Node; ui_modal() lives on the World script, so both
	# checks must go through dynamic Object API.
	return is_instance_valid(world) and world.has_method("ui_modal")


func _ui_modal() -> bool:
	if not _world_usable():
		return true
	var r: Variant = world.call("ui_modal")
	return r is bool and r


func _player() -> Variant:
	return world.get("player") if _world_usable() else null


func _class_id() -> String:
	var p: Variant = _player()
	if is_instance_valid(p):
		return p.combat.class_id
	return ""


func _action_available(action: String) -> bool:
	if not _world_usable() or not is_instance_valid(_player()):
		return false
	match action:
		"block":
			return _class_id() == "WARRIOR"
		"skill_1", "skill_2", "skill_3", "ultimate":
			return _class_id() in ["WARRIOR", "MAGE"]
		_:
			return true


func _refresh_button_visibility() -> void:
	for entry in _buttons:
		entry.node.visible = _action_available(entry.action)


func _pick(zh: String, en: String) -> String:
	return zh if TranslationServer.get_locale().begins_with("zh") else en


# ------------------------------------------------------------------ UI


func _build_root() -> Control:
	var root := Control.new()
	root.name = "TouchControlRoot"
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.custom_minimum_size = _LAYOUT_SIZE
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.visible = false
	add_child(root)
	_build_buttons(root)
	return root


func _build_buttons(root: Control) -> void:
	# Menu row, top-center below the HUD text and the boss bar (the upper-left
	# corner holds the HUD's area/quest lines). Bigger and roomier for a thumb.
	_add_button(root, "journal", "日志", "Journal", 320, 84, 58, 36, 15)
	_add_button(root, "quests", "任务", "Quests", 388, 84, 56, 36, 15)
	_add_button(root, "inventory", "物品", "Inventory", 454, 84, 66, 36, 15)
	_add_button(root, "map", "地图", "Map", 530, 84, 48, 36, 15)
	_add_button(root, "pause", "暂停", "Pause", 588, 84, 52, 36, 15)
	# Left d-pad cluster (exact InputMap move_* actions).
	_add_button(root, "move_left", "左", "Left", 16, 448, 64, 64, 18)
	_add_button(root, "move_down", "下", "Down", 88, 448, 64, 64, 18)
	_add_button(root, "move_right", "右", "Right", 160, 448, 64, 64, 18)
	# Right action cluster (kept clear of the HUD and the bottom bar).
	_add_button(root, "ultimate", "大招", "Ultimate", 880, 232, 56, 56, 14)
	_add_button(root, "skill_1", "技能1", "Skill 1", 772, 300, 52, 52, 13)
	_add_button(root, "skill_2", "技能2", "Skill 2", 836, 300, 52, 52, 13)
	_add_button(root, "skill_3", "技能3", "Skill 3", 900, 300, 52, 52, 13)
	_add_button(root, "block", "格挡", "Block", 740, 368, 52, 52, 13)
	_add_button(root, "interact", "交互", "Interact", 812, 368, 56, 56, 13)
	_add_button(root, "jump", "跳", "Jump", 732, 432, 72, 72, 16)
	_add_button(root, "attack", "攻击", "Attack", 820, 432, 72, 72, 16)
	_add_button(root, "dodge", "闪", "Dodge", 900, 444, 52, 52, 14)


func _add_button(
	root: Control,
	action: String,
	zh: String,
	en: String,
	x: int,
	y: int,
	w: int,
	h: int,
	font_px: int = 14,
) -> void:
	var b := Button.new()
	b.theme = UiTheme.theme
	b.name = "TouchBtn_%s" % action.to_upper()
	b.add_theme_stylebox_override("normal", _skin(false))
	b.add_theme_stylebox_override("hover", _skin(false))
	b.add_theme_stylebox_override("pressed", _skin(false))
	b.add_theme_stylebox_override("disabled", _skin(false))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.add_theme_color_override("font_color", Color(0.95, 0.93, 0.88))
	b.add_theme_color_override("font_disabled_color", Color(0.5, 0.5, 0.5, 0.5))
	b.add_theme_font_size_override("font_size", font_px)
	b.text = _pick(zh, en)
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.focus_mode = Control.FOCUS_NONE
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(b)
	b.position = Vector2(x, y)
	b.size = Vector2(w, h)
	_buttons.append({"node": b, "action": action})


func _skin(active: bool) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	if active:
		sb.bg_color = Color(0.21, 0.25, 0.34, 0.85)
		sb.border_color = Color(1.0, 0.88, 0.60, 0.90)
	else:
		sb.bg_color = Color(0.10, 0.12, 0.16, 0.60)
		sb.border_color = Color(1.0, 0.95, 0.85, 0.35)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 2.0
	sb.content_margin_right = 2.0
	sb.content_margin_top = 2.0
	sb.content_margin_bottom = 2.0
	return sb
