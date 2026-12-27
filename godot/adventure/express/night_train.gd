class_name NightTrain
extends Playset
## The carriages are the reference frame. Wheel rotation, moving arches
## and the river below share one odometer. The far summits stay on the
## horizon. Changes to the running surface are real physics transforms.

const DIR := "res://adventure/express/"
const LENGTH := 6
const EDGE := 35.15
const SPEED := 17.3
const STOP_IN := 1.13
const STEP := Carriage.DX
const CAB := 43.45
const PASS := DIR + "alpine.glb"
const CARGO := [
	[&"cases", -0.25, 2.43, -2.94],
	[&"post", 2.57, -2.55, -0.19],
	[&"dining", -1.41, -2.46, -0.11],
	[&"cases", 1.65, 2.55, 3.02],
	[&"post", -1.81, 2.52, 3.18],
	[&"dining", 0.36, -2.44, 0.07],
]

var cars: Array[Carriage] = []
var luggage: Array[RuinsProp] = []
var engine: Carriage
var mileage := 0.0
var _running: Array[GeometryInstance3D] = []
var _air: Array[GeometryInstance3D] = []
var _wind := 0.0
var _coast := -1.0
var _braking := false
var _rolling := true


func _init() -> void:
	title = Trail.STOPS[1].title
	music = &"music_express"
	ambience = &"amb_rails"
	kill_height = -5.45


func build() -> void:
	name = "MidnightExpress"
	_moon()
	art.load_models(DIR + "ironhorse.glb")
	art.load_models(DIR + "freight.glb")
	art.load_models(DIR + "platform.glb")
	_landscape()
	_winter()
	for number in LENGTH:
		var car := Carriage.new()
		add_child(car)
		car.build(art, &"wagon" if number % 3 == 1 else &"coach", number, station(number))
		var cargo: Array = CARGO[number]
		car.load_bay(cargo[0], cargo[1], cargo[2], cargo[3])
		cars.append(car)
	_bags()
	engine = Carriage.new()
	add_child(engine)
	engine.build(art, &"engine", LENGTH, CAB)


func _bags() -> void:
	RuinsProp.KINDS.luggage = {mass = 6.5, hurt = 1.08, breaks = INF, sound = &"wood"}
	var case := BoxShape3D.new()
	case.size = Vector3(1.345, .53, .88)
	var hat := CylinderShape3D.new()
	hat.radius = .478
	hat.height = .545
	_load_bag(&"case", Vector3(station(0) - 1.01, .294, -2.31), -.21, case)
	_load_bag(&"hatbox", Vector3(station(2) + 2.59, .302, -2.38), .35, hat)
	_load_bag(&"case", Vector3(station(4) - 1.99, .294, -2.37), .37, case)
	_load_bag(&"hatbox", Vector3(station(5) - 2.3, .302, 2.66), 1.67, hat)


func _load_bag(label: StringName, at: Vector3, yaw: float, shape: Shape3D) -> void:
	var bag := RuinsProp.new()
	var visual := Node3D.new()
	art.prop(visual, label, Vector3.ZERO, 0, 1, false)
	bag.setup("luggage", Transform3D(Basis(Vector3.UP, yaw), at),
			[[shape, Transform3D.IDENTITY]], visual, [], null)
	add_child(bag)
	luggage.append(bag)


func _moon() -> void:
	light(Color("15265b"), Color("6869a8"), Color("c7dbff"), Color("ffa563"), Color("c1bbff"),
			Vector3(0.4,0.94,-0.63), 2.06, 0.51, 0.84)
	var lights := ShaderMaterial.new()
	lights.shader = load(DIR + "solstice.gdshader")
	environment.sky.sky_material = lights
	environment.fog_depth_begin = 28.0
	environment.fog_depth_end = 102.0
	environment.fog_density = 0.73
	environment.glow_intensity = 0.72
	environment.glow_hdr_threshold = 0.97
	environment.glow_bloom = 0.04
	environment.ssao_intensity = 1.39


