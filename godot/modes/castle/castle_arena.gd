class_name CastleArena
extends Arena
## Crumblecake Castles: two castles made of cake with a chocolate river between them. This is what is solid,
## the ways round and the jelly. CastleMap has the numbers, CastleLook what it looks like, the mode the rules.

const TEAMS: Array[Color] = Look.SIDES
const RIVER_DEEP := -1.75
const THICK := 5.0
const ART: Array[String] = ["castles", "field", "beyond"]

var catapults: Array[CastleCatapult] = []
var walls: Array[CastleWalls] = []
## Indexed by the firing team. Its ram sits on the other side of the river.
var pins: Array[CastlePin] = []
var cannons: Array[CastlePiper] = []
var machines: Array[CastleLauncher] = []
var look: CastleLook
var _nav := RID()
var _region: NavigationRegion3D
var _solid: StaticBody3D
## Who was on a jelly a moment ago, and for how long they are left alone.
var _wobbled := {}


func _init() -> void:
	title = "Crumblecake Castles"
	music = &"music_castle"
	ambience = &"amb_castle"
	kill_height = -4.4


func _ready() -> void:
	_solid = StaticBody3D.new()
	_solid.name = "Solid"
	_solid.collision_layer = Layers.WORLD
	_solid.collision_mask = 0
	add_child(_solid)
	for side in 2:
		_half(side)
		var wall := CastleWalls.new()
		_solid.add_child(wall)
		wall.build(side)
		walls.append(wall)
	for team in 2:
		var pin := CastlePin.new()
		pin.setup(walls[1 - team])
		_solid.add_child(pin)
		pins.append(pin)
		machines.append(pin)
		var cannon := CastlePiper.new()
		cannon.setup(team)
		_solid.add_child(cannon)
		cannons.append(cannon)
		machines.append(cannon)
	for entry: Array in CastleMap.CROSSINGS:
		_box(Vector3((entry[0] + entry[2]) * 0.5, entry[4], (entry[1] + entry[3]) * 0.5), Vector3(entry[2] - entry[0], 0.6, entry[3] - entry[1]))
	_tunnel()
	_find_ways()
	_rim()
	look = CastleLook.new()
	look.name = "Look"
	add_child(look)
	var art := load_art()
	look.setup(art)
	for side in 2:
		walls[side].finish(art, _nav)
		var catapult := CastleCatapult.new()
		catapult.name = "Catapult%d" % side
		catapult.setup(side)
		add_child(catapult)
		catapults.append(catapult)
	_prime(art)


## During the covered entrance, draw the two translucent hazard passes
## on the same kinds of geometry they use later. No damage or flood state
## is changed and nothing from the shelf enters the replay.
func _prime(art: Dictionary) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var shelf := Node3D.new()
	shelf.name = "FirstDraw"
	shelf.position = Vector3.UP * 0.9
	shelf.scale = Vector3.ONE * 0.0001
	var crack := ShaderMaterial.new()
	crack.shader = BattlementLook.CRACKS
	var wafer := CastleLook.show_mesh(art.battlement0_1, CastleLook.shared("sweet"))
	wafer.material_overlay = crack
	wafer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shelf.add_child(wafer)
	var spill := MeshInstance3D.new()
	spill.mesh = look.flood.mesh
	spill.material_override = look.flood.material_override
	spill.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shelf.add_child(spill)
	add_child(shelf)
	get_tree().create_timer(0.20, false).timeout.connect(shelf.queue_free)


## Every mesh of the level by the name it was modelled under.
static func load_art() -> Dictionary:
	var out := {}
	for file in ART:
		var path := "res://modes/castle/meshes/%s.glb" % file
		if not ResourceLoader.exists(path):
			continue
		var scene: Node = (load(path) as PackedScene).instantiate()
		for node: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
			out[String(node.name)] = node.mesh
		scene.free()
	return out


func begin_round() -> void:
	_wobbled.clear()
	for wall in walls:
		wall.reset()
	for machine in machines:
		machine.reset()


# ---- What the match and the bots ask ----------------------------------------------------

func spawn_points() -> Array[Transform3D]:
	var spots: Array[Transform3D] = []
	for spot: Vector3 in CastleMap.HOMES:
		for side in 2:
			spots.append(home(side, spot))
	return spots


func home(side: int, spot: Vector3) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, -CastleMap.way(side) * PI * 0.5), CastleMap.at(side, spot))


func focus() -> AABB:
	return AABB(Vector3(-CastleMap.LONG, 0, -CastleMap.DEEP), Vector3(CastleMap.LONG * 2.0, 5.0, CastleMap.DEEP * 2.0))


