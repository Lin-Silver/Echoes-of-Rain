class_name QuestLog
extends CanvasLayer
## R25 quest log (O): every quest Lian has taken on, read from the saved state
## (QuestRules). Click a quest (or ↑/↓) to read about it; "Track" (or Enter)
## makes the guide follow it: the trail, the map star, the NPC marker and the
## HUD line all switch to its destination at once. Opening it pauses the game;
## O or Esc closes it.

signal closed
## The player chose to track a quest ("main" or a quest id).
signal track_changed(id: String)

var selected := ""
var _entries: Array = []  # [{id, button}] in list order
var _list: VBoxContainer
var _scroll: ScrollContainer
var _title: Label
var _tags: Label
var _desc: Label
var _step: Label
var _where: Label
var _off: Label
var _track: Button


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var panel := PanelContainer.new()
	panel.name = "QuestPanel"
	panel.theme = UiTheme.theme
	var art := ArtSprites.nine("menus/journal")
	if art != null:
		panel.add_theme_stylebox_override("panel", art)
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.offset_left = 60
	panel.offset_right = -60
	panel.offset_top = 32
	panel.offset_bottom = -32
	add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	panel.add_child(v)
	var head := Label.new()
	head.name = "Title"
	head.text = "QL_TITLE"
	head.add_theme_font_size_override("font_size", 24)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(head)
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 14)
	v.add_child(row)
	_scroll = ScrollContainer.new()
	_scroll.name = "List"
	_scroll.custom_minimum_size = Vector2(300, 0)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	row.add_child(_scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 4)
	_scroll.add_child(_list)
	var sep := VSeparator.new()
	row.add_child(sep)
	var detail := VBoxContainer.new()
	detail.name = "Detail"
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail.add_theme_constant_override("separation", 8)
	row.add_child(detail)
	_title = _label(detail, 18, UiTheme.COLOR_TEXT)
	_tags = _label(detail, 12, UiTheme.COLOR_DIM)
	_desc = _label(detail, 13, UiTheme.COLOR_TEXT)
	_step = _label(detail, 13, UiTheme.COLOR_ACCENT)
	_where = _label(detail, 13, UiTheme.COLOR_TEXT)
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail.add_child(gap)
	_off = _label(detail, 12, UiTheme.COLOR_DIM)
	_off.text = tr("QL_TRACKER_OFF")
	_track = Button.new()
	_track.name = "Track"
	_track.focus_mode = Control.FOCUS_NONE
	_track.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_track.pressed.connect(func() -> void: track(selected))
	detail.add_child(_track)
	if OS.has_feature("web") and DisplayServer.is_touchscreen_available():
		# Web touch device: no keyboard — a visible Back button takes the
		# place of the key hint.
		var back := Button.new()
		back.name = "Back"
		back.text = tr("MENU_BACK")
		back.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		back.focus_mode = Control.FOCUS_NONE
		back.custom_minimum_size = Vector2(0, 42)
		back.pressed.connect(close)
		v.add_child(back)
	else:
		var hint := Label.new()
		hint.text = "QL_HINT"
		hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hint.add_theme_color_override("font_color", UiTheme.COLOR_DIM)
		hint.add_theme_font_size_override("font_size", 12)
		v.add_child(hint)
	selected = QuestRules.tracked(GameState.data)
	rebuild()


func _label(parent: Control, size: int, col: Color) -> Label:
	var l := Label.new()
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	parent.add_child(l)
	return l


## The list, from the saved state: in progress, then completed.
func rebuild() -> void:
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	_entries.clear()
	var s := GameState.data
	var all := QuestRules.quests(s)
	var tracked := QuestRules.tracked(s)
	if not all.any(func(q: Dictionary) -> bool: return q["id"] == selected):
		selected = tracked if tracked != "" else (String(all[0]["id"]) if not all.is_empty() else "")
	for done in [false, true]:
		var group: Array = all.filter(func(q: Dictionary) -> bool: return q["done"] == done)
		if group.is_empty():
			continue
		var h := _label(_list, 12, UiTheme.COLOR_DIM)
		h.text = tr("QL_DONE" if done else "QL_ACTIVE")
		for q in group:
			var b := Button.new()
			b.name = "Q_" + String(q["id"])
			b.toggle_mode = true
			b.focus_mode = Control.FOCUS_NONE
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
			b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			b.clip_text = true
			b.add_theme_font_size_override("font_size", 13)
			b.add_theme_color_override("font_pressed_color", UiTheme.COLOR_ACCENT)
			var mark := "◆ " if q["id"] == tracked else ("· " if done else "◇ ")
			b.text = mark + entry_text(q)
			if done:
				b.add_theme_color_override("font_color", UiTheme.COLOR_DIM)
			var id := String(q["id"])
			b.pressed.connect(func() -> void: select(id))
			_list.add_child(b)
			_entries.append({"id": id, "button": b})
	select(selected)


