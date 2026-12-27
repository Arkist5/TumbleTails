class_name MotionStage
extends Node3D
## Light, floor and one dressed stand-in playing a scripted turn. Used by the gallery and the film.

const TICK := 1.0 / 120.0

var actor: MotionStandIn
var ticks := 0
## Leaves the animal as it is, without the test body's nose and coloured paws.
var real := false
var turn: Array

var _floor: MeshInstance3D
var _water: MeshInstance3D
var _laid := "none"


func _ready() -> void:
	var sky := Environment.new()
	sky.background_mode = Environment.BG_COLOR
	sky.background_color = Color("9fb8c8")
	sky.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.ambient_light_color = Color.WHITE
	sky.ambient_light_energy = 0.45
	var world := WorldEnvironment.new()
	world.environment = sky
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-58, -35, 0)
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 25.0
	add_child(sun)
	_floor = MeshInstance3D.new()
	var paint := ShaderMaterial.new()
	paint.shader = Shader.new()
	paint.shader.code = """shader_type spatial;
varying vec3 at;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 cell = floor(at.xz * 2.0);
	ALBEDO = mix(vec3(0.52, 0.6, 0.42), vec3(0.6, 0.68, 0.5), mod(cell.x + cell.y, 2.0));
	ROUGHNESS = 1.0;
}"""
	_floor.material_override = paint
	add_child(_floor)
	_water = MeshInstance3D.new()
	var pond := PlaneMesh.new()
	pond.size = Vector2(80, 80)
	var wet := StandardMaterial3D.new()
	wet.albedo_color = Color(0.2, 0.62, 0.7, 0.42)
	wet.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wet.roughness = 0.2
	pond.material = wet
	_water.mesh = pond
	_water.sorting_offset = 100.0
	add_child(_water)


func begin(turn_name: String, animal := 0) -> void:
	if actor:
		actor.free()
	turn = MotionScenes.all()[turn_name]
	ticks = 0
	actor = MotionStandIn.new()
	actor.animal = animal
	if turn.size() > 3:
		actor.height = turn[3]
	add_child(actor)
	if not real:
		_dress(actor.skin.skeleton)
	var shape := String((turn[3] as Callable).get_method()) if turn.size() > 3 else "flat"
	_water.visible = shape in ["lagoon", "shore"]
	if shape != _laid:
		_laid = shape
		_lay_floor()


func step() -> void:
	turn[1].call(actor, ticks, ticks * TICK)
	actor.tick(TICK)
	ticks += 1


func _lay_floor() -> void:
	if _laid == "flat":
		var plane := PlaneMesh.new()
		plane.size = Vector2(80, 80)
		_floor.mesh = plane
		return
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cell := 0.15
	for x in range(-24, 24):
		for z in range(-40, 160):
			var corners: Array[Vector3] = []
			for offset: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
				var px := (x + offset.x * 0.999) * cell
				var pz := (z + offset.y * 0.999) * cell
				corners.append(Vector3(px, actor.floor_at(Vector3(px, 0, pz)), pz))
			if corners.any(func(p: Vector3) -> bool: return p.y < -50.0):
				continue
			for i: int in [0, 1, 2, 0, 2, 3]:
				tool.add_vertex(corners[i])
	tool.generate_normals()
	_floor.mesh = tool.commit()


## The plain body reads better with a face and coloured paws: left warm, right cool.
func _dress(skeleton: Skeleton3D) -> void:
	_ball(skeleton, "head", Vector3(0.14, 1.34, 0.33), 0.05, Color.BLACK)
	_ball(skeleton, "head", Vector3(-0.14, 1.34, 0.33), 0.05, Color.BLACK)
	_ball(skeleton, "head", Vector3(0, 1.22, 0.38), 0.07, Color.WHITE)
	for side: String in ["L", "R"]:
		var x := 1.0 if side == "L" else -1.0
		var tint := Color("c8202a") if side == "L" else Color("2050c8")
		_ball(skeleton, "hand_" + side, Vector3(0.68 * x, 0.62, 0), 0.128, tint)
		_ball(skeleton, "foot_" + side, Vector3(0.15 * x, 0.1, 0.12), 0.1, tint)


func _ball(skeleton: Skeleton3D, bone: String, at: Vector3, radius: float, tint: Color) -> void:
	var hook := BoneAttachment3D.new()
	hook.bone_name = bone
	skeleton.add_child(hook)
	var ball := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	var paint := StandardMaterial3D.new()
	paint.albedo_color = tint
	mesh.material = paint
	ball.mesh = mesh
	ball.transform = skeleton.get_bone_global_rest(skeleton.find_bone(bone)).affine_inverse() * Transform3D(Basis.IDENTITY, at)
	hook.add_child(ball)
