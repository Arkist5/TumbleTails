class_name Crowd
## What happens between animals once per tick: standing ones make room for each other, and
## thrown animals and things knock over whoever they meet.

const ROOM := 0.9
const FAST := 5.2

class Flight:
	var what: Node3D
	var by: Fighter
	var left := 1.6
	var hit: Array[Fighter] = []


static var _flights: Array[Flight] = []


static func launch(what: Node3D, by: Fighter) -> void:
	# Hanging things such as the bell do their own hitting; both would strike the same animal twice.
	if what.is_in_group(&"hang"):
		return
	land(what)
	var flight := Flight.new()
	flight.what = what
	flight.by = by
	_flights.append(flight)


## A pass has its own catch rules. It should never double as a thrown weapon.
static func land(what: Node3D) -> void:
	for old in _flights:
		if old.what == what:
			_flights.erase(old)
			return


static func tick(dt: float) -> void:
	Overload.tick()
	_make_room()
	for i in range(_flights.size() - 1, -1, -1):
		var flight := _flights[i]
		flight.left -= dt
		if flight.left <= 0.0 or not is_instance_valid(flight.what) or not flight.what.is_inside_tree():
			_flights.remove_at(i)
			continue
		_fly(flight)


static func _make_room() -> void:
	var standing: Array[Fighter] = []
	var at := PackedVector3Array()
	for a in Fighter.all:
		if (a.state == Fighter.State.ACTIVE or a.state == Fighter.State.RECOVERING) and a.is_node_ready():
			standing.append(a)
			at.append(a.driver.global_position)
	for i in at.size():
		var here := at[i]
		for j in range(i + 1, at.size()):
			var gap := at[j] - here
			if gap.x > ROOM or gap.x < -ROOM or gap.z > ROOM or gap.z < -ROOM or absf(gap.y) > 1.35:
				continue
			gap.y = 0.0
			var distance := gap.length()
			if distance >= ROOM:
				continue
			_part(standing[i], standing[j], gap, distance)


static func _part(a: Fighter, b: Fighter, gap: Vector3, distance: float) -> void:
	if a.grip.prey == b or b.grip.prey == a:
		return
	var line := gap / distance if distance > 0.001 else a.forward()
	var over := (ROOM - distance) * line
	a.driver.nudge -= over * 0.4
	b.driver.nudge += over * 0.4
	var closing := (a.driver.flow - b.driver.flow).dot(line)
	if closing > 0.0:
		a.driver.flow -= line * closing * 0.585
		b.driver.flow += line * closing * 0.585


static func _fly(flight: Flight) -> void:
	var who := flight.what as Fighter
	var speed := Vector3.ZERO
	var radius := 0.0
	var from: Array[Vector3] = []
	if who:
		if not who.is_limp():
			flight.left = 0.0
			return
		speed = who.body.mean_velocity()
		radius = 0.24
		from = [who.body.bodies[Ragdoll.HIPS].global_position, who.center(), who.body.bodies[Ragdoll.HEAD].global_position]
	else:
		var thing := flight.what as RigidBody3D
		speed = thing.linear_velocity
		radius = Grip._extent(thing)
		from = [thing.global_position]
	if speed.length_squared() < FAST * FAST:
		return
	var step := speed / 120.0
	for b in Fighter.all:
		if b == who or b == flight.by and flight.left > 1.25 or b.state == Fighter.State.OUT or flight.hit.has(b):
			continue
		if who and b.grip.prey == who:
			continue
		var closing := speed - b.velocity()
		for at in from:
			if at.distance_squared_to(b.center()) > 2.2:
				continue
			var part := b.body.nearest_part(at)
			var core := b.body.core_point(part, at)
			var way := core - at
			if way.length() > b.body.radius(part) + radius + 0.06 or closing.dot(way) <= 0.0:
				continue
			flight.hit.append(b)
			var weight := 1.0 if who else clampf(sqrt((flight.what as RigidBody3D).mass / 6.0), 0.45, 1.15)
			var power := minf(10.0, closing.length() * 0.95 * weight)
			var line := (closing.normalized() * 1.4 + way.normalized()).normalized()
			b.take_hit(flight.by if b != flight.by else null, &"throw" if who else &"prop", power, at + step, line)
			break
