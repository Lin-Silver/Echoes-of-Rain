extends TestCase
## Round 13: the save is "kept" only when the stored copy is verified. The
## browser check itself runs only on the Web (see tools/web_r13_check.py);
## here a probe stands in for it to test the state machine: checking ->
## failed (player told, retried every 5 s) -> ok (told it is stored again).


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func test_failed_persistence_is_reported_and_retried_until_stored() -> void:
	GameState.new_game()
	var seen: Array = []
	var cb := func(st: String) -> void: seen.append(st)
	SaveManager.persist_changed.connect(cb)
	var verdict := ["failed"]
	var calls := [0]
	SaveManager.persist_probe = func(_path: String, sha: String) -> String:
		calls[0] += 1
		check(sha.length() == 64, "the written bytes' SHA-256 is what gets compared")
		return verdict[0]
	check(SaveManager.save_game("manual"), "the game's own write succeeds")
	eq(SaveManager.persist_state, "checking", "not reported as kept yet")
	await _frames(30)
	eq(SaveManager.persist_state, "failed", "the stored copy did not match: failed")
	var saves := [0]
	var count := func(_ok: bool, r: String) -> void:
		if r == "persist_retry":
			saves[0] += 1
	SaveManager.saved.connect(count)
	verdict[0] = "ok"
	var t0 := SaveManager._pclock
	for i in 600:
		if SaveManager.persist_state == "ok":
			break
		await _frames(1)
	check(SaveManager.persist_state == "ok", "after the retry the stored copy matches: ok")
	check(saves[0] >= 1, "a retry save was written (%d)" % saves[0])
	check(SaveManager._pclock - t0 >= SaveManager.PERSIST_RETRY_SEC - 0.3, "retried after the pause, not in a tight loop")
	eq(seen.slice(0, 3), ["checking", "failed", "checking"], "states in order: %s" % str(seen))
	eq(seen[-1], "ok", "and finally ok")
	SaveManager.saved.disconnect(count)
	SaveManager.persist_changed.disconnect(cb)
	SaveManager.persist_probe = Callable()
	SaveManager.persist_state = ""
	SaveManager.delete_all()


func test_native_saves_skip_the_browser_check() -> void:
	GameState.new_game()
	eq(SaveManager.persist_check, OS.has_feature("web"), "only the Web build checks the browser copy")
	SaveManager.persist_state = ""
	check(SaveManager.save_game("manual"), "saved")
	eq(SaveManager.persist_state, "", "no browser check natively")
	SaveManager.delete_all()
