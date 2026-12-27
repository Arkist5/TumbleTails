class_name SwingTrail
extends MeshInstance3D
## A soft ribbon that follows a paw through a big swing and is gone a moment later.

const LIFE := 0.16
const WIDE := 0.2

var _fighter: Fighter
var _bones: Array[StringName] = []
var _colour := Color.WHITE
var _points: Array[Array] = []
var _left := 0.0
var _clock := 0.0
var _was: Dictionary[StringName, Vector3] = {}
var _chosen: StringName = &""
var _mesh := ImmediateMesh.new()


func _init() -> void:
	mesh = _mesh
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3.ONE * -300.0, Vector3.ONE * 600.0)
	material_override = ribbon()


static func ribbon() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	return material


func is_free() -> bool:
	return _left <= 0.0 and _points.is_empty()


func clear() -> void:
	_left = 0.0
	_points.clear()
	_fighter = null
	_was.clear()
	_mesh.clear_surfaces()


func follow(fighter: Fighter, bones: Array[StringName], seconds: float, colour: Color) -> void:
	_fighter = fighter
	_bones = bones
	_left = seconds
	_colour = colour
	_points.clear()
	_was.clear()
	_chosen = &""


func _process(delta: float) -> void:
	if is_free():
		return
	_clock += delta
	_left -= delta
	if _left > 0.0 and is_instance_valid(_fighter):
		_pick()
		if _chosen:
			_points.append([Anatomy.at(_fighter, _chosen), _clock])
	while _points and _clock - _points[0][1] > LIFE:
		_points.pop_front()
	_draw()


# Bus does not say which paw is swinging: it is the one moving fastest.
func _pick() -> void:
	var fastest := 0.0
	var best := &""
	for bone in _bones:
		var at := Anatomy.at(_fighter, bone) - _fighter.center()
		var moved := at.distance_to(_was.get(bone, at))
		_was[bone] = at
		if moved > fastest:
			fastest = moved
			best = bone
	if _chosen == &"" and fastest > 0.05:
		_chosen = best


func _draw() -> void:
	_mesh.clear_surfaces()
	if _points.size() < 2:
		return
	var eye := Pane.eye(self, _points[-1][0]).global_position
	var middles := PackedVector3Array()
	var sides := PackedVector3Array()
	var fades := PackedFloat32Array()
	for index in _points.size():
		var at: Vector3 = _points[index][0]
		var next: Vector3 = _points[mini(index + 1, _points.size() - 1)][0]
		var before: Vector3 = _points[maxi(index - 1, 0)][0]
		var fresh: float = 1.0 - (_clock - _points[index][1]) / LIFE
		# Pointed at the tail and rounded off at the paw.
		var front := minf(1.0, float(_points.size() - 1 - index) / 2.0)
		middles.append(at)
		sides.append((next - before).cross(eye - at).normalized() * WIDE * fresh * (0.35 + 0.65 * front))
		fades.append(_colour.a * fresh)
	# Two strips that share a bright middle line and are clear at the edges.
	for edge: float in [-1.0, 1.0]:
		_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for index in middles.size():
			var colour := _colour
			colour.a = fades[index]
			_mesh.surface_set_color(colour)
			_mesh.surface_add_vertex(middles[index])
			colour.a = 0.0
			_mesh.surface_set_color(colour)
			_mesh.surface_add_vertex(middles[index] + sides[index] * edge)
		_mesh.surface_end()
