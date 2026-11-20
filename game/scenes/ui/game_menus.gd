class_name GameMenus
extends CanvasLayer
## Modal panels: inventory/equipment (Tab, read-only skills), library skill
## desk (learn records, set 3 actives), smith upgrades. Every change goes
## through GameState.commit with deterministic, validated ops.

signal closed

var mode := ""          # "inventory" | "skills" | "smith"
var location_id := ""
var _panel: PanelContainer
var _box: VBoxContainer
var _status := ""
var _pending_slot := -1


func open(m: String, loc: String) -> void:
	mode = m
	location_id = loc
	layer = 25
	process_mode = Node.PROCESS_MODE_ALWAYS
	_panel = PanelContainer.new()
	_panel.theme = UiTheme.theme
	var art_panel := ArtSprites.nine("menus/skill_station" if m == "skills" else "menus/inventory")
	if art_panel != null:
		_panel.add_theme_stylebox_override("panel", art_panel)
	_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.offset_left = 90
	_panel.offset_right = -90
	_panel.offset_top = 40
	_panel.offset_bottom = -40
	add_child(_panel)
	var scroll := ScrollContainer.new()
	_panel.add_child(scroll)
	_box = VBoxContainer.new()
	_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_box)
	rebuild()


func close() -> void:
	closed.emit()
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") or (mode == "inventory" and event.is_action_pressed("inventory")):
		get_viewport().set_input_as_handled()
		close()


func rebuild() -> void:
	for c in _box.get_children():
		c.queue_free()
	match mode:
		"inventory":
			_inventory()
		"skills":
			_skills()
		"smith":
			_smith()
	if _status != "":
		_text(_status, UiTheme.COLOR_ACCENT)
	_button(tr("MENU_CLOSE"), close)
	await get_tree().process_frame
	for c in _box.get_children():
		if c is Button and not c.disabled:
			c.grab_focus()
			break


func _text(t: String, col: Color = UiTheme.COLOR_TEXT) -> Label:
	var l := Label.new()
	l.text = t
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_color_override("font_color", col)
	_box.add_child(l)
	return l


func _button(t: String, cb: Callable, enabled: bool = true, icon_tex: Texture2D = null) -> Button:
	var b := Button.new()
	b.text = t
	b.icon = icon_tex
	b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.disabled = not enabled
	b.pressed.connect(cb)
	_box.add_child(b)
	return b


static func item_label(it: Dictionary) -> String:
	var parts: PackedStringArray = []
	for a in it["affixes"]:
		parts.append("%s +%d" % [TranslationServer.translate("STAT_" + a["stat"]), int(a["value"])])
	var lvl := " +%d" % int(it["level"]) if int(it["level"]) > 0 else ""
	return "%s%s [%s] %s" % [TranslationServer.translate(it["base"]), lvl, TranslationServer.translate("Q_" + it["quality"]), ", ".join(parts)]


func _p() -> Dictionary:
	return GameState.data["player"]


# --- Inventory -------------------------------------------------------------

func _inventory() -> void:
	var p := _p()
	_text("%s — %s: %d" % [tr("MENU_INVENTORY"), tr("CURRENCY"), int(p["currency"])], UiTheme.COLOR_ACCENT)
	for slot in ItemRules.data()["slots"]:
		var uid: String = p["equipment"].get(slot, "")
		var name := tr("SKILL_EMPTY")
		for it in p["items"]:
			if it["uid"] == uid:
				name = item_label(it)
		_text("%s: %s" % [tr("SLOT_" + slot), name], UiTheme.COLOR_DIM)
	var st := ItemRules.equipment_stats(p)
	var sp: PackedStringArray = []
	for k in st.keys():
		if int(st[k]) != 0:
			sp.append("%s %d" % [tr("STAT_" + k), int(st[k])])
	_text("%s: %s" % [tr("INV_STATS"), ", ".join(sp)])
	if p["items"].is_empty():
		_text(tr("INV_NO_ITEMS"))
	for it in p["items"]:
		var base: Dictionary = ItemRules.data()["bases"][it["base"]]
		var equipped_slot := ""
		for s in p["equipment"].keys():
			if p["equipment"][s] == it["uid"]:
				equipped_slot = s
		var usable: bool = base["class"] == "" or base["class"] == p["class_id"]
		if equipped_slot != "":
			_button("%s %s — %s" % [tr("INV_EQUIPPED"), item_label(it), tr("INV_UNEQUIP")], _equip.bind(equipped_slot, ""), true, ArtSprites.icon("items", String(it["base"])))
		else:
			var target := String(base["slot"])
			if target == "accessory":
				target = "accessory_1" if not p["equipment"].has("accessory_1") else "accessory_2"
			_button("%s — %s" % [item_label(it), tr("INV_EQUIP")], _equip.bind(target, it["uid"]), usable, ArtSprites.icon("items", String(it["base"])))
	var mats: PackedStringArray = []
	for k in p["inventory"].keys():
		if int(p["inventory"][k]) > 0:
			mats.append("%s ×%d" % [tr(k), int(p["inventory"][k])])
	_text("%s: %s" % [tr("INV_MATERIALS"), ", ".join(mats) if not mats.is_empty() else "-"])
	_text(tr("INV_SKILLS"), UiTheme.COLOR_ACCENT)
	var lo: Array = p.get("loadout", [])
	for i in 3:
		_text(tr("SKILL_SLOT") % [i + 1, tr(lo[i]) if i < lo.size() else tr("SKILL_EMPTY")])


