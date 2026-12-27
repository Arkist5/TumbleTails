extends SceneTree
## Feet that are down stay down: tracks the sole of the finished pose through every planted spell, on flat,
## sloped and stepped ground, walking, running, turning and standing.

const DT := 1.0 / 120.0
const MOST_DRIFT := 0.03
## Time a foot gets to settle after touching down, and the last moments before it peels off.
const SETTLE := 3

var _failed := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var scenes: GDScript = load("res://motion/scenes.gd")
	for floor_name in ["flat", "slope", "side_slope", "steps"]:
		var floor_of := Callable(scenes, floor_name)
		for speed in [0.2, 0.5, 1.0, 1.6]:
			_walk(floor_name, floor_of, speed, false)
		_walk(floor_name, floor_of, 1.0, true)
	quit(1 if _failed else 0)


func _walk(floor_name: String, floor_of: Callable, speed: float, turning: bool) -> void:
	var actor: Node3D = load("res://motion/stand_in.gd").new()
	actor.height = floor_of
	root.add_child(actor)
	var motion: Node = actor.motion
	var feet: Array[int] = [motion.rig.bone("foot_L"), motion.rig.bone("foot_R")]
	var fit: Array[Basis] = []
	for foot in 2:
		fit.append(actor.skin.skeleton.get_bone_global_rest(feet[foot]).basis.inverse())
	var since := [0, 0]
	var first: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
	var worst := 0.0
	var gap := 0.0
	var gaps := 0
	var downs := 0
	var steps := 0
	for tick in 420:
		actor.intent.run = speed > 1.2
		var way := tick * 0.02 if turning else 0.0
		actor.intent.move = Vector2(sin(way), cos(way)) * minf(speed, 1.0)
		actor.tick(DT)
		for foot in 2:
			if not motion.feet.planted[foot]:
				since[foot] = 0
				continue
			since[foot] += 1
			if since[foot] < SETTLE:
				continue
			var at: Transform3D = motion.frame * motion.pose[feet[foot]]
			var facing: Basis = at.basis * fit[foot]
			var ball: Vector3 = at.origin + facing * Vector3(0, -0.09, 0.12)
			if motion.feet.pitch[foot] < -0.5:
				# Rolling down off the heel: the ball is still on its way.
				since[foot] = SETTLE - 1
				continue
			downs += 1
			var ground: float = actor.floor_at(ball)
			if floor_name != "steps":
				gap += absf(ball.y - ground)
				gaps += 1
			if since[foot] == SETTLE:
				first[foot] = ball
				steps += 1
			else:
				worst = maxf(worst, ball.distance_to(first[foot]))
	var mean_gap := gap / maxi(gaps, 1)
	print("%-10s speed %.1f%s: %d steps, worst drift %.3f m, sole off the ground by %.3f m" % [floor_name, speed, " turning" if turning else "", steps, worst, mean_gap])
	if worst > MOST_DRIFT or mean_gap > 0.03 or downs < 40:
		_failed += 1
		printerr("FAIL planted feet moved")
	actor.free()
