extends "res://tests/epilogue_case.gd"
## Round 14 Web-save reliability (independent QA build/independent-r13-review):
## the persistence state machine with a probe standing in for the browser's
## IndexedDB check (the browser itself is tested by tools/web_r14_check.py).
##   - checks and retries keep running while the game is paused
##   - a retry rewrites the snapshot that failed, never the live state
##     (QA: during hold_autosaves() an old retry wrote a new event)
##   - a retry whose own write fails schedules the next (QA: retry=-1, stopped)
##   - a newer save or an import replaces the snapshot; an answer for an older
##     version does not mark the newer one stored
##   - abandoning restores the in-memory slot to the last stored version
##   - decisive saves wait for the verdict

var _verdict := {}   # sha -> "ok" | "failed"; default answer below
var _default := "failed"


func _probe(_path: String, sha: String) -> String:
	return String(_verdict.get(sha, _default))


func _reset_sm() -> void:
	SaveManager.persist_probe = Callable()
	SaveManager.persist_state = ""
	SaveManager.check_reason = ""
	SaveManager._pending_text = ""
	SaveManager._stored_main = ""
	SaveManager._stored_bak = ""
	SaveManager._persist_retry_at = -1.0
	SaveManager.fail_next = ""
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
	check(SaveManager.save_game("manual"), "baseline A written")
	await _settle()
	eq(SaveManager.persist_state, "ok", "baseline A stored")


func _settle(frames: int = 40) -> void:
	for i in frames:
		await get_tree().process_frame


func _disk() -> String:
	return FileAccess.get_file_as_string(SaveManager.main_path)


func _wait_retry() -> void:
	for i in int((SaveManager.PERSIST_RETRY_SEC + 1.0) * 60.0):
		await get_tree().process_frame


func test_checks_and_retries_run_while_paused() -> void:
	await _begin()
	_default = "failed"
	get_tree().paused = true
	check(SaveManager.save_game("manual"), "saved while paused (pause menu)")
	await _settle()
	eq(SaveManager.persist_state, "failed", "the verdict arrives while paused (the menu is not stuck on 'Saving')")
	_default = "ok"
	await _wait_retry()
	eq(SaveManager.persist_state, "ok", "the retry recovers while still paused")
	check(get_tree().paused, "the game stayed paused throughout")
	_reset_sm()


func test_qa_held_retry_does_not_write_new_events() -> void:
	await _begin()
	_default = "failed"
	GameState.commit("T:EVENT_A", [{"op": "currency", "amount": 5}], "system", false)
	check(SaveManager.save_game("manual"), "save with EVENT_A")
	await _settle()
	eq(SaveManager.persist_state, "failed", "not stored")
	SaveManager.hold_autosaves()
	GameState.commit("QA:NEW", [{"op": "currency", "amount": 21}], "system", false)
	await _wait_retry()
	check(_disk().contains("T:EVENT_A"), "the retry rewrote the failed snapshot")
	check(not _disk().contains("QA:NEW"), "an event committed during hold_autosaves() was NOT written by the retry")
	_reset_sm()


func test_qa_failed_retry_write_keeps_retrying() -> void:
	await _begin()
	_default = "failed"
	check(SaveManager.save_game("manual"), "save")
	await _settle()
	SaveManager.fail_next = "write"
	await _wait_retry()
	check(SaveManager._persist_retry_at > 0.0, "after the retry's own write failed, the next retry is scheduled (%.1f)" % SaveManager._persist_retry_at)
	eq(SaveManager.persist_state, "failed", "still failed (told)")
	_default = "ok"
	await _wait_retry()
	eq(SaveManager.persist_state, "ok", "and it recovers")
	_reset_sm()


