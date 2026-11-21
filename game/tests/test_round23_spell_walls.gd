extends TestCase
## Round 23: spells stop at walls. A bolt fired at the forest's raised ground
## (column 80, row 13) bursts at the wall instead of flying through it, and an
## area spell cast toward the wall lands on Lian's side of it.

var area: GameArea
var player: Player


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _spawn(tx: int) -> void:
	GameState.new_game()
	GameState.commit("CLS", [{"op": "set_player", "key": "class_id", "value": "MAGE"}], "story", false)
	area = GameArea.new()
	add_child(area)
	area.load_area("forest")
	player = Player.new()
	area.add_child(player)
	player.input_override = {}
	player.combat.input_override = {}
	player.position = Vector2(tx * 32 + 16, area.ground_y_at(tx * 32 + 16) - 1)
	player.facing = 1
	await _frames(5)


func test_bolt_bursts_at_wall() -> void:
	await _spawn(76)
	var wall_x := 80 * 32
	player.combat.input_override = {"attack": true, "attack_held": true}
	await _frames(2)
	player.combat.input_override["attack_held"] = false
	var max_x := 0.0
	var seen := false
	var bursts := 0
	for i in 60:
		await _frames(1)
		for c in area.get_children():
			if c is Projectile:
				seen = true
				max_x = maxf(max_x, c.position.x)
			elif c is AnimatedSprite2D or c is Polygon2D:
				bursts += 1
	check(seen, "the bolt flew")
	check(max_x <= wall_x + 8.0, "the bolt never passed the wall (max x %.0f, wall %d)" % [max_x, wall_x])
	check(bursts > 0, "an impact was left at the wall")
	check(area.get_children().filter(func(c: Node) -> bool: return c is Projectile).is_empty(), "the bolt is gone")
	area.queue_free()
	await get_tree().process_frame


func test_area_spell_lands_before_wall() -> void:
	await _spawn(78)
	var at: Vector2 = player.combat._ahead(player.global_position + Vector2(0, -26), 120.0)
	check(at.x < 80 * 32, "the fire burst lands before the wall (x %.0f)" % at.x)
	var open: Vector2 = player.combat._ahead(player.global_position + Vector2(0, -26), -120.0)
	eq(int(open.x), int(player.global_position.x - 120.0), "nothing in the way: the full distance")
	area.queue_free()
	await get_tree().process_frame