## "主线 · 查明阿澈的下落", "调查 · 旧矿坑（可选）".
static func entry_text(q: Dictionary) -> String:
	var t := "%s · %s" % [TranslationServer.translate("QL_KIND_" + String(q["kind"]).to_upper()), TranslationServer.translate(q["title"])]
	if q["optional"] and not q["done"] and q["kind"] == "site":
		t += "（%s）" % TranslationServer.translate("QL_OPTIONAL") if TranslationServer.get_locale().begins_with("zh") \
			else " (%s)" % TranslationServer.translate("QL_OPTIONAL")
	return t


func select(id: String) -> void:
	selected = id
	for e in _entries:
		(e["button"] as Button).set_pressed_no_signal(e["id"] == id)
		if e["id"] == id:
			_scroll.ensure_control_visible(e["button"])
	var q := QuestRules.find(GameState.data, id)
	if q.is_empty():
		return
	var s := GameState.data
	var tracked: bool = QuestRules.tracked(s) == id
	_title.text = tr(q["title"])
	var tags: PackedStringArray = [tr("QL_KIND_" + String(q["kind"]).to_upper())]
	if q["optional"]:
		tags.append(tr("QL_OPTIONAL"))
	tags.append(tr("QL_DONE") if q["done"] else (tr("QL_TRACKING") if tracked else tr("QL_ACTIVE")))
	_tags.text = " · ".join(tags)
	var desc := tr(q["desc"])
	if q["kind"] == "site" and q["optional"] and not q["done"]:
		desc += "\n" + tr("QL_SITE_EXTRA")
	_desc.text = desc
	_step.visible = not q["done"]
	_where.visible = not q["done"]
	_step.text = "%s：%s" % [tr("QL_NOW"), tr(q["step"])] if TranslationServer.get_locale().begins_with("zh") \
		else "%s: %s" % [tr("QL_NOW"), tr(q["step"])]
	var w := where_text(q["objective"])
	_where.text = "%s：%s" % [tr("QL_WHERE"), w] if TranslationServer.get_locale().begins_with("zh") else "%s: %s" % [tr("QL_WHERE"), w]
	_off.visible = not bool(Settings.get_value("quest_tracker", true)) and not q["done"]
	_track.visible = not q["done"]
	_track.disabled = tracked
	_track.text = tr("QL_TRACKING") if tracked else tr("QL_TRACK")


## "雨眠镇 · 岩" — the area of the objective and the person it leads to.
static func where_text(o: Dictionary) -> String:
	if o.is_empty():
		return TranslationServer.translate("QL_WHERE_NONE")
	var t := TranslationServer.translate("AREA_" + String(o["area"]).to_upper())
	if o.has("npc"):
		t += " · " + TranslationServer.translate(String(WorldRegistry.npc(String(o["npc"])).get("name_key", o["npc"])))
	return t


## Make the guide follow this quest (an active one only).
func track(id: String) -> void:
	if not QuestRules.can_track(GameState.data, id) or QuestRules.tracked(GameState.data) == id:
		return
	GameState.data["world"]["tracked_quest"] = "" if id == "main" else id
	SaveManager.request_autosave("track:" + id)
	Audio.play("ui_confirm")
	track_changed.emit(id)
	rebuild()


func _move(step: int) -> void:
	if _entries.is_empty():
		return
	var i := 0
	for k in _entries.size():
		if _entries[k]["id"] == selected:
			i = k
	select(String(_entries[posmod(i + step, _entries.size())]["id"]))
	Audio.play("ui_move")


func close() -> void:
	closed.emit()


func _input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.is_echo():
		return
	if event.is_action_pressed("quests") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		close()
	elif event.is_action_pressed("ui_up") or event.is_action_pressed("move_up"):
		get_viewport().set_input_as_handled()
		_move(-1)
	elif event.is_action_pressed("ui_down") or event.is_action_pressed("move_down"):
		get_viewport().set_input_as_handled()
		_move(1)
	elif event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		track(selected)
