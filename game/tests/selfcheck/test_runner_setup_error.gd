extends TestCase
## Runner self-check, NOT part of the normal suite (lives outside res://tests
## top level). Every GameState reset logs an error from a signal callback,
## outside any test body. The runner must count it and exit non-zero.
## Driven by tools/check_runner_selfcheck.py.


func _ready() -> void:
	GameState.state_changed.connect(_on_state)


func _exit_tree() -> void:
	GameState.state_changed.disconnect(_on_state)


func _on_state(event_id: String) -> void:
	if event_id == "NEW_GAME":
		push_error("SELFCHECK_SETUP_ERROR")


func test_body_is_clean() -> void:
	check(true, "the body itself passes; only the reset logged an error")
