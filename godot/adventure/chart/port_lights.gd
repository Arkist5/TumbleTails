class_name PortLights
extends SubViewport
## Handmade ports, one clear render target. Draw any slice like a stamp.
## Their time only runs while the map is on screen.

const MODEL := "res://adventure/chart/ports.glb"
const CELL := 304
const METRES := 2.92

var islands: Array[Node3D] = []
var _eye := Camera3D.new()
var _clock := 0.0
var _chosen := -1
var _spin := 0.0


func _init() -> void:
	own_world_3d = true
	transparent_bg = true
	size = Vector2i(CELL * Trail.STOPS.size(), CELL)
	msaa_3d = Viewport.MSAA_4X if Settings.values.quality > 0 else Viewport.MSAA_2X
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	gui_disable_input = true


func _ready() -> void:
	add_child(_eye)
	_eye.projection = Camera3D.PROJECTION_ORTHOGONAL
	_eye.size = METRES
	_eye.near = 0.1
	_eye.far = 26.0
	var middle := Vector3.UP * 0.90
	_eye.position = middle + Vector3(0.4, 0.54, 1.0).normalized() * 12.0
	_eye.look_at(middle)
	_eye.make_current()
	if not ResourceLoader.exists(MODEL):
		return
	var root := (load(MODEL) as PackedScene).instantiate()
	add_child(root)
	var painted := {}
	for i in Trail.STOPS.size():
		var port := root.get_node(NodePath(Trail.STOPS[i].id)) as MeshInstance3D
		# Some glTF imports switch off colour on the first shared surface.
		# The wood carries the dark sail and the banners in its vertices.
		for face in port.mesh.get_surface_count():
			var finish := port.mesh.surface_get_material(face) as StandardMaterial3D
			if finish and not finish.vertex_color_use_as_albedo:
				if not painted.has(finish):
					var copy := finish.duplicate() as StandardMaterial3D
					copy.vertex_color_use_as_albedo = true
					painted[finish] = copy
				port.set_surface_override_material(face, painted[finish])
		port.position = _eye.basis.x * (i - (Trail.STOPS.size() - 1) * 0.5) * METRES
		islands.append(port)
	var world := Environment.new()
	var sky := Sky.new()
	var dome := ProceduralSkyMaterial.new()
	dome.sky_top_color = Color("fffdf7")
	dome.sky_horizon_color = Color("d2ecff")
	dome.ground_horizon_color = Color("acaede")
	dome.ground_bottom_color = Color("705991")
	dome.sun_angle_max = 0.0
	sky.sky_material = dome
	world.sky = sky
	world.background_mode = Environment.BG_SKY
	world.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	world.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	world.ambient_light_energy = 0.54
	world.tonemap_mode = Environment.TONE_MAPPER_ACES
	world.tonemap_exposure = 0.65
	world.tonemap_white = 4.5
	_eye.environment = world
	_spot(Vector3(-2.2, 6.1, 4.6), Color("fff3d7"), 1.58)
	_spot(Vector3(5.3, 1.3, 2.3), Color("bbecff"), 0.58)
	_spot(Vector3(2.1, 3.0, -4.5), Color("ffe7bc"), 1.94)
	_spot(Vector3(-2.5, -0.9, 2.5), Color("f0c2b8"), 0.23)


func _spot(from: Vector3, colour: Color, energy: float) -> void:
	var light := DirectionalLight3D.new()
	add_child(light)
	light.position = from
	light.look_at(Vector3.ZERO)
	light.light_color = colour
	light.light_energy = energy


func advance(delta: float, chosen: int) -> void:
	_clock += delta
	if chosen != _chosen:
		_chosen = chosen
		_spin = 1.0
	_spin = move_toward(_spin, 0.0, delta * 1.8)
	for i in islands.size():
		var angle := sin(0.76 * _clock + i * 2.2) * 0.065
		if i == chosen:
			angle += 0.25 * sin(_clock * 1.3) - 0.88 * _spin * _spin
		islands[i].rotation.y = lerp_angle(islands[i].rotation.y, angle, 1.0 - exp(-12.0 * delta))


func stamp(canvas: CanvasItem, index: int, area: Rect2, tint: Color) -> void:
	if not islands:
		canvas.draw_texture_rect(Icons.get_icon(["gift", "bell", "fish", "robot", "crown", "gift"][index], Look.SUN), area.grow(-60), false)
		return
	canvas.draw_texture_rect_region(get_texture(), area, Rect2(index * CELL, 0, CELL, CELL), tint)
