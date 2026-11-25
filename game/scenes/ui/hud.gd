class_name Hud
extends CanvasLayer
## Heads-up display: area/class, AI service status, optional quest tracker,
## interaction prompt, toasts, the investigation journal (L), and the action
## bar (skill slots and menu buttons, each with its key underneath).

## A menu button on the action bar was clicked (pointer shown with Alt):
## "inventory", "quests", "journal", "map" or "pause".
signal action_requested(action: String)

var _area: Label
var _ai: Label
var _quest: Label
var _prompt: Label
var _toasts: VBoxContainer
var _journal: PanelContainer
var _journal_text: Label
var _journal_back: Button
var _controls: Label
var area_name_key := ""
## Set by TouchControls while on a touch device: hides the key hint and the
## menu row, and centers the skill bar for a thumb instead of a keyboard.
var touch_mode := false
var _hp_bar: ColorRect
var _res_bar: ColorRect
var _combat: PlayerCombat


func _ready() -> void:
	layer = 10
	_area = _label(Vector2(16, 10), 12)
	_ai = _label(Vector2(0, 12), 12)
	_ai.anchor_left = 1.0
	_ai.anchor_right = 1.0
	_ai.offset_left = -220
	_ai.offset_right = -16
	_ai.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_quest = _label(Vector2(16, 30), 12)
	_quest.add_theme_color_override("font_color", UiTheme.COLOR_ACCENT)
	_prompt = _label(Vector2(0, 0), 12)
	_prompt.anchor_left = 0.5
	_prompt.anchor_right = 0.5
	_prompt.anchor_top = 1.0
	_prompt.anchor_bottom = 1.0
	_prompt.offset_left = -300
	_prompt.offset_right = 300
	# Just under Lian's feet (the walking line is ~356 px down since R24).
	_prompt.offset_top = -166
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_controls = _label(Vector2(16, 0), 12)
	_controls.anchor_top = 1.0
	_controls.anchor_bottom = 1.0
	_controls.offset_top = -24
	# Constrained to the 960 px canvas (16 px margins); wraps instead of clipping.
	_controls.anchor_right = 1.0
	_controls.offset_left = 16
	_controls.offset_right = -16
	_controls.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_controls.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_controls.add_theme_color_override("font_color", UiTheme.COLOR_DIM)
	_controls.text = "HUD_CONTROLS"
	_toasts = VBoxContainer.new()
	_toasts.theme = UiTheme.theme
	_toasts.anchor_left = 0.5
	_toasts.anchor_right = 0.5
	_toasts.offset_left = -300
	_toasts.offset_right = 300
	_toasts.offset_top = 80
	_toasts.alignment = BoxContainer.ALIGNMENT_BEGIN
	add_child(_toasts)
	_journal = PanelContainer.new()
	_journal.anchor_right = 1.0
	_journal.anchor_bottom = 1.0
	_journal.offset_left = 120
	_journal.offset_right = -120
	_journal.offset_top = 60
	_journal.offset_bottom = -60
	_journal.visible = false
	_journal.theme = UiTheme.theme
	var art_panel := ArtSprites.nine("menus/journal")
	if art_panel != null:
		_journal.add_theme_stylebox_override("panel", art_panel)
	var box := VBoxContainer.new()
	_journal.add_child(box)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(scroll)
	_journal_text = Label.new()
	_journal_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_journal_text.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_journal_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_journal_text.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	scroll.add_child(_journal_text)
	if OS.has_feature("web") and DisplayServer.is_touchscreen_available():
		# Web touch device: a visible Back button closes the journal (there is
		# no L key on a phone).
		_journal_back = Button.new()
		_journal_back.name = "JournalBack"
		_journal_back.text = tr("MENU_BACK")
		_journal_back.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		_journal_back.focus_mode = Control.FOCUS_NONE
		_journal_back.custom_minimum_size = Vector2(0, 42)
		_journal_back.pressed.connect(toggle_journal)
		box.add_child(_journal_back)
	add_child(_journal)
	_links = [
		[GameState.state_changed, _on_refresh_arg], [AiClient.status_changed, _on_refresh_arg],
		[NpcDirector.toast, show_toast], [SaveManager.saved, _on_saved], [SaveManager.persist_changed, _on_persist],
		[SaveManager.load_warning, _on_load_warning], [Settings.changed, _on_refresh_arg],
		[Loc.locale_changed, _on_refresh_arg],
	]
	for l in _links:
		l[0].connect(l[1])
	_build_action_bar()
	refresh()


