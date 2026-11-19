extends TestCase
## The isolated animation preview (tests/anim_preview.gd) must slice 2x
## strips on their source grid and draw the game's real attack areas.

const Preview := preload("res://tests/anim_preview.gd")


## Front edge of each warrior swing = what PlayerCombat really hits: the
## Hitbox node is scaled by reach / (40, 30), offset (28, -28) included.
func test_attack_areas_follow_the_game() -> void:
	var edges := [48.0, 52.8, 62.4]
	for i in 3:
		var box: Array = Preview.attack_box("lian_warrior", "attack_%d" % (i + 1))
		var reach: Vector2 = CombatRules.WARRIOR["combo"][i]["reach"]
		eq(box[0], reach, "swing %d size" % (i + 1))
		check(absf(box[1].x + box[0].x / 2.0 - edges[i]) < 0.01, "swing %d front edge %.1f" % [i + 1, box[1].x + box[0].x / 2.0])
	var pounce: Array = Preview.attack_box("rain_wolf", "pounce")
	eq(pounce, [Vector2(52, 26), Vector2(0, -13)], "wolf pounce")
	eq(Preview.attack_box("lian_mage", "idle"), [], "no attack area on idle")


## Every delivered manifest slices without errors at its density.
func test_delivered_strips_slice_on_the_source_grid() -> void:
	var dirs := ["res://assets/art/sprites/lian_warrior", "res://assets/art/sprites/lian_mage",
		"res://assets/art/sprites/rain_wolf", "res://assets/art/vfx/warrior_slashes"]
	for dir in dirs:
		if not FileAccess.file_exists(dir.path_join("manifest.json")):
			continue
		var p: Node2D = Preview.new()
		var m: Dictionary = p._load_manifest(dir)
		check(not m.is_empty(), "manifest " + dir)
		var d := Preview.density_of(m)
		for anim in m["animations"].keys():
			var frames: Array = p._frames_for(m, dir, anim)
			eq(frames.size(), int(m["animations"][anim]["frames"]), "%s %s frames" % [dir.get_file(), anim])
			if not frames.is_empty():
				eq((frames[0] as AtlasTexture).region.size, Vector2(m["frame_size"][0], m["frame_size"][1]) * d, "%s %s source cell" % [dir.get_file(), anim])
		eq(p.errors, [] as Array[String], "no slicing errors in " + dir)
		p.free()
