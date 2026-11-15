class_name TestCase
extends Node
## Minimal assertion base for the headless test runner.

var failures: Array[String] = []
var current := ""


func check(cond: bool, msg: String) -> void:
	if not cond:
		failures.append("%s: %s" % [current, msg])


func eq(actual: Variant, expected: Variant, msg: String = "") -> void:
	if typeof(actual) != typeof(expected) and not (typeof(actual) in [TYPE_INT, TYPE_FLOAT] and typeof(expected) in [TYPE_INT, TYPE_FLOAT]):
		failures.append("%s: %s expected %s (%s) got %s (%s)" % [current, msg, str(expected), type_string(typeof(expected)), str(actual), type_string(typeof(actual))])
	elif actual != expected:
		failures.append("%s: %s expected %s got %s" % [current, msg, str(expected), str(actual)])


## Fresh state with the given flags set and NPCs met (bypasses commit()).
func make_state(flags: Array = [], met: Array = []) -> Dictionary:
	var s := SaveCodec.fresh_state()
	for f in flags:
		s["world"]["flags"][f] = true
	for n in met:
		s["npcs"][n]["met"] = true
	return s


func fixture() -> Dictionary:
	var path := ProjectSettings.globalize_path("res://").path_join("../fixtures/ai_npc_cases.json")
	var f := FileAccess.open(path, FileAccess.READ)
	assert(f != null, "fixtures/ai_npc_cases.json not found at " + path)
	return SaveCodec.normalize(JSON.parse_string(f.get_as_text()))


## --- Skips and expected errors (counted separately by the runner) ---------

var skipped_reason := ""
## Substrings of engine/script errors this test deliberately provokes.
var expected_errors: Array[String] = []


## Marks the current test SKIPPED (never reported as PASS).
func skip(reason: String) -> void:
	skipped_reason = reason


## Declares that the current test intentionally triggers an error containing
## `fragment`; any other error still fails the test.
func expect_error(fragment: String) -> void:
	expected_errors.append(fragment)