func _equip(slot: String, uid: String) -> void:
	var ok := GameState.commit("EQUIP:%d:%s:%s" % [GameState.story_revision(), slot, uid], [{"op": "equip", "slot": slot, "uid": uid}], "system")
	_status = "" if ok else tr("SMITH_FAIL")
	rebuild()


# --- Skill desk (library only) ---------------------------------------------

func _skills() -> void:
	var p := _p()
	_text(tr("SKILL_DESK"), UiTheme.COLOR_ACCENT)
	_text(tr("SKILL_DESK_HELP"), UiTheme.COLOR_DIM)
	for rec in SkillRules.data()["records"].keys():
		var sid := SkillRules.record_skill(rec)
		if int(p["inventory"].get(rec, 0)) > 0 and not p["learned_skills"].has(sid):
			_button(tr("SKILL_LEARN") % tr(sid), _learn.bind(rec, sid), SkillRules.skill(sid)["class"] == p["class_id"], ArtSprites.icon("skills", sid))
	var lo: Array = p.get("loadout", []).duplicate()
	for i in 3:
		_text(tr("SKILL_SLOT") % [i + 1, tr(lo[i]) if i < lo.size() else tr("SKILL_EMPTY")])
	var spare: Array = p["learned_skills"].filter(func(sid: String) -> bool: return SkillRules.skill(sid)["slot"] == "active" and not lo.has(sid))
	if _pending_slot >= 0:
		# A filled slot offers every learned active (same = no change, equipped
		# elsewhere = swap, new = replace); the empty slot only the unequipped ones,
		# so filling it can never move another key.
		for sid in p["learned_skills"] if _pending_slot < lo.size() else spare:
			if SkillRules.skill(sid)["slot"] == "active":
				_button(tr("SKILL_SET") % [tr(sid), _pending_slot + 1], _set_slot.bind(_pending_slot, sid), true, ArtSprites.icon("skills", sid))
	else:
		for i in 3:  # slots fill in order: the next empty slot opens if a learned active is left for it
			_button(tr("SKILL_SLOT") % [i + 1, "…"], func() -> void:
				_pending_slot = i
				rebuild(), i < lo.size() or (i == lo.size() and not spare.is_empty()))
	var u := SkillRules.equipped_ultimate(p)
	_text("%s: %s" % [tr("SKILL_ULTIMATE"), tr(u) if u != "" else tr("SKILL_EMPTY")], UiTheme.COLOR_DIM)
	var pas: Array = SkillRules.equipped_passives(p).map(func(id: String) -> String: return tr(id))
	_text("%s: %s" % [tr("SKILL_PASSIVES"), ", ".join(pas) if not pas.is_empty() else tr("SKILL_EMPTY")], UiTheme.COLOR_DIM)


func _learn(rec: String, sid: String) -> void:
	var ok := GameState.commit("LEARN:" + sid, [{"op": "material", "id": rec, "amount": -1}, {"op": "learn_skill", "skill": sid}], "system")
	_status = tr("SKILL_LEARNED_TOAST") % tr(sid) if ok else tr("SMITH_FAIL")
	rebuild()


## Puts `sid` in slot i. Same slot: nothing changes. Equipped elsewhere: the
## two filled slots swap. Not equipped: only slot i changes (the next empty
## slot is filled). An equipped skill is never moved into an empty slot (that
## would shift the other keys); such a pick changes nothing. Gap-free slots.
func _set_slot(i: int, sid: String) -> void:
	var lo: Array = _p().get("loadout", []).duplicate()
	var j := lo.find(sid)
	if j == i or (i >= lo.size() and j >= 0):
		_pending_slot = -1
		rebuild()
		return
	if i >= lo.size():
		lo.append(sid)
	elif j >= 0:
		lo[j] = lo[i]
		lo[i] = sid
	else:
		lo[i] = sid
	GameState.commit("LOADOUT:%d" % GameState.story_revision(), [{"op": "set_loadout", "actives": lo, "location": location_id}], "system")
	_pending_slot = -1
	rebuild()


# --- Smith -------------------------------------------------------------------

func _smith() -> void:
	var p := _p()
	_text("%s — %s: %d" % [tr("SMITH_TITLE"), tr("CURRENCY"), int(p["currency"])], UiTheme.COLOR_ACCENT)
	for it in p["items"]:
		var cost := ItemRules.upgrade_cost(it)
		if cost.is_empty():
			_text(tr("SMITH_MAX") % item_label(it), UiTheme.COLOR_DIM)
			continue
		var afford: bool = int(p["currency"]) >= int(cost["coins"]) and int(p["inventory"].get(cost["material"], 0)) >= int(cost["amount"])
		_button(tr("SMITH_UPGRADE") % [item_label(it), int(it["level"]) + 1, int(cost["coins"]), int(cost["amount"]), tr(cost["material"])], _upgrade.bind(it), afford)


func _upgrade(it: Dictionary) -> void:
	var cost := ItemRules.upgrade_cost(it)
	var ok := GameState.commit("UPGRADE:%s:%d" % [it["uid"], int(it["level"]) + 1], [
		{"op": "currency", "amount": -int(cost["coins"])},
		{"op": "material", "id": cost["material"], "amount": -int(cost["amount"])},
		{"op": "replace_item", "item": ItemRules.upgraded(it)}], "system")
	_status = tr("SMITH_DONE") if ok else tr("SMITH_FAIL")
	rebuild()
