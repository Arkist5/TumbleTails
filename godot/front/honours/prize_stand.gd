class_name PrizeStand
extends SubViewport
## One little photo studio. The same lights and sculpts make the shelf
## miniatures (tests/film/prize_sheet.gd) and the rotating prize on display.

const SCULPTS := "res://front/honours/meshes/prizes.glb"
const PITCH := 11.0
const CELL := 2.36

var models := {}
var camera := Camera3D.new()
var picked: Node3D
var _sheet := false
var _clock := 0.0
var _turn := 0.0
var _sweep := 0.0
var _start := 0.0
var _yaw := 0.0
var _return := 0.0


func _init(atlas := false) -> void:
	_sheet = atlas
	disable_3d = false
	own_world_3d = true
	transparent_bg = true
	size = Vector2i(1024, 768) if atlas else Vector2i(736, 736)
	msaa_3d = Viewport.MSAA_4X if atlas or Settings.values.quality > 0 else Viewport.MSAA_2X
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	gui_disable_input = true


func _ready() -> void:
	var trophies: Node3D = (load(SCULPTS) as PackedScene).instantiate()
	add_child(trophies)
	add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = CELL * 3.0 if _sheet else 2.74
	camera.near = 0.1
	camera.far = 28.0
	camera.rotation_degrees.x = -PITCH
	var face := Vector3.UP * (1.0 if _sheet else 0.89)
	camera.position = face + camera.basis.z * 9.0
	camera.make_current()
	for prize: Dictionary in Honours.PRIZES:
		var sculpt := trophies.get_node(NodePath(prize.id)) as Node3D
		models[prize.id] = sculpt
		sculpt.visible = _sheet
		if _sheet:
			var tile := Honours.index_of(prize.id)
			sculpt.position = camera.basis * Vector3((tile % 4 - 1.5) * CELL, (1 - tile / 4) * CELL, 0)
	_lighting()
	if not _sheet:
		_plinth()


func choose(id: String) -> void:
	if picked:
		picked.hide()
	picked = models[id]
	picked.show()
	_turn = 1.0
	_sweep = 0.0
	_return = 0.0
	_clock = 0.0
	_yaw = -0.32


func spin() -> void:
	_sweep = 1.0
	_return = 0.0
	_start = wrapf(_yaw, -PI, PI)


func drag(radians: float) -> void:
	_sweep = 0.0
	_return = 2.0
	_yaw = wrapf(_yaw + radians, -PI, PI)


func turn(delta: float, stick: float) -> void:
	if not picked:
		return
	_clock += delta
	_turn = move_toward(_turn, 0, delta / 0.38)
	_return = move_toward(_return, 0, delta)
	var t := 1.0 - _turn
	# Feet stay on the platform. It turns towards you and springs upright.
	picked.scale = Vector3.ONE * (0.87 + 0.13 * Look.ease_back(t))
	if absf(stick) > 0.19:
		drag(stick * 3.2 * delta)
	elif _sweep > 0:
		_sweep = move_toward(_sweep, 0.0, delta / 1.6)
		_yaw = lerpf(_start, TAU, smoothstep(0.0, 1.0, 1.0 - _sweep))
	elif _return <= 0:
		_yaw = lerp_angle(_yaw, sin(_clock * 0.72) * 0.21, 1.0 - exp(-7.0 * delta))
	picked.rotation.y = _yaw


func _lighting() -> void:
	var world := Environment.new()
	var sky := Sky.new()
	var dome := ProceduralSkyMaterial.new()
	dome.sky_top_color = Color("f1f8ff")
	dome.sky_horizon_color = Color("9ecaff")
	dome.ground_horizon_color = Color("dddaf6")
	dome.ground_bottom_color = Color("665d8a")
	dome.sun_angle_max = 0.0
	sky.sky_material = dome
	world.sky = sky
	world.background_mode = Environment.BG_SKY
	world.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	world.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	world.ambient_light_energy = 0.48
	world.tonemap_mode = Environment.TONE_MAPPER_ACES
	world.tonemap_exposure = 0.57
	world.tonemap_white = 4.0
	world.ssao_enabled = true
	world.ssao_radius = 0.23
	world.ssao_intensity = 2.3
	world.adjustment_enabled = true
	world.adjustment_saturation = 0.99
	camera.environment = world
	var main := _spot(Vector3(-3.5, 5.8, 3.7), Color("fff1e6"), 1.52)
	main.shadow_enabled = true
	main.shadow_blur = 1.5
	main.shadow_opacity = 0.56
	main.shadow_normal_bias = 0.35
	main.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	main.directional_shadow_max_distance = 18.0
	_spot(Vector3(3.0, 1.0, 4.0), Color("c3eaff"), 0.59)
	_spot(Vector3(2.6, 2.8, -3.9), Color("ffebcb"), 1.9)
	_spot(Vector3(-1.9, -0.8, 1.2), Color("f3ae9e"), 0.28)


func _spot(from: Vector3, colour: Color, energy: float) -> DirectionalLight3D:
	var light := DirectionalLight3D.new()
	add_child(light)
	light.position = from
	light.look_at(Vector3.ZERO)
	light.light_color = colour
	light.light_energy = energy
	return light


func _plinth() -> void:
	_band(1.04, -0.235, 0.095, "111e42")
	_band(1.07, -0.18, 0.044, "f3ae46", 0.62)
	_band(1.05, -0.127, 0.07, "196389")
	_band(1.07, -0.08, 0.04, "ffcf62", 0.62)
	_band(1.04, -0.06, 0.024, "ffe8a0", 0.62)
	_band(1.01, -0.027, 0.054, "286484")


func _band(radius: float, y: float, height: float, colour: String, metal := 0.0) -> void:
	var surface := StandardMaterial3D.new()
	surface.albedo_color = Color(colour)
	surface.metallic = metal
	surface.roughness = 0.32 if metal else 0.84
	var mesh := CylinderMesh.new()
	mesh.height = height
	mesh.radial_segments = 96
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.material = surface
	var piece := MeshInstance3D.new()
	piece.mesh = mesh
	piece.position.y = y
	add_child(piece)
