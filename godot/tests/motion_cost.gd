extends SceneTree
## Time spent in `advance` for one animal, in milliseconds, for the usual situations. Fails only when
## something is badly wrong, because other work may share the machine.

const DT := 1.0 / 120.0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var worst := 0.0
	for what in ["idle", "run", "punch", "air", "hold", "get_up"]:
		var actor: Node3D = load("res://motion/stand_in.gd").new()
		root.add_child(actor)
		var motion: Node = actor.motion
		if what == "run":
			actor.intent.move = Vector2(0, 1)
			actor.intent.run = true
		motion.inputs.holding = what == "hold"
		for tick in 60:
			actor.tick(DT)
		var costs: Array[float] = []
		for round_number in 40:
			var from := Time.get_ticks_usec()
			for tick in 30:
				if tick == 0:
					if what == "punch":
						motion.play(&"punch", 1)
					elif what == "get_up":
						motion.get_up(true)
				if what == "air":
					actor.grounded = false
					actor.speed.y = 2.0
				motion.advance(DT)
			costs.append((Time.get_ticks_usec() - from) / 30000.0)
		costs.sort()
		print("%-7s %.3f ms a tick (median of 40 rounds), %.3f fastest" % [what, costs[20], costs[0]])
		worst = maxf(worst, costs[20])
		actor.free()
	quit(1 if worst > 0.6 else 0)
