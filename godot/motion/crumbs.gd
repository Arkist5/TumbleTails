class_name MotionCrumbs
extends Node3D
## Small things that come off an animal: drops when it shakes itself dry, a dragon's cotton puffs, bubbles.
## A fixed handful of balls made on first use, thrown by hand, so nothing has to warm up.

const MOST := 26

class Bit:
	var ball: MeshInstance3D
	var speed := Vector3.ZERO
	var weight := 0.0
	var drag := 0.0
	var size := 0.1
	var grow := 1.0
	var age := 9.0
	var life := 1.0

static var _mesh: SphereMesh
static var _paint := {}

var _bits: Array[Bit] = []
var _next := 0


func _init() -> void:
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	set_process(false)


## `mouth` is where it comes from, looking out along +Z.
func throw(kind: String, mouth: Transform3D, moving := Vector3.ZERO) -> void:
	if DisplayServer.get_name() == "headless" or not is_inside_tree():
		return
	match kind:
		"drops":
			for i in 7:
				var round_it := randf() * TAU
				var out := (mouth.basis * Vector3(sin(round_it), randf_range(-0.1, 0.9), cos(round_it) * 0.7)).normalized()
				_add(kind, mouth.origin + out * 0.36, moving + out * randf_range(1.8, 3.6), 13.0, 0.4, randf_range(0.022, 0.045), 0.7, randf_range(0.35, 0.6))
		"puff":
			for i in 4:
				var out := (mouth.basis * Vector3(randf_range(-0.3, 0.3), randf_range(-0.05, 0.3), 1.0)).normalized()
				_add(kind, mouth.origin + out * (0.46 + 0.05 * i), moving + out * randf_range(0.9, 1.7), -1.1, 2.4, randf_range(0.055, 0.095), 2.1, randf_range(0.8, 1.2))
		"bubble":
			_add(kind, mouth.origin + mouth.basis.z * 0.5, moving + mouth.basis.z * 0.5 + Vector3(randf_range(-0.2, 0.2), 0.3, 0.0), -0.7, 1.5, randf_range(0.05, 0.085), 1.5, randf_range(1.2, 1.7))


## A couple of cotton tufts leave the moving paw, then hang in the air.
func brush(hand: Vector3, out: Vector3, forward: Vector3, moving: Vector3) -> void:
	if DisplayServer.get_name() == "headless" or not is_inside_tree():
		return
	for i in 6:
		var curl := sin(i * 2.6)
		var start := hand + forward * 0.13 + out * (0.12 + 0.025 * curl)
		var speed := moving + out * (1.2 + 0.24 * i) + Vector3.UP * (0.65 + curl * 0.82) + forward * cos(1.9 * i) * 0.65
		_add("puff", start, speed, 3.6, 3.2, 0.023 + 0.009 * (i % 3), 1.4, 0.28 + 0.038 * i)


func _add(kind: String, at: Vector3, speed: Vector3, weight: float, drag: float, size: float, grow: float, life: float) -> void:
	if _bits.size() < MOST:
		var fresh := Bit.new()
		fresh.ball = MeshInstance3D.new()
		fresh.ball.mesh = _ball()
		fresh.ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(fresh.ball)
		_bits.append(fresh)
	var bit := _bits[_next % _bits.size()] if _bits.size() == MOST else _bits[-1]
	_next += 1
	bit.ball.material_override = _colour(kind)
	bit.ball.global_position = at
	bit.speed = speed
	bit.weight = weight
	bit.drag = drag
	bit.size = size
	bit.grow = grow
	bit.age = 0.0
	bit.life = life
	set_process(true)


func _process(delta: float) -> void:
	var busy := false
	for bit in _bits:
		bit.age += delta
		var share := bit.age / bit.life
		bit.ball.visible = share < 1.0
		if share >= 1.0:
			continue
		busy = true
		bit.speed.y -= bit.weight * delta
		bit.speed *= exp(-bit.drag * delta)
		bit.ball.global_position += bit.speed * delta
		# Swells, then goes to nothing instead of fading: no see-through layers to sort.
		var size := bit.size * lerpf(1.0, bit.grow, sqrt(share)) * sqrt(minf(1.0, (1.0 - share) * 3.0)) * minf(1.0, 0.4 + share * 8.0)
		bit.ball.scale = Vector3.ONE * maxf(size, 0.001)
	if not busy:
		set_process(false)


static func _ball() -> SphereMesh:
	if not _mesh:
		_mesh = SphereMesh.new()
		_mesh.radius = 1.0
		_mesh.height = 2.0
		_mesh.radial_segments = 14
		_mesh.rings = 7
	return _mesh


static func _colour(kind: String) -> StandardMaterial3D:
	if not _paint.has(kind):
		var paint := StandardMaterial3D.new()
		paint.albedo_color = {"drops": Color("bfe9f7"), "puff": Color("f3efe9"), "bubble": Color("d8c9ff")}[kind]
		paint.roughness = 1.0 if kind == "puff" else 0.08
		paint.emission_enabled = true
		paint.emission = paint.albedo_color
		paint.emission_energy_multiplier = 0.25
		_paint[kind] = paint
	return _paint[kind]
