extends Arena
## A stand-in arena made of boxes: a deck, a terrace with stairs, and an island across a gap.
## It has a swinging "bell" and edges that crumble, so every listener has something to hear.

const DECK := AABB(Vector3(-9, -1, -5), Vector3(18, 1, 11))
const TERRACE := AABB(Vector3(-9, -1, -9), Vector3(8, 2.8, 4))
const ISLAND := AABB(Vector3(10.4, -1, -3), Vector3(5, 1.5, 6))
const STEPS := 6
const BELL_EVERY := 13.0
const BELL_WARN := 1.8
const CRUMBLE_AT := 45.0
const LANE := 1.6

var _boxes: Array[AABB] = []
var _bodies: Array[StaticBody3D] = []
var _time := 0.0
var _live := false
var _bell_in := BELL_EVERY
var _warned := false
var _bell: Node3D
var _crumbled := 0


func _init() -> void:
	title = "Practice Blocks"
	music = &"music_ruins"
	ambience = &"amb_forest"
	kill_height = -9.0


func _ready() -> void:
	# The two end strips of the deck are their own boxes so they can fall away.
	_box(AABB(Vector3(-7, -1, -5), Vector3(14, 1, 11)), Color("b9c4a0"))
	_box(AABB(Vector3(-9, -1, -5), Vector3(2, 1, 11)), Color("a5b489"))
	_box(AABB(Vector3(7, -1, -5), Vector3(2, 1, 11)), Color("a5b489"))
	_box(TERRACE, Color("cfc3a4"))
	_box(ISLAND, Color("d6b48c"))
	for step in STEPS:
		_box(AABB(Vector3(-1 + step * 0.6, -1, -9), Vector3(0.6, 2.8 - 0.3 * (step + 1), 4)), Color("c4b798"))
	_box(AABB(Vector3(-1 + STEPS * 0.6, -1, -9), Vector3(4, 1, 4)), Color("b9c4a0"))
	_scenery()


func spawn_points() -> Array[Transform3D]:
	var spots: Array[Transform3D] = []
	for at: Vector3 in [Vector3(-4, 0, 3), Vector3(4, 0, 3), Vector3(-6, 0, -1), Vector3(6, 0, -1), Vector3(0, 0, -3), Vector3(0, 0, 4.6), Vector3(-6, 1.8, -7), Vector3(12.6, 0.5, 0)]:
		var facing := atan2(-at.x, 0.5 - at.z)
		spots.append(Transform3D(Basis(Vector3.UP, facing), at))
	return spots


func focus() -> AABB:
	return AABB(Vector3(-9, 0, -9), Vector3(24, 4, 15))


func begin_round() -> void:
	_time = 0.0
	_live = true
	_bell_in = BELL_EVERY
	_warned = false
	_crumbled = 0
	for index in _bodies.size():
		_bodies[index].process_mode = Node.PROCESS_MODE_INHERIT
		_bodies[index].show()


func end_round() -> void:
	_live = false


func is_safe(at: Vector3, ahead := 1.0) -> bool:
	if _bell_in < ahead and absf(at.x) < LANE:
		return false
	for index in _boxes.size():
		var box := _boxes[index]
		if not _bodies[index].visible or index in [1, 2] and _live and _time + ahead > CRUMBLE_AT:
			continue
		if box.grow(-0.15).has_point(Vector3(at.x, box.position.y + 0.5, at.z)) and at.y > box.end.y - 1.0:
			return true
	return false


func path_step(from: Vector3, to: Vector3) -> Vector3:
	var on_terrace := from.y > 1.2 and from.x < 0.0
	var to_terrace := to.y > 1.2 and to.x < 0.0
	if on_terrace == to_terrace:
		return to
	var foot := Vector3(3.4, 0, -7)
	var head := Vector3(-2, 1.8, -7)
	# Round the corner of the stairs, not through their side.
	if to_terrace and from.z > -5.4 and from.x < 3.4 and from.y < 0.3:
		return Vector3(4.4, 0, -4.4)
	if to_terrace:
		return head if from.z < -5.2 and from.x < 4.0 else foot
	return foot if from.x < 2.6 else to


func _physics_process(delta: float) -> void:
	if _bell:
		var since := BELL_EVERY - _bell_in
		_bell.visible = _bell_in < BELL_WARN or since < 3.0 and _time > BELL_EVERY
		_bell.rotation.x = cos(since * 2.4) * exp(-since * 0.6) if since < 3.0 else 1.2
	if not _live:
		return
	_time += delta
	_bell_in -= delta
	if _bell_in < BELL_WARN and not _warned:
		_warned = true
		Bus.arena_warning.emit(&"bell", "The bell is coming!")
	if _bell_in <= 0.0:
		_bell_in = BELL_EVERY
		_warned = false
		_swing()
	if _crumbled == 0 and _time > CRUMBLE_AT - 4.0:
		_crumbled = 1
		Bus.arena_warning.emit(&"crumble", "The ends are cracking!")
		Bus.arena_moment.emit(&"crack", Vector3(8, 0, 0), 0.6)
	if _crumbled == 1 and _time > CRUMBLE_AT:
		_crumbled = 2
		for index in [1, 2]:
			_bodies[index].process_mode = Node.PROCESS_MODE_DISABLED
			_bodies[index].hide()
			Bus.arena_moment.emit(&"crumble", _boxes[index].get_center(), 1.0)


func _swing() -> void:
	Bus.arena_moment.emit(&"bell", Vector3(0, 1, 0), 1.0)
	for node in get_parent().get_children():
		var fighter := node as Fighter
		if fighter and absf(fighter.center().x) < LANE and fighter.center().y < 2.0 and fighter.center().z > -4.0:
			fighter.take_hit(null, &"bell", 13.0, fighter.center(), Vector3(0, 0.3, 1))


func _box(box: AABB, colour: Color) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = box.size
	var mesh := MeshInstance3D.new()
	mesh.mesh = BoxMesh.new()
	mesh.mesh.size = box.size
	var material := StandardMaterial3D.new()
	material.albedo_color = colour
	material.roughness = 0.95
	mesh.material_override = material
	body.add_child(shape)
	body.add_child(mesh)
	body.position = box.get_center()
	add_child(body)
	_boxes.append(box)
	_bodies.append(body)


func _scenery() -> void:
	var environment := WorldEnvironment.new()
	var sky := Environment.new()
	sky.background_mode = Environment.BG_COLOR
	sky.background_color = Color("8fc9e8")
	sky.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.ambient_light_color = Color("cfe3ff")
	sky.ambient_light_energy = 0.55
	sky.tonemap_mode = Environment.TONE_MAPPER_AGX
	sky.ssao_enabled = true
	environment.environment = sky
	add_child(environment)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.95, 0.6, 0)
	sun.light_color = Color("ffe6bd")
	sun.light_energy = 1.7
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 60.0
	add_child(sun)
	_bell = Node3D.new()
	_bell.position = Vector3(0, 8, -1)
	var clapper := MeshInstance3D.new()
	clapper.mesh = CylinderMesh.new()
	clapper.mesh.top_radius = 0.3
	clapper.mesh.bottom_radius = 0.7
	clapper.mesh.height = 1.2
	clapper.position.y = -6.0
	var bronze := StandardMaterial3D.new()
	bronze.albedo_color = Color("b0783a")
	bronze.metallic = 0.8
	bronze.roughness = 0.35
	clapper.material_override = bronze
	_bell.add_child(clapper)
	add_child(_bell)
