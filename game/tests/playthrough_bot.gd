class_name PlaythroughBot
extends Node
## Plays the real World scene with scripted controller input: walks, jumps,
## fights, presses "interact" on the same Interactable the E key would use,
## and answers dialogue from a choice queue. Used by test_playthrough.gd and
## the windowed capture. All movement goes through Player physics.

signal log_line(text: String)

var world: Node = null
var choices: Array = []
var text_answers: Array = []     # typed answers for text prompts (S04 own words)
## false: leave open choices unanswered (a test answers them itself).
var auto_answer := true
var deaths := 0
var frames := 0
var shot_cb: Callable          # optional: await shot_cb.call(name) for captures
var shot_lines := {}            # dialogue line id -> capture name (taken when shown)
var shot_choices: Array = []    # capture names for the next choices ("" = none)
## Video pacing (0 = off, the default for every test): frames a fully typed
## line stays up, plus frames per character; frames a choice list stays up.
var line_hold := 0
var hold_per_char := 0.0
var choice_hold := 0
var _held_text := ""
var _held := 0
var _choice_held := 0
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
			await wait_idle()  # arrival scenes (S04 invitation, C20) play to the end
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
		if line_hold > 0:  # video pacing: let the line type out, then leave it up to be read
			if box._typing_tween and box._typing_tween.is_running():
				return
			if _held_text != box._text.text:
				_held_text = box._text.text
				_held = 0
			_held += 1
			if _held < line_hold + int(box._text.text.length() * hold_per_char):
				return
			_held_text = ""
		elif box._typing_tween and box._typing_tween.is_running():
			box._typing_tween.kill()
			box._text.visible_ratio = 1.0
		if shot_cb.is_valid():
			for key in shot_lines.keys():
				var lt: String = Loc.line_text(key)
				if box._text.text == lt or (lt.contains("%s") and box._text.text.begins_with(lt.split("%s")[0])):
					var name: String = shot_lines[key]
					shot_lines.erase(key)
					await shot_cb.call(name)
					break
		box._advance.emit()
	elif box._mode == "input":
		if box.awaiting_text and auto_answer:  # a text answer (S04 own words): next queued text, else Esc
			box._free_text.emit(String(text_answers.pop_front()) if not text_answers.is_empty() else "")
	elif box._mode == "choice":
		if not auto_answer or not box.awaiting_choice:
			return  # answer only once the choice is really listening
		if choice_hold > 0:
			_choice_held += 1
			if _choice_held < choice_hold:
				return
			_choice_held = 0
		if shot_cb.is_valid() and not shot_choices.is_empty():
			var cname: String = shot_choices.pop_front()
			if cname != "":
				await shot_cb.call(cname)
		var pick: int = choices.pop_front() if not choices.is_empty() else 0
		box._choice_made.emit(pick)


func wait_idle() -> void:
	for i in 3000:
		await _frames(1)
		if _reloading or not is_instance_valid(world):
			return  # an area change replaced the world; wait_area() takes over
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
		if not is_instance_valid(world) or not is_instance_valid(p):
			return false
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
		if _reloading or not is_instance_valid(p):
			return false  # an area change replaced the world mid-walk
		stuck = stuck + 1 if absf(p.velocity.x) < 5.0 and p.is_on_floor() else 0
	say("walk_to(%.0f) timed out at %.0f,%.0f" % [x, player().position.x, player().position.y])
	return false


func _nearest_enemy(r: float) -> Enemy:
	var best: Enemy = null
	var best_d := r
	for e in get_tree().get_nodes_in_group("enemies"):
		if e is Enemy and e.state != "dead" and not e.immortal and is_instance_valid(e) and not e is WardenBoss:
			var d: float = e.global_position.distance_to(player().global_position)
			if d < best_d and absf(e.global_position.y - player().global_position.y) < 80:
				best_d = d
				best = e
	return best


## Fights until no enemy is near. Warrior: close in and combo + skills.
## Mage: keep distance and cast bolts/skills.
const READ_WARNINGS := ["MOSS_SHELL", "THORN_VINE", "FOREST_ROOTBINDER"]


