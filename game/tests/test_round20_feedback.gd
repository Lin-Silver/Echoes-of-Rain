extends TestCase
## Round 20: player feedback from the settings panel (user decision
## 2026-11-19): one button that opens the Google Form in the browser. The
## game sends nothing itself; the URL opener is replaced here so no browser
## is launched.


func test_feedback_button_opens_the_form() -> void:
	var opened: Array = []
	var keep: Callable = SettingsMenu.open_url
	SettingsMenu.open_url = func(url: String) -> void: opened.append(url)
	var menu := SettingsMenu.new()
	add_child(menu)
	await get_tree().process_frame
	await get_tree().process_frame
	var b: Button = menu.find_child("FeedbackButton", true, false)
	check(b != null, "the settings panel has a feedback button")
	if b != null:
		b.pressed.emit()
	eq(opened, [SettingsMenu.FEEDBACK_URL], "one press opens the form once")
	check(SettingsMenu.FEEDBACK_URL.begins_with("https://docs.google.com/forms/") and SettingsMenu.FEEDBACK_URL.ends_with("/viewform"), "the public form link")
	check(menu.get_global_rect().size.y <= 540.0 and menu.get_global_rect().position.y >= 0.0, "panel still fits the screen")
	SettingsMenu.open_url = keep
	menu.queue_free()
	await get_tree().process_frame


func test_feedback_texts_in_both_languages() -> void:
	var before := TranslationServer.get_locale()
	for loc in ["en", "zh_CN"]:
		TranslationServer.set_locale(loc)
		for key in ["SETTINGS_FEEDBACK", "SETTINGS_FEEDBACK_OPEN", "SETTINGS_FEEDBACK_NOTE"]:
			check(tr(key) != key and tr(key) != "", "%s translated in %s" % [key, loc])
	TranslationServer.set_locale(before)
