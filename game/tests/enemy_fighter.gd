extends RefCounted
## A player-like fighter for the new forest enemies, shared by the Round 12
## tests. It reads only what the game shows (the warning state, the marked
## thorn zones, the elite's warned attack) and answers with scripted player
## input (move, jump, dodge, attack, skill 1). It times its answers exactly,
## so it is a best case for a human player, not a difficulty measurement.

## `tick` (optional) runs after every frame: the playthrough bot passes its
## dialogue autopilot, so a scene that opens mid-fight is read and closed like a
## player would (R24: enemies hold while a dialogue box is open).
static func fight(player: Player, e: Enemy, seconds: float, tick: Callable = Callable()) -> bool:
	var c := player.combat
	var mage := c.class_id == "MAGE"
	for i in int(seconds * 60.0):
		if not is_instance_valid(e) or e.state == "dead":
			player.input_override = {}
			c.input_override = {}
			return true
		if c.hp <= 0:
			return false
		var dx := e.global_position.x - player.global_position.x
		var face := signf(dx) if dx != 0.0 else 1.0
		var mv := 0.0
		var jump := false
		var dodge := false
		var hit := false
		var want := 150.0 if mage else 30.0
		var opening := ["recover", "stagger"].has(e.state)
		match e.enemy_id:
			"MOSS_SHELL":
				var s: EnemyTypes.MossShell = e
				var back_open := int(signf(-dx)) != s.shell_dir
				if s.state == "attack" and absf(dx) < 90.0:
					dodge = true
				elif opening or back_open:
					hit = true
				else:
					# Let it come and roll (its reach is 120 px): dodge through, then hit its back.
					want = 100.0
			"THORN_VINE":
				var v: EnemyTypes.ThornVine = e
				if v.state == "telegraph":
					var rel := player.global_position.x - v.global_position.x
					var best := INF
					var goal := rel
					for z in v.zones:
						for g in [z - 64.0, z + 64.0]:
							if not v.zones.any(func(zz: float) -> bool: return absf(zz - g) < 40.0) and absf(g - rel) < absf(best - rel):
								best = g
								goal = g
					mv = signf(goal - rel) if absf(goal - rel) > 6.0 else 0.0
					want = -1.0
				else:
					hit = true
			"FOREST_ROOTBINDER":
				var r: EnemyTypes.ForestRootbinder = e
				if r.state == "telegraph":
					want = -1.0
					if r.mode == "sweep":
						if mage:
							mv = -face  # step out of the sweep
						elif r._t >= r.telegraph_time - 0.1:
							jump = true
					elif r._t >= r.telegraph_time - 0.06:
						dodge = true
				elif opening:
					hit = true
				else:
					want = 200.0 if mage else 30.0
					hit = mage or absf(dx) < 60.0
		if want >= 0.0 and mv == 0.0:
			if absf(dx) > want + 12.0:
				mv = face
			elif absf(dx) < want - 30.0 and mage:
				mv = -face
		if OS.get_environment("EOR_T15_TRACE") == "1" and i % 20 == 0:
			print("  [trace] %s t=%d st=%s dx=%.0f hp=%d ehp=%d mv=%.0f hit=%s dodge=%s extra=%s" % [e.enemy_id, i, e.state, dx, c.hp, e.hp, mv, str(hit), str(dodge),
				str(e.get("shell_dir")) if e.enemy_id == "MOSS_SHELL" else ""])
		player.input_override = {"dir": mv, "jump": jump, "jump_held": jump, "dodge": dodge}
		if mv == 0.0 or hit:
			player.facing = int(face)
		var inp := {}
		if hit and i % 12 == 0 and (mage or absf(dx) <= 70.0):
			inp = {"attack": true, "attack_held": true}
		if hit and i % 60 == 30:
			inp["skill_1"] = true
		c.input_override = inp
		await player.get_tree().physics_frame
		if tick.is_valid():
			await tick.call()
	return false


