class_name SettingsMenu
extends PanelContainer
## Settings panel shared by the title screen and the pause menu.

signal closed

## Player feedback (user decision 2026-11-19): a Google Form, opened in the
## browser. Nothing is sent by the game itself and no key is involved.
const FEEDBACK_URL := "https://docs.google.com/forms/d/e/1FAIpQLSfJV8WTFuFP0UA1XB6cbt6yQ9x-l9LICm9V_uJtG7dM_9eaoA/viewform"
## How a URL is opened (tests replace it). Web: a new browser tab.
static var open_url: Callable = func(url: String) -> void: OS.shell_open(url)


func _ready() -> void:
	theme = UiTheme.theme
	var art_panel := ArtSprites.nine("menus/settings")
	if art_panel != null:
		add_theme_stylebox_override("panel", art_panel)
	anchor_left = 0.5
	anchor_right = 0.5
	anchor_top = 0.5
	anchor_bottom = 0.5
	offset_left = -300
	offset_right = 300
	offset_top = -230
	offset_bottom = 230
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	add_child(v)
	var title := Label.new()
	title.text = "SETTINGS_TITLE"
	title.add_theme_font_size_override("font_size", 24)
	v.add_child(title)
	# The rows scroll (keyboard focus follows) so the panel fits 540 px with
	# the audio sliders added.
	var scroll := ScrollContainer.new()
	scroll.follow_focus = true
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(scroll)
	var outer := v
	v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(v)

	var lang := OptionButton.new()
	lang.add_item("LANG_EN")
	lang.add_item("LANG_ZH_CN")
	lang.selected = Settings.SUPPORTED_LOCALES.find(Settings.get_value("locale", "en"))
	lang.item_selected.connect(func(i: int) -> void: Settings.set_value("locale", Settings.SUPPORTED_LOCALES[i]))
	_row(v, "SETTINGS_LANGUAGE", lang)
	_row(v, "SETTINGS_QUEST_TRACKER", _toggle("quest_tracker"))
	_row(v, "SETTINGS_MAP_MARKERS", _toggle("map_markers"))
	_row(v, "SETTINGS_RAIN", _slider("rain_density", 0.0, 1.0))
	_row(v, "SETTINGS_SHAKE", _toggle("screen_shake"))
	_row(v, "SETTINGS_VOLUME", _slider("master_volume", 0.0, 1.0))
	_row(v, "SETTINGS_MUSIC", _slider("music_volume", 0.0, 1.0))
	_row(v, "SETTINGS_AMBIENCE", _slider("ambience_volume", 0.0, 1.0))
	_row(v, "SETTINGS_SFX", _slider("sfx_volume", 0.0, 1.0))
	_row(v, "SETTINGS_UI_SOUND", _slider("ui_volume", 0.0, 1.0))
	_row(v, "SETTINGS_MUTE", _toggle("mute", false))
	_row(v, "SETTINGS_AI", _toggle("ai_enabled"))
	# R20: the AI gateway address is fixed in the build (Settings.FIXED_KEYS);
	# the model behind it is chosen by the gateway, never by the player.
	var note := Label.new()
	note.text = "SETTINGS_AI_NOTE"
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_color_override("font_color", UiTheme.COLOR_DIM)
	v.add_child(note)
	var feedback := Button.new()
	feedback.name = "FeedbackButton"
	feedback.text = "SETTINGS_FEEDBACK_OPEN"
	feedback.pressed.connect(func() -> void: open_url.call(FEEDBACK_URL))
	_row(v, "SETTINGS_FEEDBACK", feedback)
	var fnote := Label.new()
	fnote.text = "SETTINGS_FEEDBACK_NOTE"
	fnote.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fnote.add_theme_color_override("font_color", UiTheme.COLOR_DIM)
	v.add_child(fnote)
	var back := Button.new()
	back.text = "MENU_BACK"
	back.pressed.connect(func() -> void: closed.emit())
	outer.add_child(back)
	back.grab_focus.call_deferred()


func _row(parent: Node, key: String, control: Control) -> void:
	var h := HBoxContainer.new()
	var l := Label.new()
	l.text = key
	l.custom_minimum_size = Vector2(240, 0)
	h.add_child(l)
	control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(control)
	parent.add_child(h)


func _toggle(key: String, default_on: bool = true) -> CheckButton:
	var c := CheckButton.new()
	c.button_pressed = bool(Settings.get_value(key, default_on))
	c.toggled.connect(func(on: bool) -> void: Settings.set_value(key, on))
	return c


func _slider(key: String, lo: float, hi: float) -> HSlider:
	var s := HSlider.new()
	# The wheel scrolls the settings list; it must not change a value the
	# pointer merely passes over (R20 fix). PASS hands the unhandled wheel on
	# to the ScrollContainer (STOP would swallow it); clicks and drags still
	# go to the slider.
	s.scrollable = false
	s.mouse_filter = Control.MOUSE_FILTER_PASS
	s.min_value = lo
	s.max_value = hi
	s.step = 0.05
	s.value = float(Settings.get_value(key, 1.0))
	s.value_changed.connect(func(val: float) -> void: Settings.set_value(key, val))
	return s
