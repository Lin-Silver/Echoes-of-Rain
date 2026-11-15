class_name PlaythroughBot
extends Node
## Plays the real World scene with scripted controller input: walks, jumps,
## fights, presses "interact" on the same Interactable the E key would use,
## and answers dialogue from a choice queue. Used by test_playthrough.gd and
## the windowed capture. All movement goes through Player physics.

signal log_line(text: String)

var world: Node = null
var choices: Array = []
var deaths := 0
var frames := 0
var shot_cb: Callable
const WORLD := "res://scenes/world/world.tscn"


func start_world() -> void:
	if is_instance_valid(world):
		world.queue_free()
		await get_tree().process_frame
	await get_tree().process_frame  # root may still be setting up children
	world = load(WORLD).instantiate()
	get_tree().root.add_child(world)
	world.area_change_requested.connect(func(_a: String) -> void: _reload.call_deferred())
	world.player.combat.died.connect(func() -> void: deaths += 1)
	await _frames(3)


var _reloading := false


func _reload() -> void:
	_reloading = true
	await start_world()
	_reloading = false


func wait_area(area_id: String) -> bool:
	for i in 600:
		await _frames(1)
		if not _reloading and is_instance_valid(world) and world.area.def["id"] == area_id:
			await _frames(5)
			return true
	return false


func player() -> Player:
	return world.player


func say(t: String) -> void:
	log_line.emit(t)
	print("  [bot] ", t)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
		frames += 1
		await _autopilot_dialogue()


## Advances dialogue lines and answers choices from the queue (default 0).
func _autopilot_dialogue() -> void:
	if not is_instance_valid(world):
		return
	var box: DialogueBox = world.dialogue
	if not box.active:
		return
	if box._mode == "line":
		if box._typing_tween and box._typing_tween.is_running():
			box._typing_tween.kill()
			box._text.visible_ratio = 1.0
		box._advance.emit()
	elif box._mode == "choice":
		var pick: int = choices.pop_front() if not choices.is_empty() else 0
		box._choice_made.emit(pick)


func wait_idle() -> void:
	for i in 3000:
		await _frames(1)
		if not (world.dialogue.active or world._busy):
			return


func _input_set(dir: float, jump: bool = false, held: bool = false) -> void:
	player().input_override = {"dir": dir, "jump": jump, "jump_held": held}


## Walks to x (fighting anything in the way). Jumps when blocked.
func walk_to(x: float, tol: float = 10.0, max_frames: int = 2400) -> bool:
	var stuck := 0
	for i in max_frames:
		if _reloading:
			return false
		var p := player()
		var dx := x - p.position.x
		if absf(dx) <= tol:
			_input_set(0.0)
			await _frames(2)
			return true
		var foe := _nearest_enemy(170.0)
		if foe != null:
			await fight()
			continue
		var dir := signf(dx)
		if stuck > 8:
			_input_set(dir, true, true)
			for j in 18:
				await _frames(1)
				player().input_override["jump_held"] = true
			stuck = 0
			continue
		_input_set(dir)
		await _frames(1)
		stuck = stuck + 1 if absf(p.velocity.x) < 5.0 and p.is_on_floor() else 0
	say("walk_to(%.0f) timed out at %.0f,%.0f" % [x, player().position.x, player().position.y])
	return false


func _nearest_enemy(r: float) -> Enemy:
	var best: Enemy = null
	var best_d := r
	for e in get_tree().get_nodes_in_group("enemies"):
		if e is Enemy and e.state != "dead" and not e.immortal and is_instance_valid(e):
			var d: float = e.global_position.distance_to(player().global_position)
			if d < best_d and absf(e.global_position.y - player().global_position.y) < 80:
				best_d = d
				best = e
	return best


## Fights until no enemy is near. Warrior: close in and combo + skills.
## Mage: keep distance and cast bolts/skills.
func fight(radius: float = 260.0) -> void:
	var c := player().combat
	for i in 3600:
		var e := _nearest_enemy(radius)
		if e == null:
			_input_set(0.0)
			c.input_override = null
			return
		var p := player()
		var dx := e.global_position.x - p.global_position.x
		var face := signf(dx) if dx != 0.0 else 1.0
		var want := 34.0 if c.class_id == "WARRIOR" else 150.0
		var dir := 0.0
		if absf(dx) > want + 12.0:
			dir = face
		_input_set(dir)
		p.facing = int(face)
		var inp := {"attack": false, "attack_held": false}
		if i % 12 == 0 and absf(dx) <= want + 40.0:
			inp["attack"] = true
			inp["attack_held"] = true
		if i % 90 == 45:
			inp["skill_1"] = true
		c.input_override = inp
		await _frames(1)
		if _reloading:
			return
	say("fight timed out")


## Walks to an interactable and uses it like pressing E, then waits until
## the resulting dialogue/menu flow has finished.
func use(node: Interactable, pick: Array = [], climb: bool = false) -> bool:
	choices = pick.duplicate()
	if not await walk_to(node.global_position.x, 8.0):
		return false
	if climb:
		_input_set(0.0, true, true)
		for j in 30:
			await _frames(1)
			player().input_override["jump_held"] = true
		_input_set(0.0)
		await _frames(20)
	for i in 30:
		if player().interact_target == node:
			break
		await _frames(1)
	if player().interact_target != node:
		say("interact target mismatch at %s (got %s)" % [node.name, str(player().interact_target)])
		return false
	node.interact(player())
	await _frames(2)
	await wait_idle()
	return true


func use_id(id: String, pick: Array = [], climb: bool = false) -> bool:
	var it: Interactable = world.area.interactables.get(id)
	if it == null:
		say("no interactable " + id)
		return false
	return await use(it, pick, climb)


func use_npc(npc_id: String, pick: Array = []) -> bool:
	var n: Npc = world.area.npcs.get(npc_id)
	if n == null:
		say("no npc " + npc_id)
		return false
	return await use(n.interactable, pick)


func tile_x(t: float) -> float:
	return t * 32.0 + 16.0


## Canopy high route over the broken bridge (forest x30-43).
func take_high_route() -> bool:
	await walk_to(tile_x(30.5), 6.0)
	_input_set(0.0, true, true)
	for j in 40:
		await _frames(1)
		player().input_override["jump_held"] = true
	_input_set(0.0)
	await _frames(10)
	if player().position.y > 360:
		say("failed to reach first plank y=%.0f" % player().position.y)
		return false
	_input_set(1.0, true, true)
	for j in 40:
		await _frames(1)
		player().input_override["jump_held"] = true
	await walk_to(tile_x(44.5), 8.0)
	return player().position.x > tile_x(42)
