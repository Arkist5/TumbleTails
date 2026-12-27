extends SceneTree
## Every move is made of real numbers all the way through. One bad moment in a move and the animal is gone from
## the screen for good, because everything it does afterwards eases from there: Duck vanished while it danced.
## godot --headless --fixed-fps 60 --path . -s tests/hunt_moves.gd

var bad := 0


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	await process_frame
	var moves: GDScript = load("res://motion/moves.gd")
	var names: Array = moves.names()
	for called: StringName in names:
		var clip: RefCounted = moves.find(called)
		var at := {}
		for spot in clip._table.size():
			if not clip._table[spot].is_finite():
				at[snappedf(spot / clip._used.size() / clip.RATE, 0.001)] = true
		if not at.is_empty():
			bad += 1
			print("  FAIL  ", called, " is not a number at ", at.keys(), " s")
	print("  looked at ", names.size(), " moves")
	if names.size() < 40:
		bad += 1

	# The real thing: every animal dances on the podium, at the frame rate of any screen.
	var mascot: GDScript = load("res://front/stage/mascot.gd")
	var roster: Array = load("res://core/roster.gd").ANIMALS
	for rate: float in [60.0, 144.0]:
		for animal in roster.size():
			var dancer: Node3D = mascot.new(animal)
			root.add_child(dancer)
			dancer.set_process(false)
			dancer.play(&"dance")
			for frame in int(rate * 12.0):
				dancer._perform(1.0 / rate)
				dancer._step(1.0 / rate)
				var motion: Node = dancer._puppet.motion
				if not motion.pose.all(func(bone: Transform3D) -> bool: return bone.is_finite()):
					bad += 1
					print("  FAIL  ", roster[animal].name, " fell to pieces ", snappedf(frame / rate, 0.01), " s into the dance at ", rate, " fps, doing ", motion.playing())
					break
			dancer.free()
	print("hunt_moves: ", "passed" if bad == 0 else "FAILED")
	quit(mini(bad, 1))