func _label(pos: Vector2, size: int) -> Label:
	var l := Label.new()
	l.position = pos
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("outline_size", 4)
	l.theme = UiTheme.theme
	add_child(l)
	return l


func refresh() -> void:
	var cls := String(GameState.data["player"]["class_id"])
	_area.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	# Before the class is chosen the line shows only where she is.
	_area.text = tr(area_name_key) if cls == "UNCHOSEN" else "%s · %s" % [tr(area_name_key), tr("HUD_CLASS_" + cls)]
	var st := AiClient.status
	if st == "online" and AiClient.provider == "mock":
		st = "mock"
	_ai.text = "AI_STATUS_" + st.to_upper()
	_quest.visible = bool(Settings.get_value("quest_tracker", true))
	_quest.text = tracker_text(GameState.data)
	if _journal.visible:
		_journal_text.text = journal_text()


## The tracker line: the tracked quest's next step (QuestRules). The main
## quest shows its step key as before; another quest is named by its kind,
## "调查 · 去图书馆台阶下的档案馆".
static func tracker_text(s: Dictionary) -> String:
	var id := QuestRules.tracked(s)
	var step := QuestRules.tracked_step_key(s)
	if id == "" or id == "main":
		return step
	var q := QuestRules.find(s, id)
	return "%s · %s" % [TranslationServer.translate("QL_KIND_" + String(q["kind"]).to_upper()), TranslationServer.translate(step)]


var _skills_label: Label
var _touch_mode_applied := false


func _process(_delta: float) -> void:
	_update_boss()
	if _touch_mode_applied != touch_mode:
		_touch_mode_applied = touch_mode
		_apply_touch_layout()
	# A scene in the dialogue box owns the bottom of the screen: the bars and
	# the controls line step aside, and system notices wait for the scene's end.
	var talking := talking()
	_controls.visible = not talking and not touch_mode
	_prompt.visible = not talking
	_menu_bar.visible = not talking and not touch_mode
	_skill_bar.visible = _combat != null and _combat.can_fight() and not talking
	if talking and not _was_talking:
		# Notices raised just before the scene (arriving at a lamp, say) step
		# out of the way too and come back with the held ones afterwards.
		var on_screen: Array = []
		for l in _toasts.get_children():
			if not l.is_queued_for_deletion() and l.modulate.a > 0.5:
				on_screen.append(l.text)
			l.queue_free()
		_held_toasts = on_screen + _held_toasts
	_was_talking = talking
	if not talking and not _held_toasts.is_empty():
		for i in _held_toasts.size():
			_toast_now(_held_toasts[i], i == 0)  # one chime for the batch
		_held_toasts.clear()
	if _combat == null or _skills_label == null or not _combat.can_fight():
		return
	_update_skill_slots()
	var res := "◆%d    " % _combat.resonance if _combat.class_id == "MAGE" and _combat.resonance > 0 else ""
	_skills_label.text = res + "%s %d" % [tr("CURRENCY"), int(GameState.data["player"]["currency"])]


func bind_combat(c: PlayerCombat) -> void:
	_combat = c
	_skills_label = _label(Vector2(16, 70), 12)
	_skills_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	c.skill_refused.connect(func(_id: String, reason: String) -> void:
		if reason in ["cooldown", "no_resource", "needs_dodge", "needs_parry", "needs_resonance"]:
			show_toast(tr("SKILL_REFUSED_" + reason)))
	_hp_bar = _bar(Vector2(16, 48), Color(0.78, 0.3, 0.3), "hud/health")
	_res_bar = _bar(Vector2(16, 60), Color(0.85, 0.6, 0.25), "hud/rage" if c.class_id == "WARRIOR" else "hud/mana")
	c.hp_changed.connect(func(_h: int, _m: int) -> void: _update_bars())
	c.resource_changed.connect(func(_v: float, _m: float) -> void: _update_bars())
	_update_bars()


const BAR_W := 120.0


## Returns the fill rect of a simple pixel bar (background + fill).
func _bar(pos: Vector2, col: Color, frame_art: String = "") -> ColorRect:
	# Formal art frame (ui/hud/*) around the bar, drawn behind it.
	var frame := ArtSprites.nine(frame_art) if frame_art != "" else null
	if frame != null:
		var f := Panel.new()
		f.add_theme_stylebox_override("panel", frame)
		f.position = pos - Vector2(6, 4)
		f.size = Vector2(BAR_W + 14, 14)
		f.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(f)
	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, 0.6)
	bg.position = pos
	bg.size = Vector2(BAR_W + 2, 6)
	add_child(bg)
	var fill := ColorRect.new()
	fill.color = col
	fill.position = Vector2(1, 1)
	fill.size = Vector2(BAR_W, 4)
	bg.add_child(fill)
	return fill