func fight(radius: float = 260.0) -> void:
	var c := player().combat
	for i in 3600:
		var e := _nearest_enemy(radius)
		if e != null and READ_WARNINGS.has(e.enemy_id):
			# Round 12 enemies: answer their warnings like a player (shared fighter).
			e.target = player()
			await preload("res://tests/enemy_fighter.gd").fight(player(), e, 120.0, _autopilot_dialogue)
			player().input_override = {}
			c.input_override = null
			continue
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


## Jumps straight up (optionally drifting sideways) and waits to land.
func jump_up(dir: float = 0.0, hold: int = 30) -> void:
	_input_set(dir, true, true)
	for j in hold:
		await _frames(1)
		player().input_override["jump_held"] = true
	_input_set(0.0)
	for j in 60:
		await _frames(1)
		if player().is_on_floor():
			break
	await _frames(4)


func y() -> float:
	return player().position.y


## --- Old Mine traversal -------------------------------------------------------

## Drop onto the stuck lift, take the fuse plate, climb out via the niche.
func mine_fetch_fuse() -> bool:
	await walk_to(tile_x(33.5), 6.0)
	await _frames(40)
	if absf(y() - 544.0) > 4.0:
		say("not on the stuck lift (y=%.0f)" % y())
		return false
	if not await use_id("fuse_plate"):
		return false
	await walk_to(tile_x(31.5), 4.0)
	await jump_up()
	await jump_up()
	await jump_up(-1.0, 40)
	await walk_to(tile_x(29.5), 6.0)
	return absf(y() - 320.0) < 4.0


## Running jump over the open lift shaft (x32-34) while the lift is stuck.
func cross_lift_gap(east: bool) -> bool:
	var start := tile_x(27) if east else tile_x(39)
	var edge := 31.6 * 32.0 if east else 35.4 * 32.0
	await walk_to(start, 6.0)
	var dir := 1.0 if east else -1.0
	for i in 240:
		var p := player()
		var past: bool = p.position.x >= edge if east else p.position.x <= edge
		_input_set(dir, past and p.is_on_floor(), past)
		await _frames(1)
		if not p.is_on_floor() and past:
			break
	for i in 90:
		player().input_override = {"dir": dir, "jump_held": true}
		await _frames(1)
		if player().is_on_floor():
			break
	_input_set(0.0)
	await _frames(5)
	var ok: bool = absf(y() - 320.0) < 4.0 and ((player().position.x > 35 * 32) if east else (player().position.x < 32 * 32))
	if not ok:
		say("gap jump failed at %.0f,%.0f" % [player().position.x, y()])
	return ok


func ride_lift() -> bool:
	await walk_to(tile_x(33), 6.0)
	await _frames(10)
	var ride: Interactable = world.area.lift.get_node("I_lift_ride")
	for i in 30:
		if player().interact_target == ride:
			break
		await _frames(1)
	if player().interact_target != ride:
		say("lift ride not targeted")
		return false
	ride.interact(player())
	await _frames(5)
	for i in 900:
		await _frames(1)
		if not world.area.lift_moving:
			break
	await _frames(10)
	return true


## Down the side shaft: hole -> plank -> pocket -> break the boulder -> gap.
## Down + Jump through a one-way plank; waits to land below.
func drop_through() -> void:
	player().input_override = {"dir": 0.0, "jump": true, "jump_held": false, "down": true}
	await _frames(2)
	_input_set(0.0)
	for i in 90:
		await _frames(1)
		if player().is_on_floor() and i > 4:
			break
	await _frames(4)


func side_shaft_down() -> bool:
	await walk_to(tile_x(45.5), 6.0)
	await _frames(30)
	await drop_through()  # plank row 12 -> plank row 14
	await drop_through()  # plank row 14 -> pocket floor
	if absf(y() - 544.0) > 4.0:
		say("not in the side-shaft pocket (y=%.0f)" % y())
		return false
	await walk_to(tile_x(55.5), 6.0)  # fights the boulder on the way
	for i in 600:
		if not is_instance_valid(world.area.get_node_or_null("Breakable_boulder_side_shaft")):
			break
		await fight(200.0)
		await _frames(1)
	await walk_to(tile_x(57.5), 6.0)
	await _frames(40)  # falls through the gap onto plank row 19
	await drop_through()
	await drop_through()
	await walk_to(tile_x(60.5), 6.0)
	return absf(y() - 800.0) < 4.0


