class_name BayWater
extends Node3D
## Trade winds, sea, flanking cays and storm front. Weather follows the
## adventure clock and rewinds with the tape, even during a boarding leap.

const DIR := "res://adventure/bay/"
const CLOUDS := "res://arena/textures/cloud.png"
const SEA := -3.25
const LAND := ["islets", "harbor", "horizon"]

var weather := 0.0
var clock := 0.0
var _affected: Array[GeometryInstance3D] = []
var _sky: MeshInstance3D
var _lagoon: MeshInstance3D
var _jet: Array[MultiMeshInstance3D] = []
var _collar: Array[MeshInstance3D] = []
var _ages: Array[float] = []
var _at := 0
var _wakes := {}


func build() -> void:
	name = "SharkbaitSea"
	var bowl := SphereMesh.new()
	bowl.height = 544.
	bowl.radius = 272.
	bowl.radial_segments = 40
	bowl.rings = 17
	_sky = _show(bowl, _material("tradewind",true), "WindwardSky")
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * 2.0
	plane.subdivide_depth = 173
	plane.subdivide_width = 173
	var shine := _material("brine",true)
	shine.render_priority = 9
	_lagoon = _show(plane, shine, "BlueChannel")
	_lagoon.position.y = SEA
	_lagoon.custom_aabb = AABB(Vector3(-239,-1.,-239),Vector3(478,2.,478))
	var shore := (load(DIR + "cays.glb") as PackedScene).instantiate()
	var ink := _material("cays")
	var spray := ink.duplicate() as ShaderMaterial
	spray.set_shader_parameter(&"kind",2)
	var fumes := ink.duplicate() as ShaderMaterial
	fumes.set_shader_parameter(&"kind",1)
	for island: MeshInstance3D in shore.find_children("*","MeshInstance3D",true,false):
		var paint := ink
		if island.name == &"plume":
			paint = fumes
		elif island.name == &"surf":
			paint = spray
		else:
			assert(String(island.name) in LAND)
		_show(island.mesh,paint,island.name)
	shore.free()
	_spray()
	_rain()
	weather = -1.
	paint_at(0.,0.)


func _show(mesh: Mesh, ink: ShaderMaterial, label: String) -> MeshInstance3D:
	var made := Trinkets.mount(self, mesh, Vector3.ZERO, ink, false)
	made.name = label
	_affected.append(made)
	return made


static func _material(effect: String, texture := false) -> ShaderMaterial:
	var shader := ShaderMaterial.new()
	shader.shader = load(DIR + effect + ".gdshader")
	if texture:
		shader.set_shader_parameter(&"clouds",load(CLOUDS))
	return shader


func paint_at(at: float, squall: float) -> void:
	var dt := maxf(0.,at-clock)
	clock = at
	for i in _jet.size():
		if _ages[i] < 0.:
			continue
		_ages[i] += dt
		if _ages[i] >= 1.08:
			_hide(i)
		else:
			_jet[i].set_instance_shader_parameter(&"grow",_ages[i])
			_collar[i].set_instance_shader_parameter(&"ring",_ages[i])
	for node in _affected:
		node.set_instance_shader_parameter(&"grow", clock)
		if squall != weather:
			node.set_instance_shader_parameter(&"warn", squall)
	weather = squall


## The same three wave directions as the vertex shader. Boats, fins and
## the waterline of a jumping shark ride the same swell from either seat.
func crest(x: float, z: float) -> float:
	var lee := 1. - smoothstep(21.,37.,Vector2(x,z).length())
	var up := .132*sin(.492*x+.33*z+clock*1.91) + .079*sin(.189*x-.76*z+clock*1.42)
	up += .034*sin(1.63*x+.773*z+clock*2.74)
	return SEA + up * lerpf(.288,1.+.81*weather,lee)