func _update_bars() -> void:
	if _combat == null:
		return
	_hp_bar.size.x = BAR_W * float(_combat.hp) / maxf(_combat.max_hp, 1.0)
	_res_bar.get_parent().visible = _combat.can_fight()
	_res_bar.size.x = BAR_W * _combat.resource / maxf(_combat.resource_max, 1.0)
	_res_bar.color = Color(0.85, 0.45, 0.2) if _combat.class_id == "WARRIOR" else Color(0.35, 0.55, 0.95)


## --- Boss bar and fight captions (C25/C26) ---------------------------------

var _boss: Node = null
var _boss_box: Control
var _boss_label: Label
var _boss_fill: ColorRect
var _caption: Label
const BOSS_W := 360.0


func show_boss(boss: Node) -> void:
	_boss = boss
	if _boss_box == null:
		_boss_box = Control.new()
		_boss_box.anchor_left = 0.5
		_boss_box.anchor_right = 0.5
		_boss_box.offset_left = -BOSS_W / 2.0
		_boss_box.offset_right = BOSS_W / 2.0
		_boss_box.offset_top = 52
		_boss_box.theme = UiTheme.theme  # the default font has no CJK glyphs: the name showed as boxes (R24 play)
		add_child(_boss_box)
		_boss_label = Label.new()
		_boss_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		_boss_label.add_theme_font_size_override("font_size", 12)
		_boss_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
		_boss_label.add_theme_constant_override("outline_size", 4)
		_boss_label.size = Vector2(BOSS_W, 16)
		_boss_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_boss_box.add_child(_boss_label)
		var bg := ColorRect.new()
		bg.color = Color(0, 0, 0, 0.7)
		bg.position = Vector2(0, 20)
		bg.size = Vector2(BOSS_W, 8)
		_boss_box.add_child(bg)
		_boss_fill = ColorRect.new()
		_boss_fill.color = Color(0.85, 0.3, 0.25)
		_boss_fill.position = Vector2(1, 1)
		_boss_fill.size = Vector2(BOSS_W - 2, 6)
		bg.add_child(_boss_fill)
		# Phase thresholds (thirds) marked on the bar.
		for k in [1, 2]:
			var tick := ColorRect.new()
			tick.color = Color(1, 1, 1, 0.7)
			tick.position = Vector2(BOSS_W * k / 3.0, -2)
			tick.size = Vector2(2, 12)
			bg.add_child(tick)
	_boss_box.visible = true


func hide_boss() -> void:
	_boss = null
	if _boss_box != null:
		_boss_box.visible = false


func _update_boss() -> void:
	if _boss == null or _boss_box == null:
		return
	if not is_instance_valid(_boss):
		hide_boss()
		return
	_boss_fill.size.x = (BOSS_W - 2) * float(_boss.hp) / maxf(float(_boss.max_hp), 1.0)
	var guard := ""
	if _boss.phase == 2 and _boss.fighting():
		guard = "  " + tr("BOSS_CORE_OPEN" if _boss.exposed else "BOSS_CORE_SHUT")
	_boss_label.text = "%s · %s%s" % [tr("BOSS_WARDEN"), tr("BOSS_PHASE_%d" % (_boss.phase + 1)), guard]


## A fight caption: readable without pausing the action (no dialogue box).
## Captions queue: each stays for its full time; a fade never hides a newer one.
var _caption_queue: Array = []
var _caption_tween: Tween


func show_caption(text: String, seconds: float = 3.0) -> void:
	_caption_queue.append([text, seconds])
	if _caption_tween == null or not _caption_tween.is_valid():
		_next_caption()


