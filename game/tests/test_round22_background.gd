extends TestCase
## Round 22 (user report 2026-11-20, mine lower level): the far and mid
## backgrounds stood only on the start level, so the mine's lower level had no
## background; the mine's near strip (hard-cut tunnel mouths) lay over the floor.


func _area(id: String) -> GameArea:
	GameState.new_game()
	var a := GameArea.new()
	add_child(a)
	a.load_area(id)
	return a


## Background sprites (formal art) and the world y range each one covers.
func _covers(a: GameArea, y: float) -> int:
	var n := 0
	for p in a.get_children():
		if p is Parallax2D and p.name != "Near" and p.name != "Fog":
			for s in p.get_children():
				if s is Sprite2D and s.texture != null:
					var top: float = s.position.y
					var h: float = s.texture.get_height() * s.scale.y
					if y >= top and y <= top + h:
						n += 1
	return n


func test_mine_lower_level_has_a_background() -> void:
	var a := _area("mine")
	eq(a.background_grounds(), [320.0, 800.0], "start level and lower level")
	check(_covers(a, 200.0) >= 2, "upper level: far and mid behind it")
	check(_covers(a, 700.0) >= 2, "lower level air (rows 18-24): far and mid behind it")
	# The upper level's own far layer is drawn last, so nothing of the lower
	# copy shows on the upper level (it reaches up to y 260).
	var tops: Array = []
	for p in a.get_children():
		if p is Parallax2D and p.name != "Near" and p.name != "Fog":
			for s2 in p.get_children():
				if s2 is Sprite2D:
					tops.append(s2.position.y)
	eq(tops, [260.0, 260.0, -220.0, -220.0], "lower copy first, upper copy drawn over it")
	check(a.find_child("Near", false, false) != null, "the redrawn near strip is on (R22 art)")
	a.queue_free()
	await get_tree().process_frame


func test_single_level_areas_unchanged() -> void:
	for id in ["town", "forest", "archive", "tower", "tower_inner"]:
		var a := _area(id)
		eq(a.background_grounds().size(), 1, id + ": one ground line")
		if id in ["town", "forest"]:
			check(a.find_child("Near", false, false) != null, id + ": near strip still drawn")
		a.queue_free()
		await get_tree().process_frame
