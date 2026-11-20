extends TestCase
## Round 20 settings fixes (user decisions 2026-11-19):
## - the AI gateway address is fixed in the build: no settings row, and a
##   value stored by an older version is neither read nor written back;
## - the mouse wheel scrolls the settings list and never changes a slider the
##   pointer passes over.


func _menu() -> SettingsMenu:
	var menu := SettingsMenu.new()
	add_child(menu)
	await get_tree().process_frame
	await get_tree().process_frame
	return menu


func test_no_gateway_row() -> void:
	var menu := await _menu()
	# (The language dropdown's popup has Godot's own search field: not ours.)
	var fields := menu.find_children("*", "LineEdit", true, false).filter(func(n: Node) -> bool:
		return not _in_popup(n))
	eq(fields.size(), 0, "no text field for an address")
	for l in menu.find_children("*", "Label", true, false):
		check((l as Label).text != "SETTINGS_GATEWAY", "no gateway label")
	menu.queue_free()
	await get_tree().process_frame


func _in_popup(n: Node) -> bool:
	var p := n.get_parent()
	while p != null:
		if p is PopupMenu:
			return true
		p = p.get_parent()
	return false


func test_gateway_address_is_not_a_stored_setting() -> void:
	var keep: Dictionary = Settings.values.duplicate()
	var cfg := ConfigFile.new()
	cfg.set_value("settings", "gateway_url", "http://old.example.invalid:9999")
	cfg.set_value("settings", "rain_density", 0.25)
	cfg.save(Settings.path)
	Settings.values["gateway_url"] = "http://127.0.0.1:8787"
	Settings.load_settings()
	eq(Settings.get_value("gateway_url"), "http://127.0.0.1:8787", "an address stored by an older version is ignored")
	eq(Settings.get_value("rain_density"), 0.25, "ordinary settings still load")
	Settings.save_settings()
	var back := ConfigFile.new()
	back.load(Settings.path)
	check(not back.has_section_key("settings", "gateway_url"), "the address is not written to settings.cfg")
	check(back.has_section_key("settings", "rain_density"), "ordinary settings are still saved")
	Settings.values = keep
	Settings.save_settings()


func test_wheel_scrolls_the_list_not_the_slider() -> void:
	var menu := await _menu()
	var scroll: ScrollContainer = menu.find_children("*", "ScrollContainer", true, false)[0]
	var sliders := menu.find_children("*", "HSlider", true, false)
	check(sliders.all(func(s: HSlider) -> bool: return not s.scrollable), "no slider reacts to the wheel")
	check(sliders.all(func(x: HSlider) -> bool: return x.mouse_filter == Control.MOUSE_FILTER_PASS), "sliders hand the unhandled wheel to the list")
	check(scroll.get_child(0).size.y > scroll.size.y, "the list is taller than its view, so the wheel has something to scroll")
	# Wheel events do not reach controls in the headless runner (checked with
	# push_input and parse_input_event); the scrolling itself is verified in
	# the Web build with a real browser wheel (build/r20-evidence/web/settings_wheel/).
	menu.queue_free()
	await get_tree().process_frame