func _next_caption() -> void:
	if _caption_queue.is_empty():
		return
	var item: Array = _caption_queue.pop_front()
	var text: String = item[0]
	var seconds: float = item[1]
	if _caption == null:
		_caption = Label.new()
		_caption.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		_caption.anchor_left = 0.5
		_caption.anchor_right = 0.5
		_caption.anchor_top = 1.0
		_caption.anchor_bottom = 1.0
		_caption.offset_left = -380
		_caption.offset_right = 380
		_caption.offset_top = -110
		_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_caption.add_theme_font_size_override("font_size", 14)
		_caption.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
		_caption.add_theme_constant_override("outline_size", 5)
		_caption.theme = UiTheme.theme
		add_child(_caption)
	if _caption_tween != null and _caption_tween.is_valid():
		_caption_tween.kill()
	_caption.text = text
	_caption.modulate.a = 1.0
	_caption_tween = _caption.create_tween()
	if _caption_queue.is_empty():
		_caption_tween.tween_interval(seconds)
		_caption_tween.tween_property(_caption, "modulate:a", 0.0, 0.5)
	else:
		_caption_tween.tween_interval(seconds)
	_caption_tween.tween_callback(_next_caption)


func caption_text() -> String:
	return "" if _caption == null or _caption.modulate.a <= 0.0 else _caption.text


func caption_queue_size() -> int:
	return _caption_queue.size()


func set_prompt(text: String) -> void:
	_prompt.text = text
	_prompt.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED


var _held_toasts: Array = []
var _was_talking := false
var _dialogue: DialogueBox


## True while the dialogue box is open (a scene, a line or a free talk).
func talking() -> bool:
	if not is_instance_valid(_dialogue):
		_dialogue = get_tree().get_first_node_in_group("dialogue_box") as DialogueBox
	return _dialogue != null and _dialogue.active


## Notices raised during a scene (checkpoint, node, pickup, save) are held
## and shown when it ends, so they never sit over the story text.
func show_toast(text: String) -> void:
	if talking():
		_held_toasts.append(text)
		return
	_toast_now(text)


## Drops the notices that start with `prefix`, on screen or held for after a
## scene: a newer one about the same thing replaces them (R25: "Tracking: X").
func drop_toasts(prefix: String) -> void:
	for l in _toasts.get_children():
		if (l as Label).text.begins_with(prefix):
			l.queue_free()
	_held_toasts = _held_toasts.filter(func(t: String) -> bool: return not t.begins_with(prefix))


func _toast_now(text: String, chime: bool = true) -> void:
	if chime:
		Audio.play("ui_toast")
	var l := Label.new()
	l.text = text
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 12)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override("outline_size", 4)
	_toasts.add_child(l)
	var tw := l.create_tween()  # freed with the label if a scene clears it
	tw.tween_interval(3.5)
	tw.tween_property(l, "modulate:a", 0.0, 0.6)
	tw.tween_callback(l.queue_free)


func toggle_journal() -> void:
	_journal.visible = not _journal.visible
	Audio.play("ui_journal" if _journal.visible else "ui_close")
	move_child(_journal, get_child_count() - 1)  # above every HUD label
	if _journal.visible:
		_journal_text.text = journal_text()


func journal_open() -> bool:
	return _journal.visible


## Builds the journal from state: only facts the player actually holds.
func journal_text() -> String:
	var facts: PackedStringArray = []
	var testimony: PackedStringArray = []
	var requests: PackedStringArray = []
	var notes: PackedStringArray = []
	for h in GameState.data["world"]["journal_hints"]:
		var parts := String(h).split(":")
		if parts[0] == "FACT":
			facts.append("· " + tr(parts[1]))
		elif String(h).begins_with("NOTE_"):
			notes.append("· " + tr(h))
		elif parts[0] == "CLAIM" and parts.size() == 3:
			testimony.append("· " + tr("JOURNAL_NPC_SAYS") % [tr(WorldRegistry.npc(parts[1])["name_key"]), tr(parts[2])])
		else:
			requests.append("· " + tr(h))
	var evidence: PackedStringArray = []
	for eid in GameState.data["world"]["evidence_ids"]:
		evidence.append("· " + tr(eid))
	var out := "%s\n\n" % tr("JOURNAL_TITLE")
	if facts.is_empty() and testimony.is_empty() and requests.is_empty() and notes.is_empty() and evidence.is_empty():
		out += tr("JOURNAL_EMPTY") + "\n\n"
	if not evidence.is_empty():
		out += "[%s]\n%s\n\n" % [tr("JOURNAL_EVIDENCE"), "\n".join(evidence)]
	if not facts.is_empty():
		out += "[%s]\n%s\n\n" % [tr("JOURNAL_FACTS"), "\n".join(facts)]
	if not testimony.is_empty():
		out += "[%s]\n%s\n\n" % [tr("JOURNAL_TESTIMONY"), "\n".join(testimony)]
	if not notes.is_empty():
		out += "[%s]\n%s\n\n" % [tr("JOURNAL_NOTES"), "\n".join(notes)]
	if not requests.is_empty():
		out += "[%s]\n%s\n\n" % [tr("JOURNAL_REQUESTS"), "\n".join(requests)]
	return out.strip_edges(false, true) + "\n\n" + tr("JOURNAL_CLOSE_HINT")


