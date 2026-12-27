class_name Carriage
extends AnimatableBody3D
## Local +X is the nose. The coach owns the floor, coupling and all the
## stops on it. One transform takes the whole piece away when it breaks.

const DX := 11.9
const HALF := 5.4
const GAUGE := 3.38
const RAIL := -5.15
const AXLE := RAIL + 1.0
const PIN := 0.42

var index := -1
var coach := true
var link: Node3D
var home := Vector3.ZERO
var dropping := false
var gone := false
var age := 0.0
var warning := 0.0

var _art: Trinkets
var _laterals: Array[MeshInstance3D] = []
var _wheels: Array[MeshInstance3D] = []
var _links: Array[MeshInstance3D] = []
var _hubs: Array[Vector3] = []
var _lamps: Array[MeshInstance3D] = []


func build(shop: Trinkets, id: StringName, number: int, station: float) -> void:
	_art = shop
	name = "Car%d" % (number + 1)
	index = number
	coach = id != &"engine"
	sync_to_physics = false
	collision_layer = Layers.WORLD
	collision_mask = 0
	home = Vector3(station, 0, 0)
	position = home
	var low := Trinkets.paint(Color("23304c"), 0.39, 0.45)
	var bearing := Trinkets.paint(Color("60506a"), 0.42, 0.61)
	_art.prop(self, id, Vector3.ZERO, 0.0, 1.0, not coach)
	if coach:
		Playset.block(self, Vector3(0,-1.775,0), Vector3(HALF * 2,3.55,8.6))
		Playset.block(self, Vector3(DX * 0.5,-0.245,0), Vector3(1.24,0.49,2.32))
		link = _art.prop(self, &"coupler", Vector3.RIGHT * DX * 0.5, 0.0, 1, false)
	else:
		Playset.block(self, Vector3(0, 0.08, 0), Vector3(14.24, 7.22, 8.5))
	var hubs := [-3.72, 0.0, 3.72] if coach else [-5.28, -1.76, 1.76, 5.28]
	var step: float = hubs[1] - hubs[0]
	for i in hubs.size():
		var x: float = hubs[i]
		var axle := Vector3(x, AXLE, 0.0)
		var rail := Trinkets.disc(self, axle, 0.176, 6.51, low, 1.0, 10)
		rail.rotation.x = PI * 0.50
		for d: float in [-1.0, 1.0]:
			var joint := Trinkets.disc(self, axle + Vector3(0,0,d*2.85), 0.33, 0.43, bearing, 1.0, 10)
			joint.rotation.x = PI * 0.50
			var rim := _art.prop(self, &"wheel", axle + Vector3(0,0,d * GAUGE), 0.0, 1, false)
			_wheels.append(rim)
			if i < hubs.size() - 1:
				var middle := axle + Vector3(step * 0.5,0,d * 3.66)
				var bar := _art.prop(self, &"piston", middle, PI if d < 0 else 0.0, 1.0, false)
				bar.scale.x = step / 3.72
				_links.append(bar)
				_hubs.append(middle)
	if coach:
		_edges()
	reset()


func _edges() -> void:
	var direction := 1.0 if index % 2 == 0 else -1.0
	for side: float in [-1.0, 1.0]:
		var x := 2.76 * side * direction
		var spot := Vector3(x,0,side*4.027)
		_art.prop(self, &"bumper", spot, PI if side > 0 else 0.0, 1, false)
		Playset.block(self, spot + Vector3.UP * 0.345, Vector3(2.82,0.69,0.292))
		var mount := spot - Vector3.RIGHT * signf(x) * 1.68
		_lamps.append(_art.prop(self, &"lamp", mount, 0.0, 1.0, false))
		Playset.drum(self, mount+Vector3.UP*0.42, 0.249, 0.84)
		# One strip on each side of the running surface, clear of the gap.
		for s: float in [-1,1]:
			var at := Vector3(side*5.184,0.028,s*2.753)
			var flare := Trinkets.box(self, at, Vector3(.31,.038,2.92),
					Trinkets.paint(Color.WHITE, 0.52, 0.0, 0.0, false), false)
			_laterals.append(flare)
			flare.hide()


