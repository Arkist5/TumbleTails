class_name MotionStandIn
extends Fighter
## A fighter with no physics, for looking at and testing Motion. Moves like the real driver, by the numbers
## in Tuning, over a floor given by `height`.

var speed := Vector3.ZERO
var grounded := true
## Takes a world x, z and gives the height of the floor. Below -50 there is no floor.
var height := func(_x: float, _z: float) -> float: return 0.0
var skidding := false
var float_free := false
## Keeps off the Bus, both ways: for the animals in the menus, which live on while a match is played.
var quiet := false


func _init() -> void:
	motion = Motion.new()
	add_child(motion)
	driver.free()
	body.free()


# None of the real thing's life: no body, no driver, not a rival to anybody.
func _enter_tree() -> void:
	pass


func _exit_tree() -> void:
	pass


func _process(_delta: float) -> void:
	pass


func _physics_process(_delta: float) -> void:
	pass


func _ready() -> void:
	skin = AnimalSkin.make(animal)
	add_child(skin)
	skin.top_level = true
	motion.off_stage = quiet
	motion.setup(self, skin.skeleton)


func velocity() -> Vector3:
	return speed


func center() -> Vector3:
	return global_position + Vector3.UP * 0.8


func is_grounded() -> bool:
	return grounded


func floor_at(at: Vector3) -> float:
	return height.call(at.x, at.z)


func floor_normal(at: Vector3) -> Vector3:
	var e := 0.05
	return Vector3(floor_at(at - Vector3(e, 0, 0)) - floor_at(at + Vector3(e, 0, 0)), 2.0 * e, floor_at(at - Vector3(0, 0, e)) - floor_at(at + Vector3(0, 0, e))).normalized()


func tick(dt: float) -> void:
	if not float_free:
		_drive(dt)
	for foot in 2:
		var at := motion.probe[foot]
		var y := floor_at(at)
		motion.inputs.foot_hit[foot] = absf(y - global_position.y) < 0.6
		motion.inputs.foot_point[foot] = Vector3(at.x, y, at.z)
		motion.inputs.foot_normal[foot] = floor_normal(at)
	motion.inputs.ground_normal = floor_normal(global_position) if grounded else Vector3.UP
	motion.advance(dt)


func jump(up := Tuning.JUMP) -> void:
	speed.y = up
	grounded = false
	motion.jumped()
	if not quiet:
		Bus.jumped.emit(self)


func strike_out(move: StringName, side := Motion.LEFT) -> void:
	motion.play(move, side)
	var ahead := Vector3(sin(facing), 0, cos(facing))
	speed += ahead * float(Tuning.ATTACKS[move].step)


func _drive(dt: float) -> void:
	var busy := motion.playing() in [&"punch", &"dash", &"kick", &"dropkick", &"haymaker", &"headbutt"]
	var want := Vector3(intent.move.x, 0, intent.move.y) * (Tuning.RUN if intent.run else Tuning.WALK)
	if intent.guard:
		want = want.normalized() * minf(want.length(), Tuning.GUARD_WALK)
	if motion.inputs.holding:
		want = want.normalized() * minf(want.length(), Tuning.CARRY_WALK)
	var flat := Vector3(speed.x, 0, speed.z)
	var rate := Tuning.RATE_AIR
	if grounded:
		rate = Tuning.RATE_RUN if intent.run else Tuning.RATE_WALK
		if want == Vector3.ZERO:
			skidding = flat.length() > 5.0 or (skidding and flat.length() > 0.8)
			rate = Tuning.RATE_SKID if skidding else Tuning.RATE_STOP
		if busy:
			rate = Tuning.RATE_ATTACK
	flat = flat.lerp(want, 1.0 - exp(-rate * dt))
	if want.length() > 0.3 and not busy:
		facing = lerp_angle(facing, atan2(want.x, want.z), 1.0 - exp(-14.0 * dt))
	speed = Vector3(flat.x, speed.y, flat.z)
	if not grounded:
		speed.y -= Tuning.GRAVITY * dt
	var at := global_position + speed * dt
	var ground := floor_at(at)
	if grounded:
		if ground < at.y - 0.25:
			grounded = false
		else:
			at.y = ground
			speed.y = 0.0
	elif at.y <= ground and speed.y <= 0.0 and at.y > ground - 0.6:
		at.y = ground
		var hard := -speed.y
		speed.y = 0.0
		grounded = true
		if not quiet:
			Bus.landed.emit(self, hard)
	global_position = at


## Shows the pose on the skin.
func show_pose() -> void:
	skin.global_transform = motion.frame
	for bone in motion.pose.size():
		skin.skeleton.set_bone_global_pose(bone, motion.pose[bone])