## Global (autoload) signal links; all removed when the HUD leaves the tree.
var _links: Array = []


func _exit_tree() -> void:
	for l in _links:
		if l[0].is_connected(l[1]):
			l[0].disconnect(l[1])
	_links.clear()


func _on_refresh_arg(_arg: Variant = null) -> void:
	refresh()


func _on_load_warning(k: String) -> void:
	show_toast(tr(k))


var _persist_warned := false


func _on_saved(ok: bool, reason: String) -> void:
	if not ok:
		show_toast(tr("SAVE_FAILED"))
	elif reason == "manual" and not SaveManager.persist_check:
		show_toast(tr("SAVE_OK"))


## Web: the browser's stored copy failed or came back.
func _on_persist(state: String) -> void:
	var imp := SaveManager.check_reason == "import"
	if state == "session" and not _persist_warned:
		_persist_warned = true
		show_toast(tr("SAVE_IMPORT_SESSION_ONLY" if imp else "SAVE_SESSION_ONLY"))
	elif state == "failed" and not _persist_warned:
		_persist_warned = true
		var none_before := SaveManager.baseline == "known" and SaveManager.stored_main_text() == ""
		show_toast(tr(("SAVE_IMPORT_NOT_STORED_NONE" if none_before else "SAVE_IMPORT_NOT_STORED") if imp else "SAVE_NOT_STORED"))
	elif state == "ok" and (_persist_warned or imp):
		_persist_warned = false
		show_toast(tr("SAVE_IMPORT_STORED" if imp else "SAVE_STORED_AGAIN"))


## --- Action bar (R21, user decision 2026-11-19) -----------------------------
## PC shortcuts stay fixed (no remapping); each icon shows its key underneath.
## Bottom left: the three active skills and the ultimate. Bottom right: bag,
## journal, map and menu. The bar ignores the mouse unless the pointer is shown
## (hold Alt), so a click during play is always an attack, never a menu.

const SLOT := 36.0
const SLOT_STEP := 42.0
const BAR_Y := 540.0 - 24.0 - 62.0  # slot 36 + key label (23 px tall) below, above the controls hint
const SKILL_ACTIONS := ["skill_1", "skill_2", "skill_3", "ultimate"]
const MENU_ACTIONS := ["inventory", "quests", "journal", "map", "pause"]

var _skill_bar: Control
var _slots: Array = []  # {panel, icon, shade, cd, key, action}
var _menu_bar: Control
var _menu_buttons: Array = []
var _menu_keys: Array = []  # key labels under the menu buttons
var pointer_mode := false


func _build_action_bar() -> void:
	_skill_bar = Control.new()
	_skill_bar.name = "SkillBar"
	_skill_bar.position = Vector2(16, BAR_Y)
	_skill_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_skill_bar)
	for i in SKILL_ACTIONS.size():
		var p := Panel.new()
		p.name = "Slot%d" % (i + 1)
		p.position = Vector2(i * SLOT_STEP, 0)
		p.size = Vector2(SLOT, SLOT)
		var frame := ArtSprites.nine("hud/skill_slot_%d" % (i + 1))
		p.add_theme_stylebox_override("panel", frame if frame != null else UiTheme.theme.get_stylebox("normal", "Button"))
		_skill_bar.add_child(p)
		var icon := TextureRect.new()
		icon.position = Vector2(2, 2)
		icon.size = Vector2(32, 32)
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.add_child(icon)
		var shade := ColorRect.new()  # cooldown: darkens from the top, shrinking as it recovers
		shade.color = Color(0, 0, 0, 0.6)
		shade.position = Vector2(2, 2)
		shade.size = Vector2(32, 0)
		shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.add_child(shade)
		var cd := _bar_label(Vector2(0, 12), SLOT)
		cd.add_theme_color_override("font_color", UiTheme.COLOR_TEXT)
		p.add_child(cd)
		var key := _bar_label(Vector2(i * SLOT_STEP, SLOT + 1), SLOT)
		key.text = key_text(SKILL_ACTIONS[i])
		_skill_bar.add_child(key)
		_slots.append({"panel": p, "icon": icon, "shade": shade, "cd": cd, "key": key, "action": SKILL_ACTIONS[i]})
	_menu_bar = Control.new()
	_menu_bar.name = "MenuBar"
	_menu_bar.position = Vector2(960.0 - 16.0 - (MENU_ACTIONS.size() - 1) * SLOT_STEP - SLOT, BAR_Y)
	_menu_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_menu_bar)
	for i in MENU_ACTIONS.size():
		var a: String = MENU_ACTIONS[i]
		var b := Button.new()
		b.name = "Btn_" + a
		b.theme = UiTheme.theme
		b.position = Vector2(i * SLOT_STEP, 0)
		b.size = Vector2(SLOT, SLOT)
		b.focus_mode = Control.FOCUS_NONE
		b.tooltip_text = "HUD_TIP_" + a.to_upper()
		var art := ArtSprites.icon("hud", a)  # optional formal icon (ui/icons/hud/<action>.png)
		if art != null:
			b.icon = art
			b.expand_icon = true
			b.add_theme_constant_override("icon_max_width", 28)
		else:
			b.text = "HUD_BTN_" + a.to_upper()
		b.pressed.connect(func() -> void: action_requested.emit(a))
		_menu_bar.add_child(b)
		var key := _bar_label(Vector2(i * SLOT_STEP, SLOT + 1), SLOT)
		key.text = key_text(a)
		_menu_bar.add_child(key)
		_menu_keys.append(key)
		_menu_buttons.append(b)
	set_pointer_mode(false)