## Large pieces are bolted to the car. Small baggage can be picked up.
func load_bay(item: StringName, x: float, z: float, yaw: float) -> void:
	var at := Vector3(x,0,z)
	_art.prop(self, item, at, yaw)
	var size: Vector3 = {&"cases": Vector3(2.65,1.3,1.32),
			&"post": Vector3(2.35,1.33,1.65), &"dining": Vector3(2.77,1.21,1.42)}[item]
	Playset.block(self, at + Vector3.UP * size.y * 0.5, size, Vector3.UP * yaw)


func reset() -> void:
	age = 0.0
	dropping = false
	warning = 0.0
	gone = false
	visible = true
	collision_layer = Layers.WORLD
	transform = Transform3D(Basis.IDENTITY, home)
	glare(0.0)
	turn(0.0)
	reset_physics_interpolation()


func turn(phase: float) -> void:
	if gone:
		return
	var pivot := Basis(Vector3.BACK, phase)
	var other := Basis(Vector3.BACK, PI * 0.5) * pivot * Basis(Vector3.UP, PI)
	for i in _wheels.size():
		_wheels[i].basis = pivot if i % 2 else other
	# Crank pins on opposite faces are a quarter turn apart.
	for i in _links.size():
		var q := phase + (PI * 0.5 if not i % 2 else 0.0)
		_links[i].position = _hubs[i] + Vector3(cos(q),sin(q),0) * PIN


func glare(intensity: float) -> void:
	if not coach:
		return
	var hue := Color(1.0, 0.19 + .42 * intensity, 0.085, 0.40 + 1.14 * intensity)
	for lamp in _lamps:
		lamp.set_instance_shader_parameter(&"glow", hue if intensity > 0.0 else Color(1,1,1,0))
	for stripe in _laterals:
		stripe.visible = intensity > 0.0
		stripe.set_instance_shader_parameter(&"glow", hue)


func shake(left: float, time: float) -> void:
	warning = left
	var trouble := 1.0 - smoothstep(0.0, 2.7, left)
	glare(.22 + .35 * (1.0 + sin(time * (12.0 + 0.3 * index))))
	var tilt := sin(time * 18.4) * 0.013 * trouble
	transform = Transform3D(Basis(Vector3.RIGHT, tilt), home + Vector3.UP * sin(time * 28.0) * 0.034 * trouble)


func release() -> void:
	dropping = true
	age = 0.0
	warning = 0.0
	glare(0.93)


func fall(dt: float) -> void:
	if not dropping or gone:
		return
	age += dt
	# After the pin shears the rear bogie swings over the side. Give the
	# near wheels room to roll clear of the stonework before dropping.
	var side := -1.0 if index % 2 else 1.0
	var slip := maxf(0.0, age - 0.18)
	var tip := smoothstep(0.08, 1.68, age)
	var roll := side * (tip * 1.86 + sin(age * 15.0) * .042)
	var skid := side * (4.25 * (1.0 - cos(minf(PI, age * 2.72))) + slip * 2.7)
	var turn_away := side * .36 * sin(minf(PI, slip * 2.4))
	var tilt := minf(1.24, slip * slip * .54)
	var slide := maxf(0.0, age - .87)
	var spin := Basis.from_euler(Vector3(roll, turn_away, tilt))
	var travel := Vector3(-minf(NightTrain.SPEED, 16.0 * slip) * slip,
			0.31 * sin(minf(PI, age * 3.61)) - 10.94 * slide * slide, skid)
	transform = Transform3D(spin, home + travel)
	if age > 0.62:
		collision_layer = 0
	if age > 2.83:
		gone = true
		hide()