## Back up the side shaft: planks under the gap, pocket, planks under the hole.
func side_shaft_up() -> bool:
	await walk_to(tile_x(57.5), 4.0)
	await jump_up()
	await jump_up()
	await jump_up(-1.0, 40)
	await walk_to(tile_x(45.5), 4.0)
	await jump_up()
	await jump_up()
	await jump_up(1.0, 40)
	await walk_to(tile_x(48.5), 6.0)
	return absf(y() - 320.0) < 4.0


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


## --- The road to the tower (R23: it runs on past the forest) --------------------

## From town: out of the east gate (`pick` answers the S04 fallback offered
## there; staying for the night keeps Lian in town, and she sets out again),
## across the forest and up the tower road at its far end.
func town_to_tower(pick: Array = []) -> bool:
	if String(GameState.data["player"]["area"]) == "town":
		if not await use_id("to_forest", pick):
			return false
		if String(GameState.data["player"]["area"]) == "town":  # stayed for the night
			await wait_idle()
			if not await use_id("to_forest"):
				return false
	if not await wait_area("forest"):
		return false
	return await forest_to_tower()


## Across the forest pit (repaired bridge, or the canopy high route) to the
## tower road; true once at the tower forecourt.
func forest_to_tower() -> bool:
	for attempt in 3:
		if player().position.x >= tile_x(42) and player().position.y < 470.0:
			break
		await walk_to(tile_x(24))
		await fight()
		if GameState.has_flag("F_BRIDGE_FIXED"):
			await walk_to(tile_x(45))
		else:
			await take_high_route()
		if player().position.y >= 470.0:  # fell into the pit: out by its escape steps
			await walk_to(tile_x(28), 6.0)
	if player().position.x < tile_x(42):
		say("could not cross the forest pit")
		return false
	if not await use_id("tower_road"):
		return false
	return String(GameState.data["player"]["area"]) == "tower" and await wait_area("tower")


## Back from the forecourt on foot: into the forest, through it (east to west
## the pit has escape steps on the town side), out to town.
func tower_to_town(pick: Array = []) -> bool:
	if world.area.def["id"] == "tower":
		if not await walk_to(tile_x(2), 6.0, 4800):
			return false
		if not await use_id("to_forest") or not await wait_area("forest"):
			return false
	if not await walk_to(tile_x(2), 6.0, 7200):
		return false
	return await use_id("to_town", pick) and await wait_area("town")


## --- Archive and tower traversal ---------------------------------------------------

## Archive: from the ground onto the rolling ladder (row 11), then through the
## one-way gallery planks (row 8). Only possible once the ladder is set.
func archive_climb_gallery() -> bool:
	await walk_to(tile_x(37.5), 4.0)
	await jump_up()
	if absf(y() - 352.0) > 4.0:
		say("not on the rolling ladder (y=%.0f)" % y())
		return false
	await jump_up()
	if absf(y() - 256.0) > 4.0:
		say("not on the gallery (y=%.0f)" % y())
		return false
	return true


## Off the east end of the gallery back to the floor.
func archive_leave_gallery() -> bool:
	await walk_to(tile_x(64), 8.0)
	await _frames(30)
	return absf(y() - 448.0) < 4.0


## Tower forecourt: up the collapsed scaffold (rows 11 -> 8 -> 5); each step
## overlaps the next by one tile, so every step is a straight jump up.
func tower_climb_scaffold() -> bool:
	for step in [[45.5, 352.0], [49.5, 256.0], [54.5, 160.0]]:
		await walk_to(tile_x(step[0]), 4.0)
		await jump_up()
		if absf(y() - step[1]) > 4.0:
			say("scaffold step at x%.1f failed (y=%.0f)" % [step[0], y()])
			return false
	await walk_to(tile_x(57), 4.0)
	return absf(y() - 160.0) < 4.0


## Tower maintenance bay: up to the upper gate (rows 11 -> 8), straight jumps.
func bay_climb_upper_gate() -> bool:
	for step in [[55.5, 352.0], [59.5, 256.0]]:
		await walk_to(tile_x(step[0]), 4.0)
		await jump_up()
		if absf(y() - step[1]) > 4.0:
			say("bay platform step at x%.1f failed (y=%.0f)" % [step[0], y()])
			return false
	await walk_to(tile_x(62), 4.0)
	return absf(y() - 256.0) < 4.0


