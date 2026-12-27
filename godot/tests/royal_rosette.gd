extends SceneTree
## The whole box can be dismantled and wound up again without a bake.
## Check the physical floor and the actual paths of controller stand-ins.

const DT := 1./120.

var kit: RefCounted
var arena: Node3D
var deck: Node3D
var count := 0
var missed := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	kit = load("res://tests/front_kit.gd").new(self,"royal_rosette")
	arena = load("res://adventure/throne/throne.tscn").instantiate()
	root.add_child(arena)
	arena.set_physics_process(false)
	arena.begin_round()
	deck = arena.court
	await physics_frame
	kit.check(deck.drawers.size()==24 and deck.hub and arena.celeste.moves.size()==12,"24 drawers, centre and the moving kingdom")
	kit.check(arena.is_safe(arena.spawn_points()[0].origin) and arena.is_safe(arena.spawn_points()[1].origin),
			"two seats on a solid drawer")
	_floor("whole")
	await _walk()
	await _drop()
	_floor("last stage")
	_route()
	arena.begin_round()
	await physics_frame
	await physics_frame
	kit.check(deck.gone==0 and deck.cracks==0 and deck.lane<0 and deck.drawers.all(func(piece: Node3D)->bool:
			return piece.transform.is_equal_approx(piece.rest) and piece.collision_layer==1 and piece.visible
	),"retry restores every piece and the floor beneath it")
	_floor("restored")
	arena.queue_free()
	await kit.frames(3)
	await kit.finish()


func _floor(label: String) -> void:
	var space := arena.get_world_3d().direct_space_state
	var ray := PhysicsRayQueryParameters3D.new()
	ray.collision_mask = 1
	var error := .0
	var bad := 0
	var n := 0
	for i in 360:
		var dir := Vector3.BACK.rotated(Vector3.UP,(i+.214)*TAU/360.)
		for r: float in [2.9,4.16,4.24,6.5,9.73,9.86,11.5,15.68,15.83]:
			var p := r*dir
			ray.from = p + Vector3.UP*.71
			ray.to = p - Vector3.UP*.13
			var check := space.intersect_ray(ray)
			n += 1
			if check.is_empty()==deck.present(p):
				bad += 1
				if bad<4:
					print("  gap ",p," physical ",not check.is_empty())
			elif check:
				error = maxf(error,absf(check.position.y))
	kit.check(bad==0 and error<.006,"%s, %d rays, %d discrepancies, %.4fm vertical error" % [label,n,bad,error])


func _walk() -> void:
	var walkers: Array[Node3D] = []
	for r: float in [3.16,4.2,6.7,9.8,12.64,15.41]:
		var body: Node3D = load("res://fighter/driver.gd").new()
		root.add_child(body)
		body.place(Vector3(.0,.06,r))
		walkers.append(body)
	var unseated := 0
	var worst := 0.
	for tick in 458:
		await physics_frame
		for i in walkers.size():
			var driver := walkers[i]
			var r: float = [3.16,4.2,6.7,9.8,12.64,15.41][i]
			if tick>9:
				var target := Vector3.BACK.rotated(Vector3.UP,(tick-9)*7.04*DT/r)*r
				driver.flow = (target-driver.global_position).slide(Vector3.UP)/DT
			driver.advance(DT)
			if tick > 15:
				unseated += int(not driver.grounded)
				worst = maxf(worst,absf(driver.global_position.y))
	kit.check(unseated==0 and worst<.01,"running round the seams, %d airborne ticks, worst step %.4f m" % [unseated,worst])
	for hero in walkers:
		hero.queue_free()


func _drop() -> void:
	var one: Node3D = deck.drawers[8]
	var at := one.global_position
	var rider: Node3D = load("res://fighter/driver.gd").new()
	root.add_child(rider)
	rider.place(at+Vector3.UP*.073)
	kit.check(not deck.mark(0,.03),"outside must go first")
	deck.light(8,1.)
	kit.check(not deck.mark(8,.55),"never break the path to the heart")
	deck.light(-1,.0)
	kit.check(deck.mark(8,.92) and not deck.mark(8,.79),"one warning per drawer")
	kit.check(arena.is_safe(at,.63) and not arena.is_safe(at,1.),"landing knows about the warning")
	for n in range(9,24):
		deck.mark(n,1.24)
	var airborne := 0
	for tick in 304:
		await physics_frame
		arena._physics_process(DT)
		rider.advance(DT)
		if tick>15 and tick<104:
			airborne += int(not rider.grounded)
		if tick==148:
			kit.check(not deck.mark(2,1.),"keep the tassels clear during the fall")
	kit.check(airborne==0 and not rider.grounded and rider.global_position.y < -7.,
			"supported through the tell, loose after release (%.1f m)"%rider.global_position.y)
	rider.queue_free()
	kit.check(deck.gone==16 and deck.outside_clear(),"the last middle seams are free")
	for n in [1,4,7]:
		kit.check(deck.mark(n,.61),"marked inner %d"%n)
	for i in 467:
		arena._physics_process(DT)
	await physics_frame
	await physics_frame
	kit.check(deck.gone==19 and not arena.is_safe(at) and not one.visible,"nineteen drawers out of play")


func _route() -> void:
	for i in 96:
		var dir := Vector3.BACK.rotated(Vector3.UP,i*TAU/96.)
		var pad: int = deck.nearest_lane(dir)
		if pad<0:
			kit.check(false,"no surviving pad near %s"%dir)
			return
		for piece in deck.drawers:
			if not piece.available():
				continue
			var at := (deck.drawers[pad] as Node3D).position
			var goal: Vector3 = piece.position
			count += 1
			for step in 150:
				if at.distance_to(goal)<.22:
					break
				at = at.move_toward(arena.path_step(at,goal),.22)
				if not arena.is_safe(at,.25):
					break
			if at.distance_to(goal)>=.22:
				missed += 1
				if missed<=3:
					print(" missed ",pad," toward ",piece.id," at ",at)
	kit.check(missed==0,"%d returns, %d unsafe paths or stalls"%[count,missed])