func _landscape() -> void:
	var bridge := (load(DIR + "viaduct.glb") as PackedScene).instantiate()
	var span: MeshInstance3D = bridge.find_children("*", "MeshInstance3D", true, false)[0]
	var arches := ShaderMaterial.new()
	arches.shader = load(DIR + "crossing.gdshader")
	_repeat(span.mesh, arches, "Viaduct", 18, 18.0)
	bridge.free()
	var valley := (load(PASS) as PackedScene).instantiate()
	var mountains := ShaderMaterial.new()
	mountains.shader = load(DIR + "pass.gdshader")
	var off := mountains.duplicate() as ShaderMaterial
	off.set_shader_parameter(&"moving", true)
	for part: MeshInstance3D in valley.find_children("*", "MeshInstance3D", true, false):
		if String(part.name).begins_with("loop_"):
			_repeat(part.mesh, off, String(part.name), 3, 144.0)
		else:
			Trinkets.mount(self, part.mesh, part.position, mountains, false).name = part.name
	valley.free()


func _repeat(mesh: Mesh, finish: Material, label: String, count: int, by: float) -> void:
	var scroll := MultiMeshInstance3D.new()
	scroll.name = label
	var copies := MultiMesh.new()
	copies.transform_format = MultiMesh.TRANSFORM_3D
	copies.mesh = mesh
	copies.instance_count = count
	for i in count:
		copies.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3.RIGHT * (float(i) - (count - 1) * .5) * by))
	scroll.multimesh = copies
	scroll.material_override = finish
	scroll.extra_cull_margin = by
	scroll.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(scroll)
	_running.append(scroll)


func _winter() -> void:
	var rand := RandomNumberGenerator.new()
	rand.seed = 71283
	var chimney := Vector3(CAB + 3.30,3.93,0.0)
	var puffs := _swarm("Steam", "steam", 7 * 6, 16, AABB(Vector3(-32,-1.5,-7.4),Vector3(36,15.5,14.8)))
	puffs.position = chimney
	for i in 7:
		var roll := rand.randf()
		for j in 6:
			var pulse := i * 6 + j
			var cluster := Color(i / 7.0 + .007 * j,j * TAU / 5.0,.86 if j else 0.0,roll)
			puffs.multimesh.set_instance_custom_data(pulse,cluster)
	var snow := _swarm("Flurries", "flurries", 2160, 5, AABB(Vector3(-74,-9,-29), Vector3(148,30,58)))
	for i in snow.multimesh.instance_count:
		snow.multimesh.set_instance_custom_data(i, Color(rand.randf(),rand.randf(),rand.randf(),rand.randf()))


func _swarm(label: String, effect: String, count: int, cuts: int, bounds: AABB) -> MultiMeshInstance3D:
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.rings = maxi(2,cuts / 2)
	ball.radial_segments = cuts
	var small := ShaderMaterial.new()
	small.shader = load(DIR + effect + ".gdshader")
	var flock := MultiMesh.new()
	flock.transform_format = MultiMesh.TRANSFORM_3D
	flock.use_custom_data = true
	flock.mesh = ball
	flock.instance_count = count
	flock.custom_aabb = bounds
	for i in count:
		flock.set_instance_transform(i, Transform3D.IDENTITY)
	var output := MultiMeshInstance3D.new()
	output.name = label
	output.multimesh = flock
	output.material_override = small
	output.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(output)
	_running.append(output)
	_air.append(output)
	return output


func begin_round() -> void:
	_rolling = true
	_wind = 0.0
	_coast = -1.0
	_braking = false
	mileage = 0.0
	for car in cars:
		car.reset()
	engine.reset()
	for bag in luggage:
		bag.reset()
	_roll(0.0)


func end_round() -> void:
	# A missed stop keeps running past the station. Ringing the bell
	# actually slows the wheels, scenery and snow on the result tape.
	_braking = parent_match and parent_match.mode is Express and parent_match.mode.success
	_coast = 0.0