func test_newer_save_and_import_replace_the_snapshot_late_answers_ignored() -> void:
	await _begin()
	_default = "failed"
	GameState.commit("T:EVENT_B", [{"op": "currency", "amount": 3}], "system", false)
	check(SaveManager.save_game("manual"), "save B")
	var sha_b := SaveManager._written_sha
	await _settle()
	GameState.commit("T:EVENT_C", [{"op": "currency", "amount": 4}], "system", false)
	check(SaveManager.save_game("manual"), "save C (consecutive)")
	_verdict[sha_b] = "ok"  # a late 'ok' for the older version
	await _settle()
	check(SaveManager.persist_state != "ok", "an answer for B does not mark C stored (%s)" % SaveManager.persist_state)
	await _wait_retry()
	check(_disk().contains("T:EVENT_C"), "retries target the newest snapshot (C)")
	# Import replaces the waiting snapshot.
	GameState.new_game()
	GameState.commit("T:IMPORTED_D", [{"op": "currency", "amount": 9}], "system", false)
	var d_text := SaveCodec.encode(GameState.data)
	check(SaveManager.import_text(d_text)["ok"], "import D")
	eq(SaveManager.check_reason, "import", "the check is about the import")
	await _wait_retry()
	check(_disk().contains("T:IMPORTED_D") and not _disk().contains("T:EVENT_C"), "the retry writes the import, not the replaced save")
	_reset_sm()


func test_abandon_restores_the_stored_version() -> void:
	await _begin()
	var stored := _disk()
	_default = "failed"
	GameState.commit("T:VICTORY", [{"op": "currency", "amount": 200}], "story", false)
	check(not await SaveManager.save_and_confirm("decisive"), "decisive save not confirmed (browser did not store it)")
	check(_disk().contains("T:VICTORY"), "the in-memory slot holds the unconfirmed result")
	SaveManager.abandon_unsaved()
	eq(_disk(), stored, "abandoned: the slot is back to the stored version")
	_default = "ok"
	await _wait_retry()
	check(not _disk().contains("T:VICTORY"), "no retry wrote the abandoned result back")
	eq(SaveManager.persist_state, "", "nothing pending")
	_reset_sm()


## Runs the World's decisive flow while the bot answers its prompt.
func _drive_decisive() -> bool:
	var h := {"done": false, "res": false}
	_run_decisive(h)
	for i in 1800:
		if h["done"]:
			break
		await bot._frames(1)
	check(h["done"], "the decisive flow finished")
	return h["res"]


func _run_decisive(h: Dictionary) -> void:
	h["res"] = await bot.world._persist_or_title()
	h["done"] = true


## The real decisive flow (Boss victory / resolution use it): failed -> the
## player chooses the title -> nothing of the result survives in the slot.
func test_decisive_flow_waits_and_title_abandons() -> void:
	await _resolved("STABILIZE", "TOWN_LIBRARY", 50, [])
	SaveManager.autosave_enabled = false
	_default = "ok"
	_verdict = {}
	SaveManager.persist_probe = _probe
	check(SaveManager.save_game("manual"), "stored baseline")
	await _settle()
	var stored := _disk()
	_default = "failed"
	GameState.commit("T:DECISIVE", [{"op": "currency", "amount": 77}], "story", false)
	var titled := [false]
	bot.world.title_requested.connect(func() -> void: titled[0] = true)
	bot.choices = [1]  # "title without saving"
	var res: bool = await _drive_decisive()
	check(not res, "the decisive result was not confirmed")
	check(titled[0], "the player chose the title")
	eq(_disk(), stored, "the slot holds the last stored version")
	await _wait_retry()
	check(not _disk().contains("T:DECISIVE"), "and no retry wrote it later")
	_reset_sm()
	await _stop()
	# Confirmed path.
	await _resolved("STABILIZE", "TOWN_LIBRARY", 50, [])
	SaveManager.autosave_enabled = false
	_default = "ok"
	SaveManager.persist_probe = _probe
	GameState.commit("T:DECISIVE_OK", [{"op": "currency", "amount": 77}], "story", false)
	check(await _drive_decisive(), "confirmed: the game moves on")
	check(_disk().contains("T:DECISIVE_OK"), "stored")
	check(not get_tree().paused, "unpaused afterwards")
	_reset_sm()
	await _stop()
