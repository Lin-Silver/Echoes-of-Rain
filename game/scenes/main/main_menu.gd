extends Control
## Title screen: new game, continue, import, settings, quit.

const WORLD := "res://scenes/world/world.tscn"

var _buttons: VBoxContainer
var _status: Label
var _settings: SettingsMenu
var _confirm: PanelContainer


func _ready() -> void:
	Audio.enter_title()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.05, 0.07, 0.1)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	# Formal art: title background and the wordless logo above the title.
	var art_y := 0
	if ResourceLoader.exists(ArtSprites.ROOT + "/ui/title_bg.png"):
		var pic := TextureRect.new()
		pic.texture = load(ArtSprites.ROOT + "/ui/title_bg.png")
		pic.set_anchors_preset(Control.PRESET_FULL_RECT)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(pic)
	var logo_tex := ArtSprites.half_texture(ArtSprites.ROOT + "/ui/title_logo.png")
	if logo_tex != null:
		var logo := TextureRect.new()
		logo.texture = logo_tex
		logo.set_anchors_preset(Control.PRESET_CENTER_TOP)
		logo.position = Vector2(-logo_tex.get_width() / 2.0, 4)
		logo.size = logo_tex.get_size()
		add_child(logo)
		art_y = 14
	var title := Label.new()
	title.text = "GAME_TITLE"
	title.add_theme_font_size_override("font_size", 48)
	title.add_theme_color_override("font_color", UiTheme.COLOR_ACCENT)
	title.set_anchors_preset(Control.PRESET_CENTER_TOP)
	title.position = Vector2(-200, 70 + art_y)
	title.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	title.add_theme_constant_override("outline_size", 6)
	title.size = Vector2(400, 60)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(title)
	var sub := Label.new()
	sub.text = "GAME_SUBTITLE"
	sub.set_anchors_preset(Control.PRESET_CENTER_TOP)
	sub.position = Vector2(-240, 136 + art_y)
	sub.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	sub.add_theme_constant_override("outline_size", 4)
	sub.size = Vector2(480, 24)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(sub)
	_buttons = VBoxContainer.new()
	_buttons.set_anchors_preset(Control.PRESET_CENTER)
	_buttons.position = Vector2(-110, -40)
	_buttons.custom_minimum_size = Vector2(220, 0)
	_buttons.add_theme_constant_override("separation", 8)
	add_child(_buttons)
	_add_button("MENU_NEW_GAME", _on_new)
	var cont := _add_button("MENU_CONTINUE", _on_continue)
	cont.disabled = not SaveManager.has_save()
	_add_button("MENU_IMPORT", _on_import)
	_add_button("MENU_SETTINGS", _on_settings)
	if not OS.has_feature("web"):
		_add_button("MENU_QUIT", func() -> void: get_tree().quit())
	_status = Label.new()
	_status.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_status.position = Vector2(-400, -90)
	_status.size = Vector2(800, 50)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.add_theme_color_override("font_color", UiTheme.COLOR_ACCENT)
	add_child(_status)
	var dev := Label.new()
	dev.text = "BUILD_DEV_NOTICE"
	dev.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	dev.position = Vector2(12, -24)
	dev.add_theme_color_override("font_color", UiTheme.COLOR_DIM)
	add_child(dev)
	if not SaveManager.is_persistent():
		_status.text = tr("SAVE_NOT_PERSISTENT")
	(_buttons.get_child(1 if not cont.disabled else 0) as Button).grab_focus.call_deferred()


func _add_button(key: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = key
	b.add_theme_font_size_override("font_size", 24)
	b.pressed.connect(cb)
	_buttons.add_child(b)
	return b


func _on_new() -> void:
	if not SaveManager.has_save():
		_start_new()
		return
	_confirm = PanelContainer.new()
	_confirm.set_anchors_preset(Control.PRESET_CENTER)
	_confirm.position = Vector2(-260, -60)
	_confirm.custom_minimum_size = Vector2(520, 0)
	var v := VBoxContainer.new()
	_confirm.add_child(v)
	var l := Label.new()
	l.text = "MENU_CONFIRM_NEW"
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(l)
	var h := HBoxContainer.new()
	v.add_child(h)
	var yes := Button.new()
	yes.text = "MENU_YES"
	yes.pressed.connect(_start_new)
	h.add_child(yes)
	var no := Button.new()
	no.text = "MENU_NO"
	no.pressed.connect(close_overlays)
	h.add_child(no)
	add_child(_confirm)
	no.grab_focus.call_deferred()


func _start_new() -> void:
	GameState.new_game(true)
	get_tree().change_scene_to_file(WORLD)


func _on_continue() -> void:
	var r := SaveManager.load_game()
	if r["ok"]:
		get_tree().change_scene_to_file(WORLD)
	else:
		_status.text = tr("SAVE_LOAD_FAILED") % r["error"]


func _on_import() -> void:
	SaveIO.import_save(self, func(msg: String, ok: bool) -> void:
		_status.text = msg
		if ok:
			get_tree().change_scene_to_file(WORLD))


func _on_settings() -> void:
	_buttons.visible = false
	_settings = SettingsMenu.new()
	add_child(_settings)
	_settings.closed.connect(close_overlays)


## Esc backs out of the settings panel or the new-game confirmation.
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and not (event is InputEventKey and event.is_echo()):
		if close_overlays():
			get_viewport().set_input_as_handled()


func close_overlays() -> bool:
	if is_instance_valid(_settings):
		_settings.queue_free()
		_settings = null
		_buttons.visible = true
		(_buttons.get_child(3) as Button).grab_focus()
		return true
	if is_instance_valid(_confirm):
		_confirm.queue_free()
		_confirm = null
		(_buttons.get_child(0) as Button).grab_focus()
		return true
	return false