## Dropping off a castle wall hurts nobody, so only a hole without a floor is dangerous.
func is_safe(at: Vector3, _ahead := 1.0) -> bool:
	for gap: Vector2 in [Vector2(0.2, 0.2), Vector2(-0.2, 0.2), Vector2(0.2, -0.2), Vector2(-0.2, -0.2)]:
		if CastleMap.floor_at(at.x + gap.x, at.z + gap.y, at.y + 0.7) < at.y - 3.8:
			return false
	return true


func path_step(from: Vector3, to: Vector3) -> Vector3:
	# Halfway across an open link the nearest baked polygon is behind the
	# runner. Keep going to the far lip until both feet are on flat ground.
	for wall in walls:
		if wall.is_open():
			var straight := wall.ramp_step(from, to)
			if straight.is_finite():
				return straight
	if not _nav.is_valid() or NavigationServer3D.map_get_iteration_id(_nav) == 0:
		return to
	var path := NavigationServer3D.map_get_path(_nav, from, to, true)
	for index in range(1, path.size()):
		if Vector2(path[index].x - from.x, path[index].z - from.z).length() > 0.45:
			return path[index]
	return to


## Metres on foot from here to there.
func walk(from: Vector3, to: Vector3) -> float:
	if not _nav.is_valid() or NavigationServer3D.map_get_iteration_id(_nav) == 0:
		return from.distance_to(to)
	var path := NavigationServer3D.map_get_path(_nav, from, to, true)
	var sum := 0.0
	for index in range(1, path.size()):
		sum += path[index].distance_to(path[index - 1])
	return sum


## Where bots can walk, worked out once from the solid blocks.
func _find_ways() -> void:
	var mesh := NavigationMesh.new()
	mesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	mesh.geometry_collision_mask = Layers.WORLD
	mesh.cell_size = 0.25
	mesh.cell_height = 0.2
	mesh.agent_height = 1.6
	mesh.agent_radius = 0.5
	mesh.agent_max_climb = 0.4
	mesh.agent_max_slope = 42.0
	var source := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(mesh, source, _solid)
	NavigationServer3D.bake_from_source_geometry_data(mesh, source)
	_nav = NavigationServer3D.map_create()
	NavigationServer3D.map_set_cell_size(_nav, mesh.cell_size)
	NavigationServer3D.map_set_cell_height(_nav, mesh.cell_height)
	NavigationServer3D.map_set_active(_nav, true)
	_region = NavigationRegion3D.new()
	_region.navigation_mesh = mesh
	add_child(_region)
	_region.set_navigation_map(_nav)
	# Whoever steps on the jelly comes down in the yard behind it.
	for side in 2:
		var link := NavigationLink3D.new()
		link.bidirectional = false
		link.start_position = jelly(side)
		link.end_position = CastleMap.at(side, CastleMap.JELLY_TO)
		link.travel_cost = 0.6
		add_child(link)
		link.set_navigation_map(_nav)


func _exit_tree() -> void:
	if _nav.is_valid():
		NavigationServer3D.free_rid(_nav)
		_nav = RID()


# ---- Jelly ------------------------------------------------------------------------------

func jelly(side: int) -> Vector3:
	return CastleMap.at(side, CastleMap.JELLY)


func _physics_process(delta: float) -> void:
	_carry_along(delta)
	for one: Variant in _wobbled.keys():
		if not is_instance_valid(one):
			_wobbled.erase(one)
			continue
		_wobbled[one] -= delta
		if _wobbled[one] <= 0.0:
			_wobbled.erase(one)
	for fighter: Fighter in Fighter.all:
		if _wobbled.has(fighter) or fighter.state == Fighter.State.OUT:
			continue
		for side in 2:
			if _is_on(fighter.center() if fighter.is_limp() else fighter.global_position, side, 0.75 if fighter.is_limp() else 0.3):
				_bounce(fighter, side)
	for thing: RigidBody3D in get_tree().get_nodes_in_group(&"shared") + get_tree().get_nodes_in_group(&"castle_pumpkins") + get_tree().get_nodes_in_group(&"floats"):
		if not _wobbled.has(thing) and Grip._who_holds(thing) == null and not thing.freeze:
			for side in 2:
				if _is_on(thing.global_position, side, 1.1):
					_wobbled[thing] = 0.8
					thing.linear_velocity = _toss(thing.global_position, side)[0]
					_wobble(side)


## What floats rides the river, as far as the next crossing.
func _carry_along(delta: float) -> void:
	for thing: RigidBody3D in get_tree().get_nodes_in_group(&"floats"):
		if not thing.freeze and absf(thing.global_position.x) < CastleMap.BANK and thing.global_position.z < CastleMap.DEEP:
			TideSea.bob(thing, look.flood.level(thing.global_position.z), Vector3(0, 0, 5.0), delta)


func _is_on(at: Vector3, side: int, high: float) -> bool:
	var gap := at - jelly(side)
	return Vector2(gap.x, gap.z).length() < CastleMap.JELLY_WIDE and gap.y < high and gap.y > -0.4