func _physics_process(dt: float) -> void:
	if _rolling and (not parent_match or not parent_match.replay or not parent_match.replay.is_on()):
		_roll(dt)
		for bag in luggage:
			if not bag.is_gone() and bag.global_position.y < kill_height - 1.0:
				bag.lose()


func _roll(dt: float) -> void:
	var speed := SPEED
	if _coast >= 0.0:
		if _braking:
			speed *= 1.0 - smoothstep(0.0, STOP_IN, _coast + dt * .5)
		_coast += dt
		if _coast > 1.49:
			_rolling = false
	mileage += speed * dt
	_wind += SPEED * dt
	for part in _running:
		part.set_instance_shader_parameter(&"grow", mileage)
	for layer in _air:
		layer.set_instance_shader_parameter(&"heat", _wind)
	# Wheels radius 1 rotate clockwise when the nose goes right.
	for car in cars:
		car.turn(-mileage)
		car.fall(dt)
	engine.turn(-mileage)


static func station(number: int) -> float:
	return (number - (LENGTH - 1) * 0.5) * STEP


static func car_at(x: float) -> int:
	return clampi(floori(x / STEP + 3.0), 0, LENGTH - 1)


func first_safe(ahead := 1.0) -> int:
	for car in cars:
		if not car.dropping and (car.warning <= 0.0 or car.warning > ahead):
			return car.index
	return LENGTH - 1


func spawn_points() -> Array[Transform3D]:
	var spots: Array[Transform3D] = []
	for n in crew_size():
		var z := 0.0 if crew_size() < 2 else (-1.08 if n == 0 else 1.08)
		var start := Vector3(-32.94, 0.065, z)
		spots.append(stand(start, start + Vector3.RIGHT))
	var lines := [1, 4, 2, 5]
	if parent_match and parent_match.setup:
		match parent_match.setup.bots.size():
			3: lines = [1, 3, 5]
			4: lines = [1, 2, 4, 5]
	for n in lines.size():
		var from := Vector3(station(lines[n]) - .8, 0.07, 0)
		spots.append(stand(from, from + Vector3.LEFT))
	return spots


func focus() -> AABB:
	var x := station(first_safe(0.0)) - Carriage.HALF
	var bounds := AABB(Vector3(x,0,-4.3), Vector3(EDGE - x, 3.4, 8.6))
	# An animal can still be riding the rear roof after it uncouples.
	# Keep the camera with that roof until its rider actually tumbles.
	if parent_match and parent_match.phase == Match.Phase.FIGHT:
		for rider in parent_match.fighters:
			if rider.team == 0 and not parent_match.fallen.has(rider):
				var spot := rider.center()
				spot.y = 0
				bounds = bounds.expand(spot)
	return bounds


func ground(at: Vector3) -> float:
	if absf(at.x) > EDGE or absf(at.z) > 4.3:
		return -INF
	var car := car_at(at.x)
	if cars[car].dropping:
		return -INF
	if absf(at.x - station(car)) > Carriage.HALF:
		if absf(at.z) > 1.16 or at.x < station(car) and car > 0 and cars[car - 1].dropping:
			return -INF
	return 0.0


func is_safe(at: Vector3, ahead := 1.0) -> bool:
	if absf(at.x) > EDGE - .36 or absf(at.z) > 3.89 or not is_finite(ground(at)):
		return false
	var car := cars[car_at(at.x)]
	if car.warning > 0.0 and car.warning <= ahead:
		return false
	return absf(at.x - car.home.x) < 5.12 or absf(at.z) < .86


func path_step(from: Vector3, to: Vector3) -> Vector3:
	var on := car_at(from.x)
	var dest := car_at(to.x)
	if dest == on:
		return to
	var dir := signf(to.x - from.x)
	var near := station(on) + dir * Carriage.HALF
	# Line up with a coupling first. Once committed to a crossing,
	# aim far enough beyond the seam to reach the next roof.
	if absf(from.z) > 0.88 and (near - from.x)*dir > 0.0:
		return Vector3(near - dir * 1.46, 0, 0)
	return Vector3(near + dir * 2.64, 0, 0)
