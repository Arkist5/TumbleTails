class_name CastleCatapultLook
extends Node3D
## A siege engine out of a fairy tale: biscuit wood, a baking spoon for an arm, a chocolate egg for a weight.
## Shows what CastleCatapult knows: ready, letting fly, winding up again, and where it is aimed.

const PIVOT := Vector3(-1.5, 1.42, 0)
const HOOK := Vector3(-0.72, 0.68, 0)
const KNOT := Vector3(0.47, -0.56, 0)
const WINCH := Vector3(-2.05, 0.80, 0)
const OVER := 1.75
const WHEEL := 0.42
## Clicks of the ratchet on the way back.
const CLICKS := 9.0
const DOTS := 18

var catapult: CastleCatapult
# Built for the right half, throwing toward -x; turned round for the left.
var _frame: MeshInstance3D
var _arm: MeshInstance3D
var _egg: MeshInstance3D
var _drum: MeshInstance3D
var _rope: MeshInstance3D
var _lever: MeshInstance3D
var _pad: MeshInstance3D
var _wheels: Array[MeshInstance3D] = []
var _ring := MeshInstance3D.new()
var _dots := MultiMeshInstance3D.new()
var _kick := CastleKingArt.Spring.new(70.0, 7.5)
var _nose := CastleKingArt.Spring.new(150.0, 7.0)
var _swinging := CastleKingArt.Spring.new(34.0, 2.2)
var _stick := CastleKingArt.Spring.new(120.0, 13.0)
var _tip := CastleKingArt.Spring.new(120.0, 13.0)
var _was := 0.0
var _aim := Vector3.INF
var _clock := 0.0


func setup(of: CastleCatapult) -> void:
	catapult = of
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var side := catapult.side
	var back := CastleMap.way(side)
	_frame = CastleKingArt.part("Frame", self)
	_frame.rotation.y = 0.0 if back > 0.0 else PI
	_drum = CastleKingArt.part("Drum", _frame)
	_rope = CastleKingArt.part("Rope", _frame)
	_arm = CastleKingArt.part("Arm_%d" % side, _frame)
	_egg = CastleKingArt.part("Egg%d" % side, _frame)
	for spot: Vector2 in [Vector2(-2.1, 1.2), Vector2(0.7, 1.2), Vector2(-2.1, -1.2), Vector2(0.7, -1.2)]:
		var wheel := CastleKingArt.part("Wheel%d" % side, _frame)
		wheel.position = Vector3(spot.x, WHEEL, spot.y)
		_wheels.append(wheel)
	_pad = CastleKingArt.part("Pad%d" % side, self)
	_pad.position = catapult.mat() - catapult.global_position
	var post := CastleKingArt.part("Post", self)
	post.position = _pad.position + Vector3(-back * 1.03, 0, 0)
	_lever = CastleKingArt.part("Lever", post)
	_build_aim()
	catapult.fired.connect(_on_fired)
	_pose(0.0)


## Bold on purpose: both have to be read from the other end of the map.
func _build_aim() -> void:
	var torus := TorusMesh.new()
	torus.inner_radius = 1.0
	torus.outer_radius = 1.42
	_ring.mesh = torus
	_ring.top_level = true
	_ring.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_ring.material_override = _glow()
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring)
	var disc := CylinderMesh.new()
	disc.top_radius = 1.05
	disc.bottom_radius = 1.05
	disc.height = 0.04
	var film := _glow()
	film.albedo_color = Color(CastleArena.TEAMS[catapult.side], 0.5)
	film.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_on_ring(disc, film, Vector3.ZERO)
	var cream := _glow()
	cream.albedo_color = Color("fffaf0")
	var middle := SphereMesh.new()
	middle.radius = 0.2
	middle.height = 0.4
	middle.radial_segments = 20
	middle.rings = 8
	_on_ring(middle, cream, Vector3.ZERO)
	# Four sugar pearls run round it.
	var pearl := SphereMesh.new()
	pearl.radius = 0.15
	pearl.height = 0.3
	pearl.radial_segments = 14
	pearl.rings = 7
	for index in 4:
		_on_ring(pearl, cream, Vector3(sin(index * TAU / 4.0), 0.1, cos(index * TAU / 4.0)) * 1.21)
	_dots.top_level = true
	_dots.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_dots.multimesh = MultiMesh.new()
	_dots.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	var dot := SphereMesh.new()
	dot.radius = 0.15
	dot.height = 0.3
	dot.radial_segments = 10
	dot.rings = 5
	_dots.multimesh.mesh = dot
	_dots.multimesh.instance_count = DOTS
	_dots.material_override = _glow()
	_dots.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_dots)


func _on_ring(mesh: Mesh, look: Material, at: Vector3) -> void:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = look
	node.position = at
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.add_child(node)


func _glow() -> StandardMaterial3D:
	var look := StandardMaterial3D.new()
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.albedo_color = CastleArena.TEAMS[catapult.side].lerp(Color.WHITE, 0.12)
	return look


