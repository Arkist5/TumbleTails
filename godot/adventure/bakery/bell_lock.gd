class_name BellLock
extends Node3D
## Two lamps on a brass latch. A bell opens its half of the lock. The
## cloche springs free while the order is already available to pick up.

var sockets: Array[MeshInstance3D] = []
var _time := 0.0
var _off := false
var _home := Vector3.ZERO


func build(map: Bakery) -> void:
	name = "CakeCover"
	_home = map.cake
	map.art.load_models(Bakery.FOLDER + "cloche.glb")
	var dome := map.art.prop(self, &"glass")
	dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var glass := ShaderMaterial.new()
	glass.shader = load(Bakery.FOLDER + "cloche.gdshader")
	glass.render_priority = 2
	dome.material_override = glass
	var metal := map.art.prop(self, &"brass")
	metal.material_override = Trinkets.paint(Color.WHITE, 0.31, 0.46)
	for side: float in [-1.0, 1.0]:
		var cut := Trinkets.bead(self, Vector3(-side * 0.46, 0.631, 0.94), Vector3(0.12, 0.12, 0.067), Trinkets.paint(Color.WHITE, 0.17, 0.27), 14)
		cut.rotation.y = -side * 0.445
		sockets.append(cut)
	reset()


func reset() -> void:
	_off = false
	_time = 0.0
	show()
	transform = Transform3D(Basis(Vector3.UP, -PI * 0.5), _home)
	for jewel in sockets:
		jewel.set_instance_shader_parameter(&"glow", Color(1.0, 0.224, 0.294, 0.13))
	reset_physics_interpolation()


func chime(which: int, open: bool) -> void:
	sockets[which].set_instance_shader_parameter(&"glow", Color(0.21, 1.0, 0.73, 0.71))
	_time = 0.0
	_off = open


func tick(dt: float) -> void:
	if not visible:
		return
	_time += dt
	if _off:
		var t := clampf(_time / 0.72, 0.0, 1.0)
		var airborne := Vector3(1.68, 5.7, -1.7) * t + Vector3.UP * sin(PI * t) * 0.8
		position = _home + airborne
		var angle := smoothstep(0.12, 0.98, t)
		rotation = Vector3(angle * 1.61, -PI * 0.5, -angle * 1.26)
		scale = Vector3.ONE * (1.0 - smoothstep(0.44, 1.1, t))
		visible = t < 1.0
