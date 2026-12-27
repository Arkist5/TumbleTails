class_name TideFrog
extends StaticBody3D
## Stone frog on a swivel. Hit it: it turns the way you hit it, puffs its cheeks, then spits a jet
## that bowls everybody over in its path. Whoever hit it gets the credit.

const PUFF := 0.55
const SPIT := 1.15
const REST := 1.6
const SPEED := 15.0
const DROP := 7.5
const WIDTH := 0.85
const POWER := 9.4
const TURN := 0.95
const MOUTH := Vector3(0, 0.82, 0.62)

var stone: RuinsStone
var map: TideMap
var sea: TideSea
var look: Node
var by: Fighter
## Seconds since it was hit, or -1 at rest.
var age := -1.0
## How long the jet runs before it meets something.
var flight := 1.0
var _yaw := 0.0
var _want := 0.0
var _home: Transform3D
var _onto: Transform3D
var _hurt := {}
var _foam := 0.0
var _body: Node3D
var _jet: MeshInstance3D


func setup(at: Transform3D, art: Node3D, on: RuinsStone, jet: MeshInstance3D) -> void:
	transform = at
	_home = at
	stone = on
	_onto = on.transform.affine_inverse() * at
	collision_layer = 1
	collision_mask = 0
	var holder := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.72
	shape.height = 1.35
	holder.shape = shape
	holder.position.y = 0.67
	add_child(holder)
	_body = art
	add_child(art)
	_jet = jet
	jet.position = MOUTH
	jet.visible = false
	art.add_child(jet)


func reset() -> void:
	age = -1.0
	by = null
	_yaw = 0.0
	_want = 0.0
	_hurt.clear()
	transform = _home
	visible = true
	collision_layer = 1
	_body.rotation.y = 0.0
	_body.scale = Vector3.ONE
	_jet.visible = false
	reset_physics_interpolation()


func struck(who: Fighter, _move: StringName, _power: float, _point: Vector3, direction: Vector3) -> void:
	if age >= 0.0 or stone.state >= RuinsStone.State.FALLING:
		return
	by = who
	age = 0.0
	_hurt.clear()
	var aim := angle_difference(_home.basis.get_euler().y, atan2(direction.x, direction.z))
	_want = clampf(aim, -TURN, TURN)
	Bus.arena_moment.emit(&"frog_croak", to_global(MOUTH), 0.3)


func way() -> Vector3:
	return (_body.global_basis * Vector3.BACK).normalized()


func point_at(time: float) -> Vector3:
	return _body.to_global(MOUTH) + way() * SPEED * time + Vector3.DOWN * DROP * 0.5 * time * time


## Is this spot in the line of a jet that is coming or running?
func threatens(at: Vector3) -> bool:
	if age < 0.0 or age > PUFF + SPIT:
		return false
	var out := at + Vector3.UP * 0.6 - _body.to_global(MOUTH)
	var time := out.dot(way()) / SPEED
	return time > 0.0 and time < 1.0 and point_at(time).distance_to(at + Vector3.UP * 0.6) < WIDTH + 0.5


func _physics_process(delta: float) -> void:
	if stone.state >= RuinsStone.State.FALLING:
		collision_layer = 0
		age = -1.0
		_jet.visible = false
		visible = stone.visible
		global_transform = stone.global_transform * _onto
		return
	if age < 0.0:
		return
	var before := age
	age += delta
	_yaw = lerp_angle(_yaw, _want if age < PUFF + SPIT + 0.5 else 0.0, 1.0 - exp(-9.0 * delta))
	_body.rotation.y = _yaw
	var puff := smoothstep(0.0, PUFF, age) * smoothstep(PUFF + 0.2, PUFF, age)
	var spit := smoothstep(PUFF, PUFF + 0.08, age) * smoothstep(PUFF + SPIT, PUFF + SPIT - 0.2, age)
	_body.scale = Vector3(1.0 + puff * 0.2 - spit * 0.06, 1.0 - puff * 0.1 + spit * 0.05, 1.0 + puff * 0.08 + spit * 0.06)
	if before < PUFF and age >= PUFF:
		_open()
	var run := age - PUFF
	_jet.visible = run > 0.0 and run < SPIT + flight
	if _jet.visible:
		_jet.set_instance_shader_parameter(&"head", minf(run, flight))
		_jet.set_instance_shader_parameter(&"tail", maxf(0.0, run - SPIT))
		_bowl(minf(run, flight), maxf(0.0, run - SPIT), delta)
	if age > PUFF + SPIT + REST:
		age = -1.0


func _open() -> void:
	Bus.arena_moment.emit(&"frog_jet", to_global(MOUTH), 0.6)
	flight = 1.1
	for i in range(3, 23):
		var at := point_at(i * 0.05)
		var floor_y := map.floor_height(at + Vector3.UP * 0.4)
		if at.y < maxf(map.level(), floor_y if floor_y > -INF else -9.0) + 0.1:
			flight = i * 0.05
			break


func _bowl(head: float, tail: float, delta: float) -> void:
	_foam -= delta
	if _foam <= 0.0 and head >= flight:
		_foam = 0.12
		look.splash(point_at(flight), 0.8)
	for fighter in Fighter.all:
		if fighter.state == Fighter.State.OUT:
			continue
		var middle := fighter.center()
		var time := (middle - _body.to_global(MOUTH)).dot(way()) / SPEED
		if time < tail or time > head:
			continue
		var gap := middle - point_at(time)
		if absf(gap.y) > 1.15 or Vector2(gap.x, gap.z).length() > WIDTH:
			continue
		sea.drench(fighter)
		if not _hurt.has(fighter):
			_hurt[fighter] = true
			fighter.take_hit(by if by != fighter else null, &"prop", POWER, middle - way() * 0.3, (way() + Vector3.UP * 0.25).normalized())
			look.splash(middle, 0.9)
		else:
			fighter.push(way() * 26.0)
	for prop: RigidBody3D in sea.props + sea.rafts:
		var time := (prop.global_position - _body.to_global(MOUTH)).dot(way()) / SPEED
		if time > tail and time < head and prop.global_position.distance_to(point_at(time)) < WIDTH + 0.4:
			prop.linear_velocity += way() * (30.0 if prop is RuinsProp else 9.0) * delta


## It spits the way it is hit, within its swivel: three ways to hit it.
func chances(what: StringName) -> Array[Chance]:
	var out: Array[Chance] = []
	var ahead := _home.basis.get_euler().y
	for side in 5:
		var aim := ahead + (side - 2) * TURN * 0.45
		var jet := Vector3(sin(aim), 0, cos(aim))
		var stand := _home.origin - jet * 1.15
		if not map.is_floor(stand + Vector3.UP * 0.1, 2.0):
			# Up against the edge: strike it from the side instead.
			continue
		var mouth := _home.origin + Vector3.UP * MOUTH.y + jet * MOUTH.z
		var chance := Chance.make(StringName("%s_%d" % [what, side]), &"kick", stand, _home.origin)
		chance.delay = PUFF + 0.4
		chance.catches = func(at: Vector3, _after: float) -> float:
			var gap := at + Vector3.UP * 0.6 - mouth
			var time := gap.dot(jet) / SPEED
			if time < 0.05 or time > 0.9:
				return 0.0
			var there := mouth + jet * SPEED * time + Vector3.DOWN * DROP * 0.5 * time * time
			var miss := at + Vector3.UP * 0.6 - there
			return 0.9 if Vector2(miss.x, miss.z).length() < WIDTH and absf(miss.y) < 1.15 else 0.0
		out.append(chance)
	return out
