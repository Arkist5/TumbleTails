extends RefCounted
## Gives the grey test body a coat colour and a simple face, so menus and films can be judged
## before the real animals arrive.


static func dress(skin: AnimalSkin, animal: int) -> void:
	var look: Dictionary = Roster.ANIMALS[animal]
	var coat := _cloth(Color(look.coat))
	var inner := _cloth(Color(look.ear))
	for mesh: MeshInstance3D in skin.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = coat
	var head := BoneAttachment3D.new()
	head.bone_name = "head"
	skin.skeleton.add_child(head)
	var face := Node3D.new()
	# Undo the bone's own turn so the face can be placed in plain model space.
	var rest := skin.skeleton.get_bone_global_rest(skin.skeleton.find_bone("head"))
	face.transform = rest.affine_inverse()
	head.add_child(face)
	var ink := StandardMaterial3D.new()
	ink.albedo_color = Color("241a33")
	ink.roughness = 0.08
	var white := StandardMaterial3D.new()
	white.albedo_color = Color.WHITE
	white.emission_enabled = true
	white.emission = Color.WHITE
	white.emission_energy_multiplier = 0.6
	for side in [-1.0, 1.0]:
		_ball(face, Vector3(0.135 * side, 1.31, 0.325), Vector3(0.052, 0.07, 0.035), ink)
		_ball(face, Vector3(0.12 * side, 1.335, 0.36), Vector3.ONE * 0.017, white)
		_ball(face, Vector3(0.23 * side, 1.2, 0.27), Vector3(0.05, 0.032, 0.03), _cloth(Color("ff9a9a")))
	_ball(face, Vector3(0, 1.18, 0.315), Vector3(0.125, 0.085, 0.09), _cloth(Color("fff5de")))
	_ball(face, Vector3(0, 1.225, 0.4), Vector3(0.045, 0.032, 0.03), inner if look.kind == "duck" else ink)


static func _ball(parent: Node3D, at: Vector3, size: Vector3, material: Material) -> void:
	var ball := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 2.0
	mesh.radial_segments = 20
	mesh.rings = 10
	ball.mesh = mesh
	ball.scale = size
	ball.position = at
	ball.material_override = material
	parent.add_child(ball)


static func _cloth(colour: Color) -> StandardMaterial3D:
	var cloth := StandardMaterial3D.new()
	cloth.albedo_color = colour
	cloth.roughness = 1.0
	cloth.rim_enabled = true
	cloth.rim = 0.25
	cloth.rim_tint = 0.7
	return cloth