## Speed that carries over the wall and down in the yard, and the seconds it takes.
func _toss(from: Vector3, side: int) -> Array:
	var gap := CastleMap.at(side, CastleMap.JELLY_TO) - from
	var up := sqrt(2.0 * Tuning.GRAVITY * (gap.y + 1.7))
	var seconds := (up + sqrt(up * up - 2.0 * Tuning.GRAVITY * gap.y)) / Tuning.GRAVITY
	return [Vector3(gap.x / seconds, up, gap.z / seconds), seconds]


func _bounce(fighter: Fighter, side: int) -> void:
	if not fighter.is_limp() and not fighter.is_grounded() and fighter.velocity().y > 1.0:
		return
	_wobbled[fighter] = 0.9
	if fighter.team != side:
		Bus.dared.emit(fighter, &"castle_jelly")
	var toss := _toss(fighter.center() if fighter.is_limp() else fighter.global_position, side)
	if fighter.is_limp():
		fighter.push((toss[0] - fighter.velocity()) * 120.0)
	else:
		fighter.driver.leave_ground()
		fighter.driver.flow = toss[0]
		fighter.glide = float(toss[1]) * 0.8
	_wobble(side)


func _wobble(side: int) -> void:
	look.wobble(side)
	Bus.mode_moment.emit(&"jelly", jelly(side), 0.7)


# ---- Solid things -----------------------------------------------------------------------

func _half(side: int) -> void:
	for entry: Array in CastleMap.FLOORS:
		_box(CastleMap.at(side, Vector3((entry[0] + entry[2]) * 0.5, entry[4], (entry[1] + entry[3]) * 0.5)), Vector3(entry[2] - entry[0], THICK if entry[4] <= 0.0 else THICK + CastleMap.HIGH, entry[3] - entry[1]))
	for entry: Array in CastleMap.RAMPS:
		_slope(side, entry)
	for entry: Array in CastleMap.BLOCKS:
		var size: Vector3 = entry[1]
		_box(CastleMap.at(side, entry[0]) + Vector3.UP * size.y, size)
	for entry: Array in CastleMap.TOWERS:
		var shape := CylinderShape3D.new()
		shape.radius = entry[1]
		shape.height = float(entry[2]) - (entry[0] as Vector3).y
		var foot := CastleMap.at(side, entry[0])
		_add_shape(shape, Transform3D(Basis.IDENTITY, foot + Vector3.UP * shape.height * 0.5))
	# The back of the throne.
	_box(CastleMap.at(side, CastleMap.THRONE + Vector3(1.25, 1.8, 0)), Vector3(0.4, 1.8, 1.7))


func _box(top: Vector3, size: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	_add_shape(shape, Transform3D(Basis.IDENTITY, top - Vector3.UP * size.y * 0.5))


func _slope(side: int, entry: Array) -> void:
	var way := CastleMap.way(side)
	var points := PackedVector3Array()
	var low := minf(entry[4], entry[5]) - (0.6 if entry[4] < 0.0 else 0.4)
	for z: float in [entry[1], entry[3]]:
		for end in 2:
			points.append(Vector3(entry[0 if end == 0 else 2] * way, entry[4 + end], z))
			points.append(Vector3(entry[0 if end == 0 else 2] * way, low, z))
	var shape := ConvexPolygonShape3D.new()
	shape.points = points
	_add_shape(shape, Transform3D.IDENTITY)


func _add_shape(shape: Shape3D, at: Transform3D) -> void:
	var holder := CollisionShape3D.new()
	holder.shape = shape
	holder.transform = at
	_solid.add_child(holder)


## The way across at the back has a roof: nothing from a catapult gets in there.
func _tunnel() -> void:
	var z := CastleMap.TUNNEL_Z
	_box(Vector3(0, 2.45, z.x + 1.4), Vector3(8.1, 0.3, 3.6))
	_box(Vector3(0, 2.2, z.x - 0.1), Vector3(8.1, 2.2, 0.3))
	for x: float in [-3.85, 3.85]:
		_box(Vector3(x, 2.2, z.y + 0.1), Vector3(0.3, 2.2, 0.3))


## A low edging where the land ends at the back and the sides, so nobody strolls off behind a castle.
func _rim() -> void:
	for side in 2:
		_box(CastleMap.at(side, Vector3((CastleMap.BANK + CastleMap.LONG) * 0.5, 0.42, -CastleMap.DEEP - 0.1)), Vector3(CastleMap.LONG - CastleMap.BANK, 0.6, 0.4))
		_box(CastleMap.at(side, Vector3(CastleMap.LONG + 0.1, 0.42, (CastleMap.YARD + CastleMap.DEEP) * 0.5)), Vector3(0.4, 0.6, CastleMap.DEEP - CastleMap.YARD))
