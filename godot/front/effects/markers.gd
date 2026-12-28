class_name Markers
extends Node3D
## Makes sure a person can always find their animal: a ring on the floor and, when scenery is in
## the way, a coloured silhouette.

var game: Match
const Foreground = preload("res://front/camera/foreground.gd")

var _rings: Dictionary[Fighter, MeshInstance3D] = {}
var _shades: Dictionary[Fighter, ShaderMaterial] = {}
var _covered: Dictionary[Fighter, float] = {}
var _on: Dictionary[Fighter, bool] = {}
var _wide: Camera3D
var _room := preload("res://front/camera/lens_room.gd").new()


func _init() -> void:
	# Read the actual eyes after SplitView has finished sliding them.
	process_priority = 58
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func follow(match_node: Match) -> void:
	game = match_node
	if not game.mode.marks_sides and game.fighters.any(func(fighter: Fighter) -> bool: return fighter.team >= 0):
		var marks := TeamMarks.new()
		marks.looks = true
		add_child(marks)
		marks.follow(game)
	for fighter in game.fighters:
		if fighter.is_bot:
			continue
		var ring := MeshInstance3D.new()
		var plane := PlaneMesh.new()
		plane.size = Vector2(1.9, 1.9)
		ring.mesh = plane
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var material := ShaderMaterial.new()
		material.shader = load("res://front/effects/ground_ring.gdshader")
		material.set_shader_parameter(&"tint", Look.of(fighter))
		ring.material_override = material
		add_child(ring)
		_rings[fighter] = ring
		var shade := ShaderMaterial.new()
		shade.shader = load("res://front/effects/silhouette.gdshader")
		shade.set_shader_parameter(&"tint", Look.of(fighter))
		shade.render_priority = 3
		_shades[fighter] = shade


func _process(delta: float) -> void:
	if game == null:
		return
	var view := get_viewport().get_camera_3d()
	var space := get_world_3d().direct_space_state
	var closing := game.mode != null and game.mode.closing
	var live := is_visible_in_tree() and not game.entrance.is_sweeping() and not closing
	var pair := live and game.mode is Expedition and Pane.now.is_empty() and view is FightCamera and not view is FollowCamera
	if _wide and (view != _wide or not pair):
		Foreground.shared(_wide,false)
		_wide = null
	if pair:
		_wide = view
		Foreground.shared(view,true)
	var eyes: Dictionary[int, Camera3D] = {}
	for fighter: Fighter in _rings:
		var ring := _rings[fighter]
		var there := not closing and not fighter.is_bot and not game.fallen.has(fighter) and game.phase != Match.Phase.IDLE
		var feet := fighter.center()
		var down := space.intersect_ray(PhysicsRayQueryParameters3D.create(feet, feet + Vector3.DOWN * 12.0, 1)) if there else {}
		ring.visible = not down.is_empty()
		if ring.visible:
			var high := maxf(0.0, feet.y - down.position.y - 1.0)
			var normal: Vector3 = down.normal
			var forward := Vector3(sin(fighter.facing), 0, cos(fighter.facing))
			forward = (forward - normal * forward.dot(normal)).normalized()
			ring.global_transform = Transform3D(Basis(normal.cross(forward), normal, forward).scaled(Vector3.ONE * (1.0 + high * 0.1)), down.position + normal * 0.03)
			var material: ShaderMaterial = ring.material_override
			var early := game.phase == Match.Phase.COUNT or game.phase == Match.Phase.INTRO
			material.set_shader_parameter(&"bounce", 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.011) if early else 0.0)
			material.set_shader_parameter(&"strength", 0.35 if fighter.is_limp() else 0.95)
		var pane := Pane.of_seat(fighter.seat)
		var eye := pane.camera if pane else view
		var personal: bool = game.eyes.has(fighter.seat) and pane != null or view is FollowCamera and view.whom == fighter
		if (personal or pair) and there and live:
			if not pair:
				Foreground.mark(eye, fighter.seat)
				eyes[fighter.seat] = eye
			var above := clampf(feet.y - down.position.y + 0.08, 0.12, 1.1) if ring.visible else 0.85
			Foreground.show(eye, fighter.seat, feet + Vector3.UP * 0.17, above)
		else:
			Foreground.hide(fighter.seat)
		_shade(fighter, there and _covered_in_a_view(fighter, view, space), delta)
	_room.clear(game.fighters, eyes)


func _exit_tree() -> void:
	if is_instance_valid(_wide):
		Foreground.shared(_wide,false)
	for seat in 2:
		Foreground.hide(seat)


## A teammate can be behind a tower in the other view only. The depth test
## in the overlay decides which pixels actually need a silhouette.
func _covered_in_a_view(fighter: Fighter, view: Camera3D, space: PhysicsDirectSpaceState3D) -> bool:
	if Pane.now.is_empty():
		return view != null and _is_covered(fighter, view, space)
	for pane in Pane.now:
		if pane.can_see(fighter.center()) and _is_covered(fighter, pane.camera, space):
			return true
	return false


func _is_covered(fighter: Fighter, view: Camera3D, space: PhysicsDirectSpaceState3D) -> bool:
	# Chest and head both have to be behind something before it counts.
	for at: Vector3 in [fighter.center(), fighter.center() + Vector3.UP * 0.45]:
		var to := view.global_position + (at - view.global_position) * 0.96
		if space.intersect_ray(PhysicsRayQueryParameters3D.create(view.global_position, to, 1)).is_empty():
			return false
	return true


func _shade(fighter: Fighter, covered: bool, delta: float) -> void:
	# Drawn from the start, too faint to see, so that the first time it matters costs nothing.
	var least := 0.012 if game.round_number == 1 and game.phase < Match.Phase.FIGHT else 0.0
	var amount := move_toward(_covered.get(fighter, 0.0), 1.0 if covered else 0.0, Tempo.real(delta) * 6.0)
	amount = maxf(amount, least)
	# A replay has a camera of its own, and the bodies are not where the skins are.
	if not is_visible_in_tree():
		amount = 0.0
	_covered[fighter] = amount
	_shades[fighter].set_shader_parameter(&"strength", amount)
	var on := amount > 0.01
	if on != _on.get(fighter, false):
		_on[fighter] = on
		for mesh in Anatomy.meshes(fighter):
			mesh.material_overlay = _shades[fighter] if on else null
