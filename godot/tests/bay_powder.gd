extends SceneTree
## Check the geometry and the promise of a counter. Two simultaneous
## swats cannot take credit for the same shot. A late guard still can.

var kit: RefCounted
var port: Node3D
var blocks := 0
var hits := 0
var misses := 0
var charges := 0
var empty := 0
var errors := 0
var perfect := false
var snap := 0.
var drift := 0.


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	kit = load("res://tests/front_kit.gd").new(self,"bay_powder")
	port = load("res://adventure/bay/bay.tscn").instantiate()
	root.add_child(port)
	port.set_physics_process(false)
	port.begin_round()
	for gun: Node3D in port.guns:
		gun.stopped.connect(_counter)
		gun.splintered.connect(_empty)
	for attack: RefCounted in port.attacks:
		attack.impact.connect(_strike)
		if not attack.jaws:
			attack.fired.connect(_launch)
	kit.check(port.pumps.size() == 6 and port.guns.size() == 4 and port.rivals.size() == 2, "four guns cover both banks")
	_stations()
	for test in range(6):
		_exercise(test)
	kit.check(errors == 0 and blocks == 8 and hits == 4 and misses == 2 and charges == 6 and empty == 2,
			"%d returns, %d deck impacts, %d guards, %d launches, %d free shots, %d errors" % [blocks,hits,misses,charges,empty,errors])
	kit.check(snap < .47 and drift < .14, "enemy port stays locked %.3fm, forecast error %.3fm" % [snap,drift])
	port.begin_round()
	var clean := true
	for gun: Node3D in port.guns:
		clean = clean and gun.loaded() and not gun.round_shot.visible
	for pump: Node3D in port.pumps:
		clean = clean and not pump.broken and not pump.tell.visible and pump.work == 0.
	for attack: RefCounted in port.attacks:
		clean = clean and not attack.incoming() and not attack.reserved and attack.available()
	kit.check(clean,"retry makes a dry, loaded, quiet deck")
	port.queue_free()
	await process_frame
	await kit.finish()


func _stations() -> void:
	var all_dry := true
	for pump: Node3D in port.pumps:
		pump.leak()
		var sealing: bool = pump.patch(.37)
		pump.advance(.2,.0)
		var height: float = pump.piston.position.y
		all_dry = all_dry and (not sealing and pump.broken and pump._flow.visible and pump.tell.visible
				and height > .838 and height <= .979 and pump.wheel.rotation.z > .0)
		var fixed: bool = pump.patch(.64)
		var again: bool = pump.patch(.02)
		all_dry = all_dry and (fixed and not again and not pump.broken and not pump._flow.visible and not pump.tell.visible)
	kit.check(all_dry,"water, handle, plunger and seal in agreement")


func _exercise(test: int) -> void:
	perfect = test == 4
	port.storm = .19*test
	port.lean = .43*sin(.91*test)
	port.flooding = .08*test
	var teeth := test == 1 or test == 5
	var span := 4.3
	var fire: int = [43,307,378,-1,-1,476][test]
	for i in 2:
		var attack: RefCounted = port.attacks[2*i+int(teeth)]
		var at := (test+i)%3+3*i
		if not attack.available():
			errors += 1
		attack.order(at,span)
		port.pumps[at].danger = attack
	var last := [Vector3.INF,Vector3.INF]
	for step in 854:
		if step == fire:
			for i in 2:
				var gun: Node3D = port.guns[2*i+(test+i)%2]
				if not gun.loaded() or not gun.aim:
					errors += 1
				gun.fire(null)
				if not gun._target or not gun._target.reserved:
					errors += 1
				if test == 2:
					var second: Node3D = port.guns[2*i+(1-test-i+2)%2]
					second.fire(null)
		var forecast := [Vector3.ZERO,Vector3.ZERO]
		for i in 2:
			var attack: RefCounted = port.attacks[2*i]
			if attack.launched and attack.incoming():
				forecast[i] = attack.predict(1./120.)
		port._physics_process(1./120.)
		for i in 2:
			var volley: RefCounted = port.attacks[2*i]
			if volley.ball.visible:
				var pos: Vector3 = volley.ball.position
				if last[i] != Vector3.INF:
					snap = maxf(snap,pos.distance_to(last[i]))
				if forecast[i] != Vector3.ZERO and volley.incoming():
					drift = maxf(drift,pos.distance_to(forecast[i]))
				last[i] = pos


func _strike(attack: RefCounted) -> void:
	hits += 1
	if perfect:
		attack.repel()
		misses += 1


func _counter(_attack: RefCounted, _at: Vector3, _who: Node) -> void:
	blocks += 1


func _empty(_at: Vector3) -> void:
	empty += 1


func _launch(_at: Vector3, _way: Vector3) -> void:
	charges += 1
