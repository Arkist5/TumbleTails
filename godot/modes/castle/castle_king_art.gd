class_name CastleKingArt
## The parts of meshes/king.glb (art/castle/build_king.py): the king, the catapult, the cake and the pumpkin.
## Every part is a mesh of its own, with the place it stands at when nothing moves.

const GLB := "res://modes/castle/meshes/king.glb"
const SHADERS := "res://modes/castle/shaders/"
## Shells of fur over the skin.
const SHELLS := 5
const PILE := 0.05

static var _meshes: Dictionary[String, Mesh] = {}
static var _places: Dictionary[String, Transform3D] = {}
static var _paints: Dictionary[String, ShaderMaterial] = {}
static var _lining: SphereMesh


static func _open() -> void:
	if _meshes:
		return
	var scene := (load(GLB) as PackedScene).instantiate()
	for node: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		_meshes[String(node.name)] = node.mesh
		_places[String(node.name)] = node.transform
	scene.free()


## "sweet", "fur", "eye" or "glow".
static func paint(kind: String) -> ShaderMaterial:
	if kind == "sweet":
		return CastleLook.shared("sweet")
	if not _paints.has(kind):
		var made := ShaderMaterial.new()
		made.shader = load(SHADERS + ("king_skin" if kind == "fur" else "king_" + kind) + ".gdshader")
		if kind == "fur":
			_strand(made)
			var over := made
			for index in SHELLS:
				var shell := ShaderMaterial.new()
				shell.shader = load(SHADERS + "king_fur.gdshader")
				_strand(shell)
				shell.set_shader_parameter(&"layer", (index + 1.0) / SHELLS)
				over.next_pass = shell
				over = shell
		_paints[kind] = made
	return _paints[kind]


static func _strand(material: ShaderMaterial) -> void:
	material.set_shader_parameter(&"strands", load("res://animals/fur/strands.png"))
	material.set_shader_parameter(&"pile_length", PILE)


## One part, standing where it was modelled.
static func part(called: String, on: Node3D, kind := "sweet") -> MeshInstance3D:
	_open()
	var node := MeshInstance3D.new()
	node.name = called
	node.mesh = _meshes.get(called)
	node.transform = _places.get(called, Transform3D.IDENTITY)
	node.material_override = paint(kind)
	on.add_child(node)
	return node


## Under the velvet cap in build_king.py. The top is single sided, so we need the
## underside too whenever the king's crown flies up high enough to see into it.
static func line_crown(crown: Node3D) -> MeshInstance3D:
	if _lining == null:
		var velvet := StandardMaterial3D.new()
		velvet.albedo_color = Color("a72849")
		velvet.roughness = 0.95
		_lining = SphereMesh.new()
		_lining.radial_segments = 20
		_lining.rings = 4
		_lining.radius = 0.312
		_lining.height = 0.075
		_lining.material = velvet
	var lining := MeshInstance3D.new()
	lining.name = "Lining"
	lining.mesh = _lining
	lining.position.y = 0.062
	lining.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lining.visible = false
	crown.add_child(lining)
	return lining


## Something that wobbles: pulled back to where it should be, and past it.
class Spring:
	var value := 0.0
	var speed := 0.0
	var stiff: float
	var damp: float

	func _init(how_stiff: float, how_damped: float) -> void:
		stiff = how_stiff
		damp = how_damped

	func step(goal: float, delta: float) -> float:
		var steps := clampi(ceili(delta * 120.0), 1, 12)
		var bit := minf(delta, 0.1) / steps
		for index in steps:
			speed += ((goal - value) * stiff - speed * damp) * bit
			value += speed * bit
		return value
