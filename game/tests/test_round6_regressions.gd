extends TestCase
## Regression tests for independent review R6-01 (4a47b27): NPC inventories
## are validated before any default filling or id migration consumes them.
## Each asserts the CORRECT behaviour. (R6-02 is checked by
## tools/check_runner_selfcheck.py, which needs its own runner process.)

const OLD_SAVE := "res://tests/fixtures/save_forest_milestone_4f0e540.json"


func _read(path: String) -> String:
	var f := FileAccess.open(path, FileAccess.READ)
	return "" if f == null else f.get_as_text()


func _sha(path: String) -> String:
	return _read(path).sha256_text() if FileAccess.file_exists(path) else ""


## Valid hash from the production encoder; the runner fails this test on any
## engine/script error, so "rejected" here also means "rejected cleanly".
func _bad_inventory(npc: String, inv: Variant) -> String:
	var s := SaveCodec.fresh_state()
	s["npcs"][npc]["inventory"] = inv
	return SaveCodec.encode(s)


func test_r6_01_bad_npc_inventory_rejected_without_errors() -> void:
	var cases := [
		["NPC_LING", [], "bad_npc_NPC_LING"],
		["NPC_YAN", {"ITEM_ORE_COMMON": "not-a-number"}, "bad_npc_NPC_YAN"],
		["NPC_QI", {"ITEM_ORE_COMMON": "7"}, "bad_npc_NPC_QI"],
		["NPC_YAN", {"ITEM_ORE_COMMON": -2}, "bad_npc_NPC_YAN"],
		["NPC_YAN", {"ITEM_ORE_COMMON": 1.5}, "bad_npc_NPC_YAN"],
		["NPC_YAN", {"MAT_ORE_COMMON": "3", "ITEM_ORE_COMMON": 1}, "bad_npc_NPC_YAN"],
		["NPC_GU", "ore", "bad_npc_NPC_GU"],
	]
	for c in cases:
		var d := SaveCodec.decode(_bad_inventory(c[0], c[1]))
		check(not d["ok"], "rejected: %s %s" % [c[0], JSON.stringify(c[1])])
		eq(d["error"], c[2], JSON.stringify(c[1]))
		check(d["state"].is_empty(), "no half-migrated state returned")


func test_r6_01_legal_legacy_ore_still_migrates() -> void:
	var s := SaveCodec.fresh_state()
	s["npcs"]["NPC_YAN"]["inventory"] = {"ITEM_ORE_COMMON": 3, "MAT_ORE_COMMON": 2}
	var d := SaveCodec.decode(SaveCodec.encode(s))
	check(d["ok"], "legal legacy inventory loads: " + String(d["error"]))
	eq(d["state"]["npcs"]["NPC_YAN"]["inventory"], {"MAT_ORE_COMMON": 5}, "old + new counts merged")
	var old := SaveCodec.decode(_read(OLD_SAVE))
	check(old["ok"], "4f0e540 save still loads")
	eq(int(old["state"]["npcs"]["NPC_YAN"]["inventory"]["MAT_ORE_COMMON"]), 3, "its ore migrated")


func test_r6_01_bad_inventory_import_changes_nothing() -> void:
	SaveManager.delete_all()
	check(SaveManager.import_text(_read(OLD_SAVE))["ok"], "valid save imported")
	check(SaveManager.save_game("second"), "second save -> backup exists")
	var main_sha := _sha(SaveManager.main_path)
	var bak_sha := _sha(SaveManager.backup_path)
	var mem := JSON.stringify(GameState.data, "", true)
	for bad in [_bad_inventory("NPC_LING", []), _bad_inventory("NPC_YAN", {"ITEM_ORE_COMMON": "not-a-number"})]:
		var r := SaveManager.import_text(bad)
		check(not r["ok"] and String(r["error"]).begins_with("bad_npc_"), "refused: " + String(r["error"]))
		eq(JSON.stringify(GameState.data, "", true), mem, "memory unchanged")
		eq(_sha(SaveManager.main_path), main_sha, "main slot unchanged")
		eq(_sha(SaveManager.backup_path), bak_sha, "backup unchanged")
	SaveManager.delete_all()