## Off the east end of the upper platform back to the bay floor.
func bay_leave_platform() -> bool:
	await walk_to(tile_x(66), 8.0)
	await _frames(30)
	return absf(y() - 448.0) < 4.0


## --- Warden (C26) --------------------------------------------------------------

## Fights the Warden like a player reading its warnings: jump the floor sweep
## and the ripples, step out of warned columns (crystal wave by wave), and
## attack in the openings (P3: only while the core is exposed). Never reads
## hidden numbers; only what the warnings show. Returns true on victory.
func fight_warden(b: WardenBoss, max_seconds: float = 420.0) -> bool:
	var c := player().combat
	var mage := c.class_id == "MAGE"
	var hold := 0          # frames the jump button stays held (a full jump)
	var escape := NAN      # where to stand for the current warning
	var seen := ""
	for i in int(max_seconds * 60.0):
		if _reloading or not is_instance_valid(world) or not is_instance_valid(b):
			return is_instance_valid(world) and GameState.has_flag("BOSS_DEFEATED")
		if b.stage == "dead":
			_input_set(0.0)
			c.input_override = null
			await _frames(30)
			return true
		var p := player()
		var px := p.global_position.x
		var dir := 0.0
		var jump := false
		var attack := false
		var threatened := false
		if b.stage == "warn" or b.stage == "act":
			var left := b.stage_len - b.stage_time
			if b.attack == "SWEEP":
				threatened = true
				if b.stage == "warn" and left <= 0.16 and p.is_on_floor():
					jump = true
			elif b.attack == "RIPPLE" or b.attack == "RIPPLE2":
				# A ripple born right beside the Warden: jump as its warning ends.
				if absf(px - b.position.x) < 150.0:
					threatened = true
					var born := (b.stage == "warn" and left <= 0.12) or (b.attack == "RIPPLE2" and b.stage == "act" and b.stage_time >= 0.58 and b.stage_time <= 0.64)
					if born and p.is_on_floor():
						jump = true
			else:
				var key := "%s/%d/%d/%s" % [b.attack, b._idx, b._wave, str(b.zones)]
				if key != seen:
					seen = key
					escape = NAN
				if is_nan(escape) and b.danger_at(px):
					escape = _escape_x(b, px)
				if not is_nan(escape):
					threatened = true
					if absf(escape - px) > 6.0:
						dir = signf(escape - px)
		for r in b.ripples:
			if is_instance_valid(r):
				var d: float = r.position.x - px
				if signf(d) == -signf(r.speed) and absf(d) < 64.0 and absf(d) > 30.0 and p.is_on_floor():
					jump = true
					threatened = true
		if not threatened and b.can_be_hurt():
			var want := b.position.x - (190.0 if mage else 70.0)
			if absf(want - px) > 12.0:
				dir = signf(want - px)
			p.facing = 1
			attack = i % (17 if mage else 12) == 0
		elif not threatened:
			var rest := b.position.x - (190.0 if mage else 120.0)
			if absf(rest - px) > 12.0:
				dir = signf(rest - px)
		if jump:
			hold = 20
		_input_set(dir, jump, hold > 0)
		hold -= 1
		var inp := {"attack": attack, "attack_held": attack}
		if attack and i % 90 == 45:
			inp["skill_1"] = true
		c.input_override = inp
		await _frames(1)
	c.input_override = null
	say("fight_warden timed out (phase %d, hp %d)" % [b.phase, b.hp])
	return false


## Nearest x outside every zone of the coming wave.
func _escape_x(b: WardenBoss, px: float) -> float:
	var best := px
	var best_d := INF
	var x := b.arena_left + 20.0
	while x < b.arena_right - 20.0:
		if not b.danger_at(x) and not b.danger_at(x - 14.0) and not b.danger_at(x + 14.0) and absf(x - b.position.x) > 60.0 and absf(x - px) < best_d:
			best_d = absf(x - px)
			best = x
		x += 8.0
	return best
