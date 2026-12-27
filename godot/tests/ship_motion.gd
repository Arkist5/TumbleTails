extends SceneTree
## With the usual upright controller, ride the keeling deck from one end
## to the other, climb both slopes, test each rail and record a gust.

var kit: RefCounted
var port: Node3D
var ship: Node3D
var walkers: Array[CharacterBody3D] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	kit = load("res://tests/front_kit.gd").new(self,"ship_motion")
	port = load("res://adventure/bay/bay.tscn").instantiate()
	root.add_child(port)
	ship = port.ship
	port.set_physics_process(false)
	port.begin_round()
	for i in 7:
		var who: CharacterBody3D = load("res://fighter/driver.gd").new()
		root.add_child(who)
		walkers.append(who)
	await physics_frame
	_deck()
	await _sailing()
	await _walking()
	await _paint()
	port.queue_free()
	for who in walkers:
		who.queue_free()
	await physics_frame
	await kit.finish()


func _deck() -> void:
	var samples := 0
	var misses := 0
	var worst := 0.
	var ray := PhysicsRayQueryParameters3D.new()
	ray.collision_mask = ship.collision_layer
	for i in range(-60,57):
		var x := i * .25
		var s: Vector3 = ship.section(x)
		for j in [-1,1]:
			var z: float = j * minf(1.95,s.y-.6)
			var point := ship.to_global(Vector3(x,s.z,z))
			ray.from = point + Vector3.UP*5.
			ray.to = point + Vector3.DOWN*5.
			var hit := ship.get_world_3d().direct_space_state.intersect_ray(ray)
			samples += 1
			if hit.is_empty() or hit.collider != ship:
				misses += 1
			else:
				worst = maxf(worst,absf(hit.position.y - port.ground(ray.from)))
	kit.check(samples > 200 and misses == 0 and worst < .02,
			"%d deck samples missed %d, height error %.4fm" % [samples,misses,worst])
	kit.check(not port.is_safe(ship.to_global(Vector3(14,1,2))) and
			not is_finite(port.ground(Vector3(16.,2.,.2))), "past the figurehead")


func _place(at: Array) -> void:
	for n in at.size():
		var pos: Vector3 = at[n]
		pos.y = ship.section(pos.x).z + .058
		walkers[n].place(ship.to_global(pos))


func _tick() -> void:
	port._physics_process(1./120.)
	for who in walkers:
		who.advance(1./120.)


func _sailing() -> void:
	var points := [Vector3(-13,0,-2),Vector3(-10,0,2),Vector3(-7,0,-2),Vector3(2,0,1),
			Vector3(8.5,0,2),Vector3(11,0,-2),Vector3(13,0,.4)]
	_place(points)
	var detached := 0
	var drift := 0.
	var bump := 0.
	port.storm = 1.
	port.lean = -.82
	port.flooding = .79
	for tick in 598:
		await physics_frame
		if tick % 121 == 42:
			port.lean = -port.lean
			port.shove(Vector3(7.3,0.,port.lean*6.7),1.4)
		_tick()
		if tick < 35:
			continue
		for n in walkers.size():
			var who := walkers[n]
			if not who.grounded or who.ground != ship:
				detached += 1
			var p := ship.to_local(who.position)
			var s: Vector3 = points[n]
			drift = maxf(drift,Vector2(p.x-s.x,p.z-s.z).length())
			bump = maxf(bump,absf(p.y-ship.section(p.x).z))
	print("ride: drift=%.4fm error=%.4fm air=%d" % [drift,bump,detached])
	kit.check(detached == 0 and drift < .12 and bump < .10, "passive crew follow translation, heave and heel")


func _walking() -> void:
	_place([Vector3(-13,0,-2.),Vector3(12,0,2.), Vector3(1.9,0,1.), Vector3(-1.9,0,1.)])
	var air := 0
	for tick in 434:
		await physics_frame
		if tick > 10:
			for n in 4:
				var way := ship.basis.x if n < 2 else ship.basis.z
				var who := walkers[n]
				who.flow.x = way.x * (7.8 if n%2 == 0 else -7.8)
				who.flow.z = way.z * (7.8 if n%2 == 0 else -7.8)
				if not who.grounded:
					air += 1
		_tick()
		if "trace" in OS.get_cmdline_user_args() and tick >= 60 and tick < 105:
			var who := walkers[2]
			print(tick," ",ship.to_local(who.position)," grounded ",who.grounded," flow ",who.flow," roll ",ship.rotation.x)
	var a := ship.to_local(walkers[0].position)
	var b := ship.to_local(walkers[1].position)
	var c := ship.to_local(walkers[2].position)
	var d := ship.to_local(walkers[3].position)
	print("cross: ",a," ",b," ",c," ",d," air=",air)
	kit.check(a.x > 11.9 and b.x < -12. and air < 5, "cross the seams at a sprint")
	kit.check(c.z > 4.99 and c.z < 5.55 and d.z < -4.99 and d.z > -5.55,
			"both rails stop a run")


func _paint() -> void:
	var tape: Node = load("res://front/replay/tape.gd").new()
	root.add_child(tape)
	tape.start(port)
	for i in 60:
		tape.now += .02
		port.pose(tape.now,float(i)/60.,0.,1.)
		tape._write_tracks()
		tape._look_round()
	tape.stop()
	var count := 0
	var has_rig := false
	for paint: RefCounted in tape.paints:
		if paint.name == &"warn" and paint.times.size() > 15:
			count += 1
			if paint.mesh.name == &"mainsail" and absf(paint.value_at(.6)-.5) < .055:
				has_rig = true
	kit.check(count >= 8 and has_rig, "weather and moving canvas on tape, %d tracks" % count)
	tape.queue_free()
	await process_frame
	await process_frame