func wake(label: String, kind := 0) -> MeshInstance3D:
	if not _wakes.has(kind):
		var plane := PlaneMesh.new()
		plane.size = [Vector2(6.,7.1),Vector2(8.6,8.6),Vector2(30.,13.)][kind]
		plane.center_offset.z = -1.29 if kind == 0 else 0.
		plane.subdivide_width = 37
		plane.subdivide_depth = 23
		var paint := _material("slipstream",true)
		paint.render_priority = 10
		paint.set_shader_parameter(&"mode",kind)
		plane.material = paint
		_wakes[kind] = plane
	var part := _show(_wakes[kind],null,label)
	part.extra_cull_margin = .64
	part.position.y = SEA
	part.set_instance_shader_parameter(&"heat",1.)
	part.set_instance_shader_parameter(&"ring",0.)
	part.set_instance_shader_parameter(&"warn",maxf(0.,weather))
	part.set_instance_shader_parameter(&"grow",clock)
	return part


func _spray() -> void:
	var drop := SphereMesh.new()
	drop.radius = 1.
	drop.height = 2.
	drop.radial_segments = 8
	drop.rings = 4
	drop.material = _material("jetsam")
	var chutes := MultiMesh.new()
	chutes.transform_format = MultiMesh.TRANSFORM_3D
	chutes.use_custom_data = true
	chutes.mesh = drop
	chutes.instance_count = 86
	var random := RandomNumberGenerator.new()
	random.seed = 1764
	for i in chutes.instance_count:
		chutes.set_instance_transform(i,Transform3D.IDENTITY)
		chutes.set_instance_custom_data(i,Color(random.randf(),random.randf(),random.randf(),random.randf()))
	for i in 4:
		var fall := MultiMeshInstance3D.new()
		fall.name = "Break%d" % i
		fall.multimesh = chutes
		fall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fall.custom_aabb = AABB(Vector3(-7.,-2.,-7.),Vector3(14.,10.,14.))
		add_child(fall)
		fall.set_instance_shader_parameter(&"grow",0.)
		fall.set_instance_shader_parameter(&"heat",1.)
		fall.set_instance_shader_parameter(&"warn",0.)
		_jet.append(fall)
		_collar.append(wake("Ripples%d" % i,1))
		_ages.append(-1.)
		_hide(i)


func _rain() -> void:
	var shower := MultiMesh.new()
	shower.transform_format = MultiMesh.TRANSFORM_3D
	shower.use_custom_data = true
	shower.mesh = QuadMesh.new()
	shower.instance_count = 1456
	var rand := RandomNumberGenerator.new()
	rand.seed = 3764
	for i in shower.instance_count:
		shower.set_instance_transform(i,Transform3D.IDENTITY)
		shower.set_instance_custom_data(i,Color(rand.randf(),rand.randf(),rand.randf(),rand.randf()))
	var rain := MultiMeshInstance3D.new()
	rain.name = "Squall"
	rain.multimesh = shower
	rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rain.custom_aabb = AABB(Vector3(-30,-6,-24),Vector3(60,24,48))
	var mist := _material("squall")
	mist.render_priority = 12
	rain.material_override = mist
	add_child(rain)
	_affected.append(rain)


func splash(at: Vector3, height := 1.) -> void:
	var i := _at
	_at = (_at+1) % _jet.size()
	_ages[i] = 0.
	var body := _jet[i]
	body.position = Vector3(at.x,crest(at.x,at.z),at.z)
	body.rotation.y = .91*i + .72*clock
	body.set_instance_shader_parameter(&"grow",0.)
	body.set_instance_shader_parameter(&"heat",height)
	body.set_instance_shader_parameter(&"warn",weather)
	var ripple := _collar[i]
	ripple.position = Vector3(at.x,SEA,at.z)
	ripple.set_instance_shader_parameter(&"ring",0.)
	body.visible = true
	ripple.visible = true
	body.reset_physics_interpolation()
	ripple.reset_physics_interpolation()


func clear() -> void:
	for i in _jet.size():
		_hide(i)
	_at = 0


func _hide(i: int) -> void:
	_ages[i] = -1.
	_jet[i].visible = false
	_collar[i].visible = false


func rain_on_tape() -> float:
	return _sky.get_instance_shader_parameter(&"warn")
