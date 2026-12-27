extends FightRig
## Walk, run, skid, turn and jump follow the browser game's curves.

const SCRIPTS := ["walk", "run", "skid", "turn", "tap", "hold", "leap", "stand"]


func _drive(which: String, t: float, i: Intent) -> void:
	i.move = Vector2.ZERO
	i.run = false
	i.jump = false
	match which:
		"walk":
			i.move = Vector2(0, 1) if t < 1.0 else Vector2.ZERO if t < 1.5 else Vector2(0, -1)
		"run":
			i.run = t < 1.2
			i.move = Vector2(0, 1) if t < 1.2 else Vector2.ZERO
		"skid":
			i.run = true
			i.move = Vector2(0, 1) if t < 1.0 else Vector2(0, -1)
		"turn":
			i.move = Vector2(0, 1) if t < 0.6 else Vector2(1, 0)
		"tap":
			i.jump = t < 0.0166
		"hold":
			i.jump = t < 0.5
		"leap":
			i.run = t < 1.3
			i.move = Vector2(0, 1) if t < 1.3 else Vector2(0, -1)
			i.jump = t >= 0.8 and t < 1.1
		"stand":
			i.move = Vector2(0, 1)
			i.jump = t < 0.05


func run() -> void:
	var known: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fight_reference.json"))
	for which: String in SCRIPTS:
		await fresh()
		var f := fighter(Vector3.ZERO)
		await step(0.25)
		var rows: Array = known[which]
		var start := f.global_position
		var off := 0.0
		var off_speed := 0.0
		var peak := 0.0
		var peak_known := 0.0
		for row in rows.size():
			for k in 6:
				_drive(which, (row * 6 + k) * DT, f.intent)
				await get_tree().physics_frame
			var at := f.global_position - start
			var want := Vector3(rows[row][0], rows[row][1], rows[row][2])
			var speed := Vector3(rows[row][3], 0, rows[row][5])
			off = maxf(off, Vector2(at.x - want.x, at.z - want.z).length())
			off_speed = maxf(off_speed, Vector2(f.velocity().x - speed.x, f.velocity().z - speed.z).length())
			peak = maxf(peak, at.y)
			peak_known = maxf(peak_known, want.y)
		check(off < 0.2 and absf(peak - peak_known) < 0.12, "%s: worst place %.3f m, worst speed %.2f m/s, peak %.3f of %.3f" % [which, off, off_speed, peak, peak_known])
	done()
