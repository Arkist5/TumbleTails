class_name Trinkets
## Shared paint and a few moving parts for the five physical sets. The artist
## works in metres facing +Z. In-game, even a loaded van or a ship's cabin
## keeps its real silhouette and shadow as the camera looks through it.

const FINISH := "res://adventure/workshop/finish.gdshader"
static var _finishes := {}

var _assets: Dictionary[StringName, Mesh] = {}


func load_models(path: String) -> void:
	var root := (load(path) as PackedScene).instantiate()
	for piece: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		_assets[piece.name] = piece.mesh
	root.free()


func prop(parent: Node3D, id: StringName, point := Vector3.ZERO, yaw := 0.0, scale_by := 1.0, cut := true) -> MeshInstance3D:
	var mesh := _assets[id]
	var made := mount(parent, mesh, point, null)
	made.name = id
	made.rotation.y = yaw
	made.scale = Vector3.ONE * scale_by
	for i in mesh.get_surface_count():
		var old := mesh.surface_get_material(i) as BaseMaterial3D
		var shader: ShaderMaterial
		if old:
			var emission := old.emission_energy_multiplier if old.emission_enabled else 0.0
			shader = paint(old.albedo_color, old.roughness, old.metallic, emission, cut)
		else:
			shader = paint(Color.WHITE, 0.56, 0, 0, cut)
		made.set_surface_override_material(i, shader)
	return made


## Machinery with a moving cutaway still has the original hand-painted
## surfaces. Reuse identical finishes across all links in the mechanism.
static func refinish(piece: MeshInstance3D, path: String, materials: Dictionary, values: Dictionary) -> void:
	for i in piece.mesh.get_surface_count():
		var original := piece.get_surface_override_material(i) as ShaderMaterial
		if not materials.has(original):
			var surface := ShaderMaterial.new()
			surface.shader = load(path)
			for key in [&"paint",&"gloss",&"brass",&"lamp",&"weave"]:
				surface.set_shader_parameter(key,original.get_shader_parameter(key))
			for key in values:
				surface.set_shader_parameter(key,values[key])
			materials[original] = surface
		piece.set_surface_override_material(i,materials[original])


static func paint(colour: Color, rough := 0.52, metal := 0.0, light := 0.0, cut := true) -> ShaderMaterial:
	var key := [colour, rough, metal, light, cut]
	if not _finishes.has(key):
		var finish := ShaderMaterial.new()
		finish.shader = load(FINISH)
		finish.set_shader_parameter(&"paint", colour)
		finish.set_shader_parameter(&"weave", load("res://animals/fur/strands.png"))
		finish.set_shader_parameter(&"gloss", rough)
		finish.set_shader_parameter(&"brass", metal)
		finish.set_shader_parameter(&"lamp", light)
		finish.set_shader_parameter(&"cut", cut)
		_finishes[key] = finish
	return _finishes[key]


static func mount(parent: Node3D, mesh: Mesh, centre: Vector3, surface: Material, casts := true) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	piece.mesh = mesh
	piece.material_override = surface
	piece.position = centre
	if not casts:
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(piece)
	return piece


static func box(parent: Node3D, at: Vector3, size: Vector3, material: Material, casts := true) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return mount(parent, mesh, at, material, casts)


static func disc(parent: Node3D, at: Vector3, r: float, height: float, material: Material, top := 1.0, sides := 36) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = r * top
	mesh.bottom_radius = r
	mesh.height = height
	mesh.radial_segments = sides
	mesh.rings = 1
	return mount(parent, mesh, at, material)


static func bead(parent: Node3D, at: Vector3, radii: Vector3, material: Material, sides := 22) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 2.0
	mesh.radial_segments = sides
	mesh.rings = maxi(5, sides / 2)
	var shape := mount(parent, mesh, at, material)
	shape.scale = radii
	return shape


static func ring(parent: Node3D, at: Vector3, radius: float, thick: float, material: Material, sides := 42) -> MeshInstance3D:
	var mesh := TorusMesh.new()
	mesh.inner_radius = radius - thick
	mesh.outer_radius = radius + thick
	mesh.rings = sides
	mesh.ring_segments = 8
	return mount(parent, mesh, at, material, false)


static func on_rod(parent: Node3D, start: Vector3, end: Vector3, radius: float, material: Material, sides := 10) -> MeshInstance3D:
	var way := end - start
	var rod := disc(parent, (start + end) * 0.5, radius, way.length(), material, 1, sides)
	rod.basis = Basis(Quaternion(Vector3.UP, way.normalized()))
	return rod
