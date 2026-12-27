class_name BossArena
extends Arena
## Grumblegear's Toybox: a round-cornered table in a dark attic, the toybox he guards along the back.

const ART := "res://modes/boss/meshes/toybox.glb"

## Never turns: he moves, the picture stays.
var camera_yaw := 0.0
var map: BossMap
var look: BossLook
var boss: Boss
var props: Array[BossProp] = []
var mice: Array[BossMouse] = []
var running := false
## How far the toybox stands open, 0..1, and what it is on its way to.
var lid := BossSpring.new(0.0, 2.6, 0.32)
var _lid: Node3D
var _view: AABB


func _ready() -> void:
	title = "Grumblegear's Toybox"
	kill_height = -7.0
	music = &"music_boss"
	ambience = &"amb_night"
	map = BossMap.new()
	look = BossLook.new()
	look.name = "Look"
	look.add_to_group(&"quality")
	add_child(look)
	look.setup(self)
	_build()
	boss = Boss.new()
	add_child(boss)
	boss.setup(self)
	_view = AABB(Vector3(-9.4, 0, -7.0), Vector3(18.8, 4.6, 13.2))
	reset()


func _build() -> void:
	var art := {}
	var scene: Node = (load(ART) as PackedScene).instantiate()
	for node: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		art[String(node.name)] = node.mesh
	scene.free()
	var paint := ShaderMaterial.new()
	paint.shader = load("res://modes/boss/shaders/toy.gdshader")
	paint.set_shader_parameter(&"grain_map", load("res://arena/textures/stone.png"))
	paint.set_shader_parameter(&"strands", load("res://animals/fur/strands.png"))
	var ground := StaticBody3D.new()
	ground.name = "Table"
	ground.collision_layer = Layers.WORLD
	ground.collision_mask = 0
	add_child(ground)
	var poly := RuinsMap.points(map.data.chunks[0].poly)
	_solid(ground, RuinsStone.prism(poly, Vector3.ZERO, func(_p: Vector2) -> float: return 0.0, -1.2))
	for block: Dictionary in map.data.blocks:
		_solid(ground, RuinsStone.prism(RuinsMap.block_poly(block), Vector3.ZERO, func(_p: Vector2) -> float: return block.size[1], -0.1))
	var chest := BoxShape3D.new()
	var box: Dictionary = map.data.box
	chest.size = Vector3(box.x * 2.0, 9.0, box.z0 - box.z1)
	var holder := CollisionShape3D.new()
	holder.shape = chest
	holder.position = Vector3(0, 4.0, (box.z0 + box.z1) * 0.5)
	ground.add_child(holder)
	for key: String in ["table", "paint", "cover", "chest", "lid"]:
		var mesh := MeshInstance3D.new()
		mesh.name = key.capitalize()
		mesh.mesh = art[key]
		mesh.material_override = paint
		if key == "paint":
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mesh)
		if key == "lid":
			_lid = mesh
			mesh.position = Vector3(0, float(box.top) + 0.06, float(box.z1) - 0.02)
	look.dress(art, paint)
	BossProp.add_kinds()
	var none: Array[Mesh] = []
	for entry: Dictionary in map.data.props:
		var prop := BossProp.new()
		var skin := MeshInstance3D.new()
		skin.mesh = art[entry.kind]
		skin.material_override = paint
		prop.arena = self
		prop.name = "%s%d" % [String(entry.kind).capitalize(), props.size()]
		prop.setup(entry.kind, Transform3D(Basis(Vector3.UP, entry.at[0]), Vector3(entry.at[0], entry.at[1] + 0.02, entry.at[2])), _prop_shapes(entry.kind), skin, none, paint)
		add_child(prop)
		props.append(prop)
	art.clear()
	scene = (load(BossRig.ART) as PackedScene).instantiate()
	for node: MeshInstance3D in scene.find_children("mouse*", "MeshInstance3D", true, false):
		art[String(node.name)] = node.mesh
	scene.free()
	for i in 5:
		var mouse := BossMouse.new()
		mouse.name = "Mouse%d" % i
		mice.append(mouse)
		mouse.set_meta(&"art", [art.mouse, art.mouse_key, paint])


static func _solid(on: StaticBody3D, shape: Shape3D) -> void:
	var holder := CollisionShape3D.new()
	holder.shape = shape
	on.add_child(holder)


static func _prop_shapes(kind: String) -> Array:
	match kind:
		"alpha":
			var cube := BoxShape3D.new()
			cube.size = Vector3.ONE * 0.66
			return [[cube, Transform3D.IDENTITY]]
		"marble":
			var ball := SphereShape3D.new()
			ball.radius = 0.42
			return [[ball, Transform3D.IDENTITY]]
	var can := CylinderShape3D.new()
	can.radius = 0.36
	can.height = 0.7
	return [[can, Transform3D(Basis.IDENTITY, Vector3(0, 0.35, 0))]]


func spawn_points() -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for p: Array in map.data.spawns:
		out.append(Transform3D(Basis(Vector3.UP, atan2(-float(p[0]) * 0.4, -4.0 - float(p[2]))), Vector3(p[0], p[1], p[2])))
	return out


func focus() -> AABB:
	return _view


func begin_round() -> void:
	reset()
	running = true
	boss.enter()


func end_round() -> void:
	running = false


func reset() -> void:
	running = false
	map.reset()
	look.reset()
	lid.put(0.0)
	lid.quick = 2.6
	for prop in props:
		prop.reset()
	for mouse in mice:
		if mouse.boss:
			mouse.leave()
	boss.reset()


func is_safe(at: Vector3, ahead := 1.0) -> bool:
	return map.is_floor(at, ahead) and not boss.threatens(at, ahead)


func path_step(from: Vector3, to: Vector3) -> Vector3:
	return boss.round_him(from, map.path_step(from, to))


func _physics_process(delta: float) -> void:
	boss.advance(delta)
	lid.step(delta)
	if lid.at < 0.0:
		lid.at = 0.0
		lid.speed = absf(lid.speed) * 0.3
	_lid.rotation.x = -float(lid.at) * 1.7


func _process(_delta: float) -> void:
	# Each pane sees a different side of him, even while the split is sliding open.
	boss.rig.see_through(boss.crowd())
