extends SceneTree
## Intercept before the jump, during the rise and on the downswing.
## At each seam check the actual joints as well as the mathematical path.

var kit: RefCounted
var port: Node3D
var contacts: Array[int] = []
var hits := 0
var tip_error := .0
var closest := INF
var top_speed := .0
var fastest_roll := .0
var tail := .0
var worst := ""
var trace := false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	kit = load("res://tests/front_kit.gd").new(self,"bay_breach")
	trace = "trace" in OS.get_cmdline_user_args()
	port = load("res://adventure/bay/bay.tscn").instantiate()
	root.add_child(port)
	port.set_physics_process(false)
	port.begin_round()
	for shark: RefCounted in port.sharks:
		shark.impact.connect(_impact)
	for i in 3:
		_water(i,.0,3.86)
	for i in 4:
		_water((i+1)%3,[3.05,1.82,.67,.176][i],3.47)
	_water(1,.0,5.913)
	var ordered := contacts.duplicate()
	ordered.sort()
	kit.check(ordered == [0,1,1,2,3,4,4,5] and hits == 8,"selected station and only one strike")
	kit.check(tip_error < 1.71 and closest > 1.6, "nose at the gunwale, clear of the table")
	if "patrol" in OS.get_cmdline_user_args():
		var dice := RandomNumberGenerator.new()
		dice.seed = 916
		for i in 40:
			for j in dice.randi_range(0,617):
				port._physics_process(1./120.)
			var wind := dice.randf_range(3.15,5.53)
			_water(i%3,dice.randf_range(.031,wind-.06) if i%4 else .0,wind)
	print("breach: top %.3f m/tick, spin %.3f rad/tick, flick %.3f rad/tick, error %.3fm, lip %.3fm worst %s" %
			[top_speed,fastest_roll,tail,tip_error,closest,worst])
	kit.check(top_speed < .265 and fastest_roll < .23 and tail < .24, "continuous entry and recovery")
	port.queue_free()
	await process_frame
	await kit.finish()


func _impact(attack: RefCounted) -> void:
	contacts.append(attack.pump)
	var nose: Vector3 = attack.actor.snout()
	var point: Vector3 = attack.at_risk()+Vector3.UP*1.11+Vector3.BACK*.48*attack.side
	tip_error = maxf(tip_error,nose.distance_to(point))


func _water(pump: int, return_shot: float, time: float) -> void:
	var dt := 1./120.
	var max_tick := int((time+2.38)*120.)
	port.storm = float(pump)*.5
	port.lean = cos(time)*.81
	port.flooding = .817 if pump==2 else .0
	for raider: RefCounted in port.sharks:
		if not raider.available():
			kit.check(false,"clear to approach the hull")
		raider.order(pump+(0 if raider.side < 0 else 3),time)
	for tick in max_tick:
		var saved := []
		for attack: RefCounted in port.sharks:
			saved.append([attack.actor.transform,attack.actor.bones[&"tail"].rotation.y])
			if return_shot > 0. and attack.due <= return_shot:
				attack.repel()
				hits += 1
			if attack.incoming():
				closest = minf(closest,absf(attack.actor.position.z-attack.at_risk().z))
		port._physics_process(dt)
		for i in port.sharks.size():
			var a: RefCounted = port.sharks[i]
			var last: Transform3D = saved[i][0]
			var p := a.actor.transform as Transform3D
			var speed := last.origin.distance_to(p.origin)
			var spin: float = last.basis.get_rotation_quaternion().angle_to(p.basis.get_rotation_quaternion())
			var turn := absf(angle_difference(saved[i][1],a.actor.bones[&"tail"].rotation.y))
			if trace and (spin > .139 or turn > .139 or speed > .241):
				print("tick ",tick," side ",i," time ",time," back ",a._back," spin ",spin," tail ",turn," yaw ",a._yaw," saved ",a._last_yaw," stroke ",a._stroke)
			if speed > top_speed or spin > fastest_roll or turn > tail:
				worst = "%d at %d, side %d, %.2fs left" % [pump,tick,i,a.due]
			top_speed = maxf(top_speed,speed)
			fastest_roll = maxf(fastest_roll,spin)
			tail = maxf(tail,turn)
