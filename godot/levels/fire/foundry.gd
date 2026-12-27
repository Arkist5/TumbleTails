extends Node3D
## The other face of the volcano. The shutters, kilns and stone teeth are
## static and pre-lit. Four cooling pots share the oval rail above the lava.

const MODEL := "res://levels/fire/meshes/foundry.glb"
const FINISH := "res://levels/fire/shaders/foundry.gdshader"
const COUNT := 4

var paint := ShaderMaterial.new()
var pots: Array[MeshInstance3D] = []
var age := 0.0


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	paint.shader = load(FINISH)
	paint.set_shader_parameter(&"cloud_map", load("res://arena/textures/cloud.png"))
	var model := (load(MODEL) as PackedScene).instantiate()
	var parts := {}
	for piece: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		parts[String(piece.name)] = piece.mesh
	model.free()
	for part: String in ["Caldera", "Teeth", "Ironworks", "Rail"]:
		_place(part, parts[part])
	for i in COUNT:
		pots.append(_place("Pot%d" % i, parts.Stowaway if i == 0 else parts.Ladle))
	_run()


func _place(label: String, mesh: Mesh) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	piece.name = label
	piece.mesh = mesh
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	piece.material_override = paint
	add_child(piece)
	return piece


func _process(delta: float) -> void:
	age += delta
	_run()


func _run() -> void:
	for index in pots.size():
		var angle := -2.29 + index * TAU / COUNT + age * 0.098
		var at := Vector3(13.2 * cos(angle), 5.55, 23.4 + 2.4 * sin(angle))
		var swing := 0.026 * sin(age * 2.2 + index) - 0.016 * cos(angle)
		var face := atan2(-at.x, -at.z)
		pots[index].transform = Transform3D(Basis(Vector3.UP, face) * Basis(Vector3.BACK, swing), at)
