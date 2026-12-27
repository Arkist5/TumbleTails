extends Node3D
## The far shrines answer the arena bell. The lanterns light in a wave and
## the largest bell swings on its beam a heartbeat after the real strike.

const HALL := Vector3(0, -0.69, 43)
const SIZE := 1.50
const REPLY := (43.0 - 18.0) / 32.0
const END := 4.5

var _paint := ShaderMaterial.new()
var _bell: MeshInstance3D
var _age := END
var _strength := 0.0
var _swing := Vector2.ZERO


func build(far: Material, leaves: Material) -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var studio := (load("res://arena/meshes/belfry.glb") as PackedScene).instantiate()
	_paint.shader = load("res://arena/shaders/belfry.gdshader")
	for item: MeshInstance3D in studio.find_children("*", "MeshInstance3D", true, false):
		var part := MeshInstance3D.new()
		part.name = item.name
		part.mesh = item.mesh
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		match item.name:
			&"Steps":
				part.material_override = far
			&"Orchard":
				part.material_override = leaves
			&"Echo":
				part.material_override = _paint
				part.position = HALL + Vector3.UP * 4.73 * SIZE
				part.scale = Vector3.ONE * SIZE
				_bell = part
			_:
				part.material_override = _paint
		add_child(part)
	studio.free()
	Bus.arena_moment.connect(_answer)
	reset()


func reset() -> void:
	_age = END
	_swing = Vector2.ZERO
	_bell.rotation.z = 0.0
	_paint.set_shader_parameter(&"echo", _age)
	set_process(false)


func _answer(id: StringName, _point: Vector3, power: float) -> void:
	if id != &"bell" or _age < 0.9:
		return
	_strength = clampf(0.24 + 0.76 * power, 0.0, 1.0)
	_paint.set_shader_parameter(&"force", _strength)
	_age = 0.0
	set_process(true)


func _process(delta: float) -> void:
	var before := _age
	_age += delta
	_paint.set_shader_parameter(&"echo", _age)
	# The brass can still be swinging when a second toll reaches it.
	# Keep its angle and add an impulse rather than restarting the swing.
	if before < REPLY and _age >= REPLY:
		_swing.x = clampf(_swing.x + _strength * 0.4, -0.52, 0.52)
	_swing = _swing.rotated(delta * 5.2) * exp(-1.15 * delta)
	_bell.rotation.z = _swing.y
	if _age >= END:
		reset()
