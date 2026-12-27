class_name ToySkates
extends Toy
## Roller skates. They go on the feet, so both paws are free: everything works as always, only half as
## fast again and with hardly any brakes. At full tilt, running into somebody is a move of its own.

## How much taller they make you.
const LIFT := 0.15
const SOLE := 0.14
const BIG := 1.4

var _pair: Array[MeshInstance3D] = []
var _wheels: Array[MeshInstance3D] = []
var _bones := PackedInt32Array()
var _rest_back: Array[Basis] = []
var _was := Vector3.ZERO
var _again := 0.0
var _turn := 0.0
var _roll_in := 0.0
var _spark := 0.0


func build() -> void:
	title = "Roller skates!"
	hue = Color("5cc8ff")
	uses = 99
	left = ToyTuning.SKATES.lasts
	for i in 2:
		var skate := ToyArt.part(&"skate")
		art.add_child(skate)
		_pair.append(skate)
		for z: float in [0.17, -0.12]:
			var wheels := ToyArt.part(&"skate_wheels", Vector3(0, 0.062, z))
			skate.add_child(wheels)
			_wheels.append(wheels)
	_add_can(0.34, 0.5)
	_stand()


## Side by side on the floor, or hanging from the hanky.
func _stand() -> void:
	for i in 2:
		_pair[i].transform = Transform3D(Basis(Vector3.UP, 0.35 * (1.0 if i == 0 else -1.0)).scaled(Vector3.ONE * BIG), Vector3(0.17 if i == 0 else -0.17, 0, 0))


func pose() -> StringName:
	return &""


func frees_paws() -> bool:
	return true


func is_perched() -> bool:
	return true


func perch(base: Transform3D) -> Transform3D:
	return base


func share_left() -> float:
	return clampf(left / ToyTuning.SKATES.lasts, 0.0, 1.0)


func pace() -> float:
	return ToyTuning.SKATES.pace


func agility() -> float:
	return 0.7


## Bots are no skaters. With a little more grip they stay in the arena long enough to be a nuisance.
func floor_grip() -> float:
	return ToyTuning.SKATES.bots if user and user.is_bot else ToyTuning.SKATES.slide


func taken() -> void:
	_was = user.center()
	user.motion.skates = LIFT
	Bus.arena_moment.emit(&"toy_skate_on", user.center(), 0.7)


func _off() -> void:
	if is_instance_valid(user):
		user.motion.skates = 0.0


func let_fall(speed: Vector3, spin := Vector3.ZERO) -> void:
	_off()
	super(speed, spin)


func fall_apart(quiet := false) -> void:
	_off()
	super(quiet)


func _exit_tree() -> void:
	_off()
	super()


func dropped() -> void:
	_stand()


func tick(dt: float, _pressed: bool, _down: bool) -> void:
	left -= dt
	if left <= 0.0:
		fall_apart()
		return
	_again -= dt
	if _again <= 0.0:
		_hit.clear()
	var now := user.center()
	var flow := user.driver.flow
	var fast := Vector2(flow.x, flow.z).length()
	_turn += fast * dt / 0.062
	if user.is_grounded() and fast > 2.0:
		_roll_in -= dt * fast / 7.0
		if _roll_in <= 0.0:
			_roll_in = 0.42
			Bus.arena_moment.emit(&"toy_skate_roll", user.global_position, clampf(fast / 14.0, 0.1, 0.5))
	if fast > ToyTuning.SKATES.rams and user.state == Fighter.State.ACTIVE and user.strikes.move == &"" and user.roll <= 0.0 and not user.grip.is_busy():
		_ram(now, flow, fast)
	if user:
		_was = now


func _ram(now: Vector3, flow: Vector3, fast: float) -> void:
	var t: Dictionary = ToyTuning.SKATES
	var way := Vector3(flow.x, 0, flow.z).normalized()
	for other in touching(_was, now + way * 0.3, 0.3):
		_again = t.again
		var share := clampf((fast - t.rams) / 3.6, 0.0, 1.0)
		var who := user
		var hit := other.take_hit(who, move_id(), lerpf(t.power[0], t.power[1], share), skin_point(other, now), (way + Vector3.UP * 0.3).normalized())
		Bus.arena_moment.emit(&"toy_skate_bump", other.center(), 0.5 + 0.5 * share)
		who.driver.flow = who.driver.flow * (t.keeps if hit else -0.5)
		if user == null:
			return


func _draw_held(delta: float) -> void:
	super(delta)
	if _bones.is_empty():
		var bones := user.skin.skeleton
		for name: StringName in [&"foot_L", &"foot_R"]:
			var bone := bones.find_bone(name)
			_bones.append(bone)
			_rest_back.append(bones.get_bone_global_rest(bone).basis.orthonormalized().inverse())
	for i in 2:
		var bones := user.skin.skeleton
		var foot := bones.global_transform * bones.get_bone_global_pose(_bones[i])
		var basis := foot.basis.orthonormalized() * _rest_back[i]
		_pair[i].global_transform = Transform3D(basis * BIG, foot.origin - basis.y * (MotionRig.ANKLE + SOLE))
	var flow := user.driver.flow
	_spark -= delta
	if _spark <= 0.0 and user.is_grounded() and Vector2(flow.x, flow.z).length() > ToyTuning.SKATES.rams:
		_spark = 0.05
		if randf() < 0.5:
			ToyFx.trail(_heel.bind(randi() % 2), 0.22, hue.lightened(0.4), 0.1)
		ToyFx.sparks(_pair[randi() % 2].global_position + Vector3.UP * 0.05, -flow)


func _heel(foot: int) -> Vector3:
	return _pair[foot].global_position + Vector3.UP * 0.06 if where == Where.HELD else Vector3.INF


func show_off(_delta: float) -> void:
	for wheels in _wheels:
		wheels.rotation.x = _turn


func come_undone() -> void:
	for skate in _pair:
		ToyFx.scrap(skate, Vector3(randf_range(-2.5, 2.5), randf_range(3.5, 5.5), randf_range(-2.5, 2.5)))
