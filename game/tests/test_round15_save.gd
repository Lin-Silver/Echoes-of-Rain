extends "res://tests/epilogue_case.gd"
## Round 15: abandoning an unverified save must leave exactly what the store
## held (independent QA build/independent-r14-review/fresh.py: a fresh
## profile, import under a storage fault, "title" twice -> IndexedDB empty,
## but the session could still Continue and even export the abandoned save).
## Three baselines: confirmed no slot, a confirmed stored slot (incl. after a
## refresh without Continue), unknown. Plus: no retry, queued autosave or late
## answer revives what was abandoned; session-only storage is never "saved".
## The browser itself is checked by tools/web_r14_check.py (fresh-* scenarios).


var _verdict := {}   # sha -> "ok" | "failed" (stands in for the browser check)
var _default := "failed"


func _probe(_path: String, sha: String) -> String:
	return String(_verdict.get(sha, _default))


func _reset_sm() -> void:
	SaveManager.persist_probe = Callable()
	SaveManager.persist_state = ""
	SaveManager.check_reason = ""
	SaveManager._pending_text = ""
	SaveManager._persist_retry_at = -1.0
	SaveManager.fail_next = ""
	SaveManager.force_not_persistent = false
	SaveManager.persist_check = OS.has_feature("web")
	SaveManager.release_autosaves()
	get_tree().paused = false


func _begin() -> void:
	_reset_sm()
	SaveManager.delete_all()
	GameState.new_game()
	SaveManager.autosave_enabled = false
	_verdict = {}
	_default = "ok"
	SaveManager.persist_probe = _probe


func _settle(frames: int = 40) -> void:
	for i in frames:
		await get_tree().process_frame


func _wait_retry() -> void:
	for i in int((SaveManager.PERSIST_RETRY_SEC + 1.0) * 60.0):
		await get_tree().process_frame


func _fixture_text(coins: int) -> String:
	var st := SaveCodec.fresh_state()
	st["player"]["currency"] = coins
	return SaveCodec.encode(st)


func _coins_on_disk() -> int:
	var r := SaveManager.load_game()
	return int(GameState.data["player"]["currency"]) if r["ok"] else -1


## What a new page load sees: the slot files as the store filled them.
func _reboot() -> void:
	_reset_sm()
	SaveManager.baseline = "unknown"
	SaveManager.capture_baseline()
	SaveManager.persist_probe = _probe


func test_fresh_profile_abandoned_import_leaves_no_save() -> void:
	_reset_sm()
	SaveManager.delete_all()
	GameState.new_game()
	SaveManager.autosave_enabled = false
	_reboot()
	eq(SaveManager.baseline, "known", "fresh profile: baseline known")
	eq(SaveManager.has_save(), false, "no slot before")
	_default = "failed"
	check(SaveManager.import_text(_fixture_text(122))["ok"], "import the forest save (session)")
	await _settle()
	eq(SaveManager.persist_state, "failed", "the browser did not store it")
	check(SaveManager.has_save(), "the session has it in memory meanwhile")
	SaveManager.request_autosave("area")  # something queued before the title
	SaveManager.abandon_unsaved()
	eq(SaveManager.has_save(), false, "after 'title without saving': no slot, Continue is off")
	eq(SaveManager.pending_autosave(), "", "the queued autosave is dropped")
	_default = "ok"  # the fault is lifted: nothing may come back
	await _wait_retry()
	await _wait_retry()
	eq(SaveManager.has_save(), false, "no retry or late answer wrote it back")
	eq(SaveManager.persist_state, "", "no check pending")
	_reset_sm()


func test_refresh_then_import_b_keeps_stored_a() -> void:
	await _begin()
	check(SaveManager.import_text(_fixture_text(111))["ok"], "A")
	await _settle()
	eq(SaveManager.persist_state, "ok", "A stored")
	_reboot()  # refresh; no Continue
	eq(SaveManager.baseline, "known", "after refresh the stored A is the baseline")
	_default = "failed"
	check(SaveManager.import_text(_fixture_text(222))["ok"], "B imported under the fault")
	await _settle()
	eq(SaveManager.persist_state, "failed", "B not stored")
	eq(int(GameState.data["player"]["currency"]), 222, "B is played this session")
	SaveManager.abandon_unsaved()
	_default = "ok"
	await _wait_retry()
	eq(_coins_on_disk(), 111, "Continue loads A")
	_reset_sm()


func test_unknown_baseline_falls_back_to_the_previous_version() -> void:
	await _begin()
	check(SaveManager.import_text(_fixture_text(111))["ok"], "A")
	await _settle()
	SaveManager.baseline = "unknown"  # rule setup: the start-up read could not tell
	_default = "failed"
	check(SaveManager.import_text(_fixture_text(333))["ok"], "C under the fault")
	await _settle()
	SaveManager.abandon_unsaved()
	check(SaveManager.has_save(), "a slot remains (the backup)")
	eq(_coins_on_disk(), 111, "Continue falls back to the version before the abandoned one")
	_reset_sm()


func test_session_only_storage_is_never_saved() -> void:
	_reset_sm()
	SaveManager.delete_all()
	GameState.new_game()
	SaveManager.autosave_enabled = false
	SaveManager.persist_check = true
	SaveManager.force_not_persistent = true
	check(SaveManager.session_only(), "the platform reports user:// is not kept")
	check(SaveManager.save_game("manual"), "the write itself works (session)")
	eq(SaveManager.persist_state, "session", "state: session only")
	eq(await SaveManager.save_and_confirm("decisive"), false, "a decisive save is not confirmed as kept")
	check(SaveManager.import_text(_fixture_text(5))["ok"], "import loads for the session")
	eq(SaveManager.persist_state, "session", "import: session only")
	eq(SaveManager.check_reason, "import", "the import text is shown")
	_reset_sm()
