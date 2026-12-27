extends SceneTree
## Physical tread vs the shader, velocity inherited by a jump, static
## footboards, both slopes of a ramp and paths around the two open shafts.

const DT := 1./120.
var kit: RefCounted
var line: Node3D
var walkers: Array[CharacterBody3D] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	kit = load("res://tests/front_kit.gd").new(self,"factory_floor")
	line = load("res://adventure/factory/factory.tscn").instantiate()
	root.add_child(line)
	line.set_physics_process(false)
	line.begin_round()
	for i in 6:
		var driver: CharacterBody3D = load("res://fighter/driver.gd").new()
		root.add_child(driver)
		walkers.append(driver)
	await physics_frame
	_deck()
	_route()
	await _belts()
	await _ramps()
	line.end_round()
	for tick in 132:
		line._physics_process(DT)
	var still := true
	for belt: Node3D in line.belts:
		still = still and belt.bed.constant_linear_velocity == Vector3.ZERO
	kit.check(still, "clocked out, all belts stationary")
	line.begin_round()
	kit.check(line.clock == 0. and line.belts[2].distance == 0., "rewind on retry")
	line.queue_free()
	for driver in walkers:
		driver.queue_free()
	await physics_frame
	await kit.finish()


func _deck() -> void:
	kit.check(line.loft.moves.size()==20 and line.belts.size()==9,"clock, train, toys and nine belts")
	var ray := PhysicsRayQueryParameters3D.new()
	ray.collision_mask = 1
	var samples := 0
	var misses := 0
	var worst := 0.
	var space := line.get_world_3d().direct_space_state
	for x in range(-30,31):
		for z in range(-26,18):
			ray.from = Vector3(float(x)*.79+.097,5.,float(z)*.79-.097)
			ray.to = ray.from + Vector3.DOWN*8.
			var hit := space.intersect_ray(ray)
			var floor_y: float = line.ground(ray.from)
			samples += 1
			if floor_y == -INF:
				if hit and (hit.normal as Vector3).y > .7:
					misses += 1
			elif hit.is_empty():
				misses += 1
			else:
				worst = maxf(worst,absf(hit.position.y - floor_y))
	kit.check(samples > 2500 and misses == 0 and worst < .01,
			"%d samples over two gaps and all platforms, %d missed, error %.4fm" % [samples,misses,worst])
	for side in [-1,1]:
		kit.check(not line.is_safe(Vector3(side*6.4,0.,-3.2)) and
				not line.is_safe(Vector3(side*16.7,.4,3.2)), "holes alongside lane %d" % side)


func _route() -> void:
	var nodes: Array[Vector3] = []
	for x in [-14.,-10.5,-6.4,-1.4,.0,1.4,6.4,10.5,14.]:
		for z in [-11.2,-8.,-5.2,-1.2,1.51,9.6]:
			var p := Vector3(x,.0,z)
			p.y = line.ground(p)
			if p.is_finite() and line.is_safe(p):
				nodes.append(p)
	var stalled := 0
	var spills := 0
	for a in nodes:
		for b in nodes:
			var at := a
			for i in 10:
				var to: Vector3 = line.path_step(at,b)
				for j in 29:
					var spot := at.lerp(to,float(j)/28.)
					if not line.is_safe(spot):
						spills += 1
						break
				at = to
				if at == b:
					break
			if at != b:
				stalled += 1
				if stalled <= 3:
					print("stalled ",a," -> ",b," at ",at)
	kit.check(stalled+spills == 0,"%d routes, %d stalls, %d dangerous legs" % [nodes.size()**2,stalled,spills])


func _step() -> void:
	line._physics_process(DT)
	for driver in walkers:
		driver.advance(DT)


func _belts() -> void:
	for i in 3:
		walkers[i].place(Vector3(5.44,.053,9.6 + i*1.48))
	var parcel := RigidBody3D.new()
	var size := BoxShape3D.new()
	size.size = Vector3(.7,.7,.7)
	var shape := CollisionShape3D.new()
	shape.shape = size
	parcel.add_child(shape)
	parcel.position = Vector3(5.44,.353,8.41)
	parcel.collision_layer = 0
	parcel.collision_mask = 1
	root.add_child(parcel)
	var belt: Node3D = line.belts[6]
	kit.check(belt.tangent.is_equal_approx(Vector3.RIGHT),"right drive")
	for tick in 256:
		await physics_frame
		_step()
		if tick == 180:
			var jumper := walkers[1]
			jumper.leave_ground()
			jumper.flow.y += 7.47
			kit.check(jumper.flow.x > 2.4, "jump inherits running tread")
	var travel: float = belt.chain.get_instance_shader_parameter(&"grow")
	var rider := walkers[0].position.x - 5.44
	var air := walkers[1].position.x - 5.44
	var box := parcel.position.x - 5.44
	var shoulder := walkers[2].position.x - 5.44
	kit.check(absf(travel-rider)<.047 and absf(air-rider)<.047 and box > rider-.8 and absf(shoulder)<.02,
			"tread %.3f, ride %.3f, in air %.3f, loose parcel %.3f, footboard %.3f m" % [travel,rider,air,box,shoulder])
	parcel.queue_free()


func _ramps() -> void:
	for i in 6:
		var d := 1. if i%2==0 else -1.
		walkers[i].place(Vector3((i/2-1)*12.8+d*.74,.06 if d>0. else 1.16,1.17 if d>0. else -7.57))
	var detached := 0
	var error := 0.
	for tick in 343:
		await physics_frame
		for i in 6:
			var driver := walkers[i]
			var d := 1. if i%2==0 else -1.
			if tick > 18:
				driver.flow.z = -d*5.8 if (driver.position.z+3.2)*d > -4.2 else 0.
		_step()
		if tick > 22:
			for driver in walkers:
				detached += int(not driver.grounded)
				error = maxf(error,absf(driver.position.y-line.ground(driver.position)))
	kit.check(detached==0 and error<.023,"ramp transitions, %d airborne ticks, %.3fm error" % [detached,error])
