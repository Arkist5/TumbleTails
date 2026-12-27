extends BoneAttachment3D
## A knitted scarf round the neck, with a loose end down the back that swings a little.

const KNIT := """
shader_type spatial;
varying vec3 at;
uniform vec3 tint : source_color;
void vertex() { at = VERTEX; }
void fragment() {
	float band = step(0.5, fract(UV.x * UV2.x));
	float rib = 0.5 + 0.5 * sin(UV.x * UV2.x * 60.0) * sin(UV.y * 40.0);
	ALBEDO = mix(tint, vec3(1.0, 0.93, 0.80), band) * mix(0.78, 1.08, rib);
	ROUGHNESS = 0.95;
	RIM = 0.5;
	RIM_TINT = 0.6;
}
"""

static var _shader: Shader
static var _ring: Mesh
static var _end: Mesh
static var _paints: Dictionary[Color, ShaderMaterial] = {}

var _tail := MeshInstance3D.new()
var _was := Vector3.INF
var _swing := Vector3.ZERO


func _init(colour: Color, animal: int) -> void:
	bone_name = "chest"
	if _shader == null:
		_shader = Shader.new()
		_shader.code = KNIT
		_ring = _make_ring()
		_end = _make_end()
	if not _paints.has(colour):
		var paint := ShaderMaterial.new()
		paint.shader = _shader
		paint.set_shader_parameter(&"tint", colour)
		_paints[colour] = paint
	var ring := MeshInstance3D.new()
	ring.mesh = _ring
	ring.material_override = _paints[colour]
	_tail.mesh = _end
	_tail.material_override = _paints[colour]
	add_child(ring)
	add_child(_tail)
	set_meta(&"animal", animal)


func _ready() -> void:
	# The skeleton's bones may lean any way; the scarf is made upright in the standing pose.
	var skeleton := get_parent() as Skeleton3D
	var rest := skeleton.get_bone_global_rest(skeleton.find_bone("chest"))
	for child: Node3D in get_children():
		child.transform = rest.affine_inverse() * child.transform


static func _make_ring() -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var around := 40
	var sides := 10
	for a in around + 1:
		var turn := TAU * a / around
		var lean := cos(turn)
		var middle := Vector3(sin(turn) * 0.275, 1.0 - lean * 0.035, cos(turn) * 0.245)
		var out := Vector3(sin(turn), 0, cos(turn))
		for s in sides + 1:
			var roll := TAU * s / sides
			var normal := (out * cos(roll) + Vector3.UP * sin(roll)).normalized()
			tool.set_normal(normal)
			tool.set_uv(Vector2(float(a) / around, float(s) / sides))
			tool.set_uv2(Vector2(9.0, 0))
			tool.add_vertex(middle + out * cos(roll) * 0.075 + Vector3.UP * sin(roll) * 0.095)
	for a in around:
		for s in sides:
			var i := a * (sides + 1) + s
			for v: int in [i, i + 1, i + sides + 1, i + 1, i + sides + 2, i + sides + 1]:
				tool.add_index(v)
	return tool.commit()


## The loose end, hanging from the origin.
static func _make_end() -> Mesh:
	var box := BoxMesh.new()
	box.size = Vector3(0.17, 0.46, 0.05)
	box.subdivide_depth = 1
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := 6
	for row in steps + 1:
		var t := float(row) / steps
		for p: Vector3 in [Vector3(-0.085, 0, 0.022), Vector3(0.085, 0, 0.022), Vector3(0.085, 0, -0.022), Vector3(-0.085, 0, -0.022), Vector3(-0.085, 0, 0.022)]:
			tool.set_normal(Vector3(p.x * 4.0, 0, p.z * 30.0).normalized())
			tool.set_uv(Vector2(t, 0.5 + p.x * 3.0))
			tool.set_uv2(Vector2(3.0, 0))
			tool.add_vertex(Vector3(p.x * (1.0 + t * 0.25), -t * 0.46, p.z - sin(t * PI * 0.5) * 0.03))
	for row in steps:
		for s in 4:
			var i := row * 5 + s
			for v: int in [i, i + 5, i + 1, i + 1, i + 5, i + 6]:
				tool.add_index(v)
	return tool.commit()


func _process(delta: float) -> void:
	var skeleton := get_parent() as Skeleton3D
	var here := global_position
	if _was == Vector3.INF or here.distance_to(_was) > 2.0:
		_was = here
	var speed := (here - _was) / maxf(delta, 0.001)
	_was = here
	var local := global_basis.orthonormalized().inverse() * speed
	_swing = _swing.lerp(local.limit_length(9.0), 1.0 - exp(-9.0 * delta))
	var rest := skeleton.get_bone_global_rest(skeleton.find_bone("chest"))
	# Trails behind when they run.
	var lift := clampf(_swing.length() * 0.12, 0.0, 1.1) + 0.12
	_tail.transform = rest.affine_inverse() * Transform3D(Basis(Vector3.RIGHT, lift) * Basis(Vector3.BACK, clampf(_swing.x * 0.05, -0.4, 0.4)), Vector3(0.10, 0.99, -0.27))