## Touch layout: the keyboard hint and the menu row go away (the touch
## overlay owns those actions), the key labels under the slots are hidden,
## and the skill bar moves to center bottom. Desktop layout is restored.
func _apply_touch_layout() -> void:
	_skill_bar.position = Vector2((960.0 - (SKILL_ACTIONS.size() - 1) * SLOT_STEP - SLOT) / 2.0, BAR_Y) if touch_mode else Vector2(16, BAR_Y)
	for s in _slots:
		(s["key"] as Control).visible = not touch_mode
	for k in _menu_keys:
		(k as Control).visible = not touch_mode
	if not touch_mode:
		# _process re-asserts the talking check every frame; this only fixes
		# the first frame before that check runs.
		_controls.visible = true
		_menu_bar.visible = true


func _bar_label(pos: Vector2, w: float) -> Label:
	var l := Label.new()
	l.position = pos
	l.size = Vector2(w, 12)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	l.add_theme_font_size_override("font_size", 12)
	l.add_theme_color_override("font_color", UiTheme.COLOR_DIM)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override("outline_size", 4)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## The key shown under an icon: the first keyboard binding ("Esc" for Escape).
static func key_text(action: String) -> String:
	var k := InputConfig.key_label(action)
	return {"Escape": "Esc"}.get(k, k)


## Pointer shown (Alt held, or a menu is open): menu buttons take clicks and
## skill slots show their names. Otherwise the bar lets every click through.
func set_pointer_mode(on: bool) -> void:
	pointer_mode = on
	for b in _menu_buttons:
		(b as Button).mouse_filter = Control.MOUSE_FILTER_STOP if on else Control.MOUSE_FILTER_IGNORE
	for s in _slots:
		(s["panel"] as Panel).mouse_filter = Control.MOUSE_FILTER_PASS if on else Control.MOUSE_FILTER_IGNORE


func _update_skill_slots() -> void:
	var lo: Array = _combat.equipped_actives()
	var u := SkillRules.equipped_ultimate(GameState.data["player"])
	for i in _slots.size():
		var s: Dictionary = _slots[i]
		var id: String = (String(lo[i]) if i < lo.size() else "") if i < 3 else u
		var icon: TextureRect = s["icon"]
		icon.texture = ArtSprites.icon("skills", id) if id != "" else null
		var cd := float(_combat.cooldowns.get(id, 0.0)) if id != "" else 0.0
		var total := float(SkillRules.data()["skills"].get(id, {}).get("cooldown", 0.0)) if id != "" else 0.0
		var shade: ColorRect = s["shade"]
		shade.size.y = 32.0 * clampf(cd / total, 0.0, 1.0) if total > 0.0 else 0.0
		(s["cd"] as Label).text = ("%d" % ceili(cd)) if cd > 0.0 else ""
		var p: Panel = s["panel"]
		p.tooltip_text = tr(id) if id != "" else ""
		icon.modulate = Color(1, 1, 1, 1) if cd <= 0.0 else Color(0.7, 0.7, 0.7, 1)
