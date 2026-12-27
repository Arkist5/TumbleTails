class_name StarOrrery
extends Node3D
## Toy planets on brass arms, going slowly round just past the edge. They are cushions: hop on.
## As the floor floats away they come in closer.

const COUNT := 3
const SIZE := 1.7
const GAP := 0.62

var map: StarMap
var planets: Array[AnimatableBody3D] = []
var arms: Array[Node3D] = []
var speed := 0.17
var _angle := 0.4
var _reach: Array[float] = []
var _want: Array[float] = []
var _clock := 0.0
var _ghostly := 0


func setup(floors: StarMap) -> void:
	map = floors
	speed = map.data.orbit.speed
	for i in COUNT:
		var planet := AnimatableBody3D.new()
		planet.name = "Planet%d" % i
		planet.sync_to_physics = false
		planet.collision_layer = 1
		planet.collision_mask = 0
		var holder := CollisionShape3D.new()
		var cloud := PackedVector3Array()
		for ring: Array in [[1.05, 0.0], [1.45, -0.12], [1.72, -0.55], [1.5, -1.3], [0.6, -1.8]]:
			for n in 16:
				var spoke := Vector2.from_angle(TAU * n / 16.0) * float(ring[0])
				cloud.append(Vector3(spoke.x, ring[1], spoke.y))
		var shape := ConvexPolygonShape3D.new()
		shape.points = cloud
		holder.shape = shape
		planet.add_child(holder)
		add_child(planet)
		planets.append(planet)
		_reach.append(13.1)
		_want.append(13.1)
	reset()


func reset() -> void:
	_angle = 0.4
	_clock = 0.0
	for i in COUNT:
		_reach[i] = _wanted(bearing(i))
		_want[i] = _reach[i]
	_place(0.0)
	# A planet put back in place would bat away anything it passes on the way.
	_ghostly = 3
	for planet in planets:
		planet.collision_layer = 0


func bearing(i: int) -> float:
	return _angle + TAU * i / COUNT


func _wanted(angle: float) -> float:
	return maxf(map.rim(angle), maxf(map.rim(angle + 0.26), maxf(map.rim(angle - 0.2), map.rim(angle + 0.5)))) + SIZE + GAP


func _physics_process(delta: float) -> void:
	_place(delta)
	if _ghostly > 0:
		_ghostly -= 1
		if _ghostly == 0:
			for planet in planets:
				planet.collision_layer = 1


func _place(delta: float) -> void:
	_angle = wrapf(_angle + speed * delta, 0.0, TAU)
	_clock += delta
	for i in COUNT:
		var a := bearing(i)
		# The rim moves slowly, so each planet looks for it in turn.
		if (Engine.get_physics_frames() + i * 4) % 12 == 0:
			_want[i] = _wanted(a)
		var want := _want[i]
		_reach[i] = move_toward(_reach[i], want, delta * (2.6 if want > _reach[i] else 0.8))
		var at := Vector3(cos(a) * _reach[i], 0.8 - 0.85 * sin(a) + sin(_clock * 0.9 + i * 2.0) * 0.12, sin(a) * _reach[i])
		planets[i].transform = Transform3D(Basis(Vector3.UP, -a), at)
		if i < arms.size():
			arms[i].transform = Transform3D(Basis(Vector3.UP, -a), Vector3(0, at.y, 0))
			var beam := arms[i].get_child(0) as Node3D
			beam.scale.x = _reach[i] / 13.1


## Standing on one is fine as long as you keep moving with it.
func carries(at: Vector3) -> bool:
	for planet in planets:
		var gap := at - planet.global_position
		if Vector2(gap.x, gap.z).length() < 1.4 and gap.y > -0.4 and gap.y < 2.5:
			return true
	return false