func _on_fired(_from: CastleCatapult, _who: Fighter, _things: int) -> void:
	_kick.speed += 2.6
	_nose.speed += 1.5
	_swinging.speed -= 7.0
	if ToyFx.here == null:
		return
	# Icing sugar out of the spoon and from under the wheels.
	var way := Vector3(-CastleMap.way(catapult.side) * 3.0, 4.5, 0)
	var at := catapult.spoon()
	ToyFx.cream(at + Vector3.UP * 0.4, way, 16)
	ToyFx.here.bursts.spray(Bursts.Kind.PUFF, ToyFx.CREAM, 12, at + Vector3.UP * 0.15, Vector3.ZERO, 3.4, 1.0, 0.75, {size = 0.34, drag = 3.2, growth = 2.0})
	ToyFx.here.bursts.one(Bursts.Kind.RING, Color("fffaf0"), at + Vector3.UP * 0.2, Vector3.ZERO, 0.32, {size = 0.5, growth = 3.4})


## 0 lying ready, 1 swung right over.
func _pose(amount: float) -> void:
	var angle := amount * OVER
	var turned := Basis(Vector3.BACK, angle)
	_arm.transform = Transform3D(turned, PIVOT)
	_egg.position = PIVOT + turned * HOOK
	var knot := PIVOT + turned * KNOT
	var gap := knot - WINCH
	_rope.transform = Transform3D(Basis(Quaternion(Vector3.UP, gap.normalized())).scaled_local(Vector3(1, gap.length(), 1)), WINCH)
	_drum.rotation.z = -angle * 5.0


func _process(delta: float) -> void:
	_clock += delta
	var since := catapult._swing
	var swing := CastleCatapult.SWING
	var reload := CastleCatapult.RELOAD
	var up := smoothstep(0.0, swing * 0.35, since)
	var down := smoothstep(swing, reload * 0.9, since)
	# Back down click by click: a pull, and it holds.
	if down > 0.0 and down < 1.0:
		var step := down * CLICKS
		down = (floorf(step) + smoothstep(0.15, 0.75, fposmod(step, 1.0))) / CLICKS
	var over := up * (1.0 - down)
	if since > swing * 0.35 and since < swing + 0.35:
		var after := since - swing * 0.35
		over += 0.09 * sin(after * 38.0) * exp(-after * 9.0)
	_pose(over)
	var winding := down > 0.0 and down < 1.0
	# The weight hangs on its rope and lags behind the arm.
	_swinging.speed += (over - _was) * -5.0
	_was = over
	_egg.rotation.z = clampf(_swinging.step(0.0, delta), -1.1, 1.1) + 0.02 * sin(_clock * 1.6)
	# Rolls back from its own throw, nose up, and creeps home.
	var roll := _kick.step(0.0, delta)
	var creak := 0.012 * sin(_clock * 46.0) if winding else 0.0
	_frame.position = _frame.basis.orthonormalized() * Vector3(roll, 0, 0)
	_frame.rotation.z = clampf(_nose.step(0.0, delta), -0.12, 0.12) + creak * 0.5
	for index in _wheels.size():
		_wheels[index].basis = Basis(Vector3.BACK, -roll / WHEEL) * Basis(Vector3.UP, 0.0 if index < 2 else PI)
	_show_aim(delta)


func _show_aim(delta: float) -> void:
	var shown := catapult.is_busy()
	# The lever leans the way the ring runs.
	var run := Vector3.ZERO
	if shown and _aim != Vector3.INF:
		run = (catapult.aim - _aim) / maxf(delta, 0.004)
	_aim = catapult.aim if shown else Vector3.INF
	_lever.rotation = Vector3(_tip.step(clampf(run.z * 0.035, -0.5, 0.5), delta), 0, _stick.step(clampf(-run.x * 0.035, -0.5, 0.5), delta))
	_pad.scale = _pad.scale.lerp(Vector3(1.0, 0.75, 1.0) if catapult.riders[CastleCatapult.Seat.MAT] else Vector3.ONE, 1.0 - exp(-14.0 * delta))
	_ring.visible = shown
	_dots.visible = shown
	if not shown:
		return
	var time := Time.get_ticks_msec() * 0.001
	var beat := 1.0 + 0.08 * sin(time * 9.0)
	_ring.global_transform = Transform3D(Basis(Vector3.UP, time * 1.4) * Basis.from_scale(Vector3(beat, 0.5, beat)), catapult.aim + Vector3.UP * 0.08)
	var from := catapult.spoon() + Vector3.UP * 0.6
	var shot := CastleCatapult.arc(from, catapult.aim)
	for index in DOTS:
		var share := (index + fmod(time * 2.0, 1.0)) / DOTS
		var t := share * float(shot[1])
		var at: Vector3 = from + (shot[0] as Vector3) * t + Vector3.DOWN * 0.5 * Tuning.GRAVITY * t * t
		_dots.multimesh.set_instance_transform(index, Transform3D(Basis.from_scale(Vector3.ONE * (0.8 + 0.45 * share)), at))
