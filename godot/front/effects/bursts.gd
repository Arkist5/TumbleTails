class_name Bursts
extends MultiMeshInstance3D
## A ring of particles drawn in one call. Spawning writes one instance; the shader does the rest.

enum Kind { STAR, PUFF, RING, FLASH, STREAK, CONFETTI }

const MOST := 900

var _shader := ShaderMaterial.new()
var _next := 0
var _clock := 0.0
var spawned := 0
## Hears about every particle while a round is being recorded.
var tape: ReplayTape


func _init() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3.ONE * -500.0, Vector3.ONE * 1000.0)
	_shader.shader = load("res://front/effects/burst.gdshader")
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	quad.material = _shader
	multimesh.mesh = quad
	multimesh.instance_count = MOST
	for index in MOST:
		multimesh.set_instance_custom_data(index, Color(-999, 0.001, 0, 0))


func _process(delta: float) -> void:
	_clock += delta
	_shader.set_shader_parameter(&"clock", _clock)


## Everything in the air is gone.
func wipe() -> void:
	_clock += 60.0
	_shader.set_shader_parameter(&"clock", _clock)


## look: gravity, drag, size, spin, growth, stretch. Missing ones are 0, or 1 for growth and stretch.
func one(kind: Kind, colour: Color, at: Vector3, velocity: Vector3, life: float, look: Dictionary, spin_seed := -1.0) -> void:
	if spin_seed < 0.0:
		spin_seed = randf()
	if tape and kind != Kind.CONFETTI:
		tape.note_spark([kind, colour, at, velocity, life, look, spin_seed])
	var numbers := Basis(
		velocity,
		Vector3(look.get("gravity", 0.0), look.get("drag", 0.0), look.get("size", 0.3)),
		Vector3(look.get("spin", 0.0), look.get("growth", 1.0), look.get("stretch", 1.0)))
	multimesh.set_instance_transform(_next, Transform3D(numbers, at))
	multimesh.set_instance_color(_next, colour.srgb_to_linear())
	multimesh.set_instance_custom_data(_next, Color(_clock + look.get("delay", 0.0), life, float(kind), spin_seed))
	_next = (_next + 1) % MOST
	spawned += 1


## `count` of them flying out in a cone round `way` (or all round when it is zero).
func spray(kind: Kind, colours: Array, count: int, at: Vector3, way: Vector3, speed: float, lift: float, life: float, look: Dictionary) -> void:
	for index in count:
		var turn := randf() * TAU
		var out := Vector3(sin(turn), 0, cos(turn)) * speed * randf_range(0.45, 1.0)
		if way != Vector3.ZERO:
			out = out * 0.55 + way * speed * randf_range(0.3, 1.0)
		var mine := look.duplicate()
		mine.size = look.size * randf_range(0.7, 1.3)
		mine.spin = look.get("spin", 0.0) * randf_range(-1.0, 1.0)
		one(kind, colours[index % colours.size()], at, out + Vector3.UP * lift * randf_range(0.4, 1.3), life * randf_range(0.7, 1.15), mine)
