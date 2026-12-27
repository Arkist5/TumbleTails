class_name TeamMarks
extends Node3D
## Says which side everybody is on at a glance: a felt disc under the feet and a scarf in the side's colour.

const SCARF := preload("res://modes/ball/scarf.gd")

var game: Match
## Height of the floor under a place, for arenas that are not the ball park.
var ground := Callable()
## Looks for the floor itself, for all the places that are not flat.
var looks := false
var _discs: Dictionary[Fighter, MeshInstance3D] = {}


func _init() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	top_level = true


func follow(match_node: Match) -> void:
	game = match_node
	var plane := PlaneMesh.new()
	plane.size = Vector2(1.72, 1.72)
	var paint: Material = ParkLook.shared("badge")
	if looks:
		# Under the ring a person has.
		paint = paint.duplicate()
		paint.render_priority = -1
	for fighter in game.fighters:
		var disc := MeshInstance3D.new()
		disc.mesh = plane
		disc.material_override = paint
		disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		disc.set_instance_shader_parameter(&"tint", ParkLook.TEAMS[fighter.team])
		add_child(disc)
		_discs[fighter] = disc
		fighter.skin.bare_neck(true)
		fighter.skin.skeleton.add_child(SCARF.new(ParkLook.TEAMS[fighter.team], fighter.animal))


func _process(_delta: float) -> void:
	for fighter: Fighter in _discs:
		var disc := _discs[fighter]
		disc.visible = is_instance_valid(fighter) and not game.fallen.has(fighter) and fighter.state != Fighter.State.OUT
		if not disc.visible:
			continue
		var at := fighter.center()
		if looks:
			_lay(fighter, disc, at)
			continue
		var floor_at := 0.022 if ParkMap.room(at) > -0.4 or ParkMap.in_goal(at) else -99.0
		if ground.is_valid():
			floor_at = 0.022 + float(ground.call(at))
		var high := maxf(0.0, at.y - floor_at - 1.0) if floor_at > -50.0 else 0.0
		disc.global_position = Vector3(at.x, floor_at + 0.001 * fighter.seat, at.z)
		disc.scale = Vector3.ONE * (1.0 + high * 0.08)
		disc.set_instance_shader_parameter(&"strength", 0.55 if fighter.is_limp() else 0.95)


func _lay(fighter: Fighter, disc: MeshInstance3D, at: Vector3) -> void:
	var down := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at, at + Vector3.DOWN * 12.0, 1))
	disc.visible = not down.is_empty()
	if not disc.visible:
		return
	var normal: Vector3 = down.normal
	var ahead := Vector3.BACK if absf(normal.z) < 0.9 else Vector3.RIGHT
	ahead = (ahead - normal * ahead.dot(normal)).normalized()
	var high := maxf(0.0, at.y - down.position.y - 1.0)
	disc.global_transform = Transform3D(Basis(normal.cross(ahead), normal, ahead).scaled(Vector3.ONE * (1.0 + high * 0.08)), down.position + normal * (0.022 + 0.001 * fighter.seat))
	disc.set_instance_shader_parameter(&"strength", 0.55 if fighter.is_limp() else 0.95)
