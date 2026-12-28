class_name Motion
extends Node
## The wanted pose of one animal, every physics tick.
##
## Fighter calls, once per tick and in this order: fill `inputs` (see motion_inputs.gd, all optional), cast the
## `probe` rays if it can, then `advance(delta)`, then drive the bodies to `pose`.
##
## `pose` is in skeleton space: origin on the ground under the driver, +Z along `fighter.facing`. Turn it into
## the world with `frame`.
##
## play(move, side): side LEFT (+1, the animal's own +X) or RIGHT (-1) leads. Moves are the Tuning.ATTACKS
## keys, knee, throw_forward, throw_up, throw_back, roll, climb, land_heavy, shake, guard_hit, victory, sulk,
## slow_clap, tantrum, startle, wave, dance, laugh, sleep, fidget and antic. Plain `throw` goes up while jump is held, otherwise forward.
## `length_of(move)` says how long one lasts; victory, sulk, dance and sleep
## go on until something else happens or `stop()`.
##
## Guard, reaching, holding, winding up, teetering, hanging and being held are read from `fighter` and
## `inputs`. Landings, blocks, hits, emotes and the end of a round are picked up by themselves.
## Swimming goes by `inputs.water`, `current` and `peril`. Each animal's stance, walk, fidgets and dance come from
## MotionFlavour; its face and what it looks at from MotionWits.
## `stepped` fires on every footfall; set `announce_steps` to have Motion pass it on to `Bus.stepped`.

signal stepped(foot: int, point: Vector3, running: bool)

const LEFT := 1
const RIGHT := -1
const EMOTES: Array[StringName] = [&"", &"wave", &"dance", &"laugh", &"sleep"]

enum Base { GROUND, AIR, SWIM, HELD, HANG, LIMP }
enum Upper { NONE, GUARD, REACH, HOLD, CHARGE, TEETER }

const SWIM_DEPTH := 0.62

var pose: Array[Transform3D] = []
var inputs := MotionInputs.new()
## World points under which Motion would like to know the ground. Left foot, right foot.
var probe: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
## Skeleton space to world for the latest `pose`.
var frame := Transform3D.IDENTITY
var feet := MotionFeet.new()
var announce_steps := false
## For animals outside the match: nothing that happens on the Bus is their business. Set before `setup`.
var off_stage := false
var rig: MotionRig
var base := Base.GROUND
var upper := Upper.NONE
var flavour := MotionFlavour.new()
var swim := MotionSwim.new()
var wits := MotionWits.new()
## 0..1, legs and arms going like windmills: the floor went, or something threw it.
var fright := 0.0
## How much taller the roller skates make it; 0 without them.
var skates := 0.0

var _fighter: Fighter
var _gait := MotionGait.new()
var _ease := MotionEaseOff.new()
var _body := MotionBody.new()
var _wake := MotionWake.new()
var _want := PackedVector3Array()
var _final := PackedVector3Array()

var _move: MotionClip
var _move_name := &""
var _move_time := 0.0
var _move_side := LEFT
var _next_step := 0
var _worn := &""
var _worn_side := RIGHT
var _next_cue := 0
## Highest hand-over rate asked for since the last tick; 0 for none.
var _jump := 0.0

var _velocity := Vector3.ZERO
var _speed := 0.0
var _facing := 0.0
var _airborne := 0.0
var _fall := 0.0
var _jumped := false
var _pedal := 0.0
var _leap_side := LEFT
var _spin := 0.0
var _clock := 0.0
## How far along the skater is in pushing off, one foot after the other.
var _stroke := 0.0
var _pushing := false
var _bored := 5.0
## Seconds since anybody touched a button or it moved, and since the last big antic.
var _idle := 0.0
var _lonely := 0.0
## 0..1, wet enough to want to shake.
var _soaked := 0.0
## What to do once standing quietly after the round: the victory dance or the sulk.
var _party := &""
## The floor went from under it a moment ago, and it was thrown through the air.
var _shock := 0.0
var _tossed := 0.0
var _running_brink := false
var _turning := 0.0
var _crumbs: MotionCrumbs
var _held_time := 0.0
var _active: Array[bool] = [true, true]
var _home: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _foot_gap: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _foot_turn: Array[Quaternion] = [Quaternion.IDENTITY, Quaternion.IDENTITY]
var _foot_was: Array[Transform3D] = [Transform3D.IDENTITY, Transform3D.IDENTITY]
var _foot_rate := 40.0
var _ride := 0.0
## How far a planted foot is out of reach, and how much lower the hips ride because of it.
var _strain := 0.0
var _sag := 0.0
var _stood := 1.0
## Height of the higher planted foot above the ground under the driver.
var _crest := 0.0
## 1 while a foot swings, fading to 0 once it stands: how much it must stay clear of a low hip.
var _tuck: Array[float] = [0.0, 0.0]
var _grip_weight := [0.0, 0.0]
var _grip_at: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _fresh := true
## A get-up starts from real bones, so the control blend must not also run.
var _woken := false
## A knockout can leave enough time for a brush-off. A stumble never does.
var _brush := false


func setup(fighter: Fighter, skeleton: Skeleton3D) -> void:
	_fighter = fighter
	rig = MotionRig.new(skeleton, pose)
	rig.head_size = Looks.head(fighter.animal)
	_wake.setup(skeleton)
	flavour = MotionFlavour.of(fighter.animal)
	_gait.flavour = flavour
	wits.setup(fighter, flavour)
	_gait.seed_with(fighter.seat + fighter.animal * 5)
	_want.resize(MotionRig.COUNT)
	_final.resize(MotionRig.COUNT)
	_fresh = true
	_bored = 4.0 + fighter.seat * 1.3
	MotionMoves.warm()
	if not feet.landed.is_connected(_on_step):
		feet.landed.connect(_on_step)
		if not off_stage:
			_listen()


func _listen() -> void:
	Bus.jumped.connect(func(who: Fighter) -> void: _jumped = _jumped or who == _fighter)
	Bus.blocked.connect(_on_blocked)
	Bus.charging.connect(wits.on_charging)
	Bus.thrown.connect(wits.on_thrown)
	Bus.hit.connect(_on_hit)
	Bus.emoted.connect(_on_emoted)
	Bus.round_ended.connect(_on_round_ended)
	Bus.round_started.connect(_on_round_started)
	Bus.knocked_out.connect(func(target: Fighter, by: Fighter, _seconds: float) -> void: wits.on_knocked_out(target, by))
	Bus.woke.connect(func(who: Fighter) -> void:
		if who == _fighter:
			_brush = true)
	Bus.fell_out.connect(_on_fell_out)
	Bus.arena_moment.connect(_on_arena_moment)


static func length_of(move: StringName) -> float:
	return MotionMoves.find(move).length


## The bone that does the hitting.
static func striker(move: StringName, side: int) -> StringName:
	match move:
		&"headbutt": return &"head"
		&"kick", &"dropkick": return &"foot_L" if side >= 0 else &"foot_R"
	return &"hand_L" if side >= 0 else &"hand_R"


func playing() -> StringName:
	return _move_name if _move else &""


func clip() -> MotionClip:
	return _move


func clip_time() -> float:
	return _move_time


func rushing() -> bool:
	return base == Base.GROUND and _speed > 5.0


func rising() -> bool:
	return base == Base.AIR and _velocity.y > 1.0


func play(move: StringName, side := LEFT) -> void:
	if move == &"dance" and _party != &"":
		# The match has the winner dance; everybody has a dance of their own for that.
		move = _party
		if _move and _move_name.begins_with(_party):
			return
	if move == &"victory" or move == &"fidget" or move == &"antic":
		move = StringName("%s_%s" % [move, flavour.id])
	elif move == &"throw":
		move = &"throw_up" if _fighter.intent.jump else &"throw_forward"
	if not MotionMoves.has(move):
		push_warning("Motion has no move called ", move)
		return
	_move = MotionMoves.find(move)
	_move_name = move
	_move_time = 0.0
	_move_side = LEFT if side >= 0 else RIGHT
	_next_step = 0
	_next_cue = 0
	_jump = maxf(_jump, _move.attack)


## A clip for the arm that holds a toy, worn over everything the legs do. An empty name takes it off.
func wear(clip: StringName, side := RIGHT) -> void:
	_worn = clip
	_worn_side = side
	_jump = maxf(_jump, 22.0)


## It jumped off by itself, so nothing is wrong with being in the air.
func jumped() -> void:
	_jumped = true


## A knock from outside: rocks the body, flails if it leaves the ground, and looks at whoever did it.
func struck(by: Fighter, power: float, direction: Vector3) -> void:
	wits.on_hit(_fighter, by, power)
	_rock_from(power, direction)


func stop() -> void:
	if _move:
		_jump = maxf(_jump, _move.settle)
		_move = null


## A spawn may be at precisely the same spot. Don't use distance to decide
## whether to finish a get-up, an emote or the last round's celebration.
func respawn() -> void:
	stop()
	_wake.cancel()
	_body = MotionBody.new()
	wits.forget()
	_party = &""
	_worn = &""
	_idle = 0.0
	_lonely = 0.0
	_soaked = 0.0
	_tossed = 0.0
	_shock = 0.0
	fright = 0.0
	_airborne = 0.0
	_fall = 0.0
	_jumped = false
	base = Base.GROUND
	upper = Upper.NONE
	_fresh = true
	_woken = false
	_brush = false


## Starts a get-up from wherever the body lies and returns its length. For the best result point `facing`
## from hips to head when face down, and from head to hips when on the back.
func get_up(face_down: bool) -> float:
	play(&"up_front" if face_down else &"up_back", LEFT if _gait.coin() else RIGHT)
	_wake.start(pose, frame)
	_woken = true
	base = Base.GROUND
	return _move.length


func advance(delta: float) -> void:
	if delta <= 0.0:
		delta = 1.0 / 120.0
	_clock += delta
	_read(delta)
	_choose(delta)
	_move_on(delta)
	_shape(delta)
	_ease.step(_want, delta, _jump)
	if _fresh or _woken:
		_ease.cut(_want)
	var switched := _jump
	_jump = 0.0
	_final = _ease.out.duplicate()
	_body.steady = 1.0 if _move and (not _move.soft or _move_name == &"dust_off") else 0.0
	_body.look = upper == Upper.GUARD or (_move == null and base != Base.LIMP)
	_look_and_feel(delta)
	_plant(delta, switched)
	_solve(delta)
	if base == Base.LIMP and inputs.actual.size() == pose.size():
		for i in pose.size():
			pose[i] = inputs.actual[i]
	_wake.blend(pose, frame, delta)
	_fresh = false
	_woken = false


## True when something was started or stopped since the last pose.
func has_news() -> bool:
	return _jump > 0.0


## True during a move too quick to work out at less than full rate.
func is_quick() -> bool:
	return _move != null and not _move.soft and not _move_name.begins_with("up_")


## Nobody asked for a pose for a while: carry on from here without making anything of the way travelled.
func skip_to(where: Transform3D, velocity: Vector3) -> void:
	frame = where
	feet.reset(where)
	_body.reset(where, velocity)


## Head, eyes and face. What it has just noticed wins over the rival the Fighter points out.
func _look_and_feel(delta: float) -> void:
	wits.step(delta)
	var usual := inputs.look_at
	inputs.look_at = wits.look(usual)
	if upper == Upper.TEETER and inputs.look_at == usual:
		# The eyes find the lip before the shoulders tip out over it.
		inputs.look_at = frame.origin + inputs.edge.normalized() * 1.5 + Vector3.DOWN * 0.25
	_body.step(_final, delta, self, _speed, _velocity, inputs)
	var skin := _fighter.skin
	if skin:
		if _move and _move_name == &"dust_off" and _move_time < 0.72:
			# The eyes lead the paw across the bib and come up first.
			var leading := _move_side if _move_time < 0.34 else -_move_side
			var hand := rig.paw(0 if leading == LEFT else 1)
			skin.look_at_point(frame * (hand + Vector3.BACK * 0.14), 0.08)
		elif inputs.look_at.is_finite() and (not _move or not _move.soft):
			skin.look_at_point(inputs.look_at, 0.14)
		skin.feeling = wits.feeling(self)
		skin.wag = _move.wag if _move else 0.0
		skin.perk = _move.perk if _move else 0.0
		if not _move and upper == Upper.NONE:
			if wits.alarm > 0.0 and wits.loaded:
				skin.perk -= 0.28
			if wits.proud > 0.0:
				skin.wag += 0.4
	inputs.look_at = usual


func grounded() -> bool:
	return base == Base.GROUND


func facing() -> float:
	return _facing


func wish() -> Vector2:
	return _fighter.intent.move if _fighter.intent else Vector2.ZERO


func _read(delta: float) -> void:
	var last := frame
	var faced := _facing
	if inputs.has_frame:
		frame = inputs.frame
		_facing = inputs.facing
	else:
		_facing = _fighter.facing
		frame = Transform3D(Basis(Vector3.UP, _fighter.facing), _fighter.global_position)
		inputs.frame = frame
	_turning = angle_difference(faced, _facing) / delta if not _fresh else 0.0
	var velocity := _fighter.velocity()
	# Nothing an animal does itself changes its speed this much in the air.
	if base == Base.AIR and _move == null and not _jumped and (velocity - _velocity).length() > 4.5:
		_toss(1.0)
	var moved := frame.origin - last.origin
	if _fresh or (moved - velocity * delta).length() > 0.8:
		feet.reset(frame)
		_body.reset(frame, velocity)
		swim.reset()
		if _party != &"":
			# Put back on its spawn for the next round.
			_party = &""
			stop()
	elif inputs.floor_velocity != Vector3.ZERO:
		feet.shift(inputs.floor_velocity * delta)
	_velocity = velocity - inputs.floor_velocity
	# The driver hops up a stair in one tick; the body follows smoothly. A slope is no stair.
	var up := inputs.ground_normal
	var hop := moved.y - velocity.y * delta
	var slope := -(up.x * moved.x + up.z * moved.z) / maxf(up.y, 0.3)
	if base == Base.GROUND and absf(hop - slope) > 0.035 and absf(hop) > 0.035 and absf(hop) < 0.6 and not _fresh:
		_ride = clampf(_ride - hop, -0.3, 0.3)
	_speed = Vector2(_velocity.x, _velocity.z).length()


func _choose(delta: float) -> void:
	var was := base
	var next := Base.GROUND
	match _fighter.state:
		Fighter.State.HELD, Fighter.State.SNARED: next = Base.HELD
		Fighter.State.HANGING: next = Base.HANG
		Fighter.State.KNOCKED_OUT: next = Base.LIMP
		Fighter.State.OUT: next = Base.AIR
		_:
			if _fighter.is_limp():
				next = Base.LIMP
			elif _fighter.is_grounded() and not (_jumped and _velocity.y > 1.0):
				_airborne = 0.0
				_jumped = false
			else:
				_airborne += delta
				# Bumps and stair edges are not jumps.
				if _jumped or _airborne > 0.075 or _velocity.y > 2.5 or was != Base.GROUND:
					next = Base.AIR
				if next == Base.AIR and inputs.water > (SWIM_DEPTH - 0.14 if was == Base.SWIM else SWIM_DEPTH) and _velocity.y < 4.0:
					next = Base.SWIM
					_jumped = false
	if _move and _move_name.begins_with("up_"):
		next = Base.LIMP if next == Base.LIMP else Base.GROUND
	if next == Base.AIR:
		_fall = minf(_velocity.y, _fall)
	if next != was:
		base = next
		_jump = maxf(_jump, 18.0)
		_held_time = 0.0
		if _move and (_move.soft or next >= Base.HELD) and _move_name != &"climb":
			stop()
		if next == Base.AIR:
			_leave_ground()
		elif next == Base.SWIM:
			_body.thump(clampf(-_fall, 2.0, 11.0))
			_tossed = 0.0
			_shock = 0.0
		elif was == Base.AIR and next == Base.GROUND:
			_land()
		_fall = 0.0
	_held_time += delta

	var wanted := Upper.NONE
	if base <= Base.SWIM:
		var guarding := inputs.guarding if inputs.knows_buttons else _fighter.intent.guard
		var reaching := inputs.reaching if inputs.knows_buttons else _fighter.intent.grab
		if inputs.holding:
			wanted = Upper.HOLD
		elif inputs.charge > 0.0:
			wanted = Upper.CHARGE
		elif guarding:
			wanted = Upper.GUARD
		elif reaching:
			wanted = Upper.REACH
		elif inputs.edge.length_squared() > 0.04 and base == Base.GROUND and (_speed < 2.0 or inputs.at_speed):
			wanted = Upper.TEETER
	if wanted != upper or (wanted == Upper.TEETER and inputs.at_speed != _running_brink):
		var rate := 20.0
		match wanted:
			Upper.GUARD, Upper.REACH: rate = 36.0
			Upper.CHARGE: rate = 17.0
			Upper.HOLD: rate = 24.0
		upper = wanted
		_running_brink = inputs.at_speed
		_jump = maxf(_jump, rate)
	var touched := _touched()
	if _brush and (touched or upper != Upper.NONE or _worn != &"" or _fighter.state not in [Fighter.State.RECOVERING, Fighter.State.TUMBLING]):
		_brush = false
	if _move and _move.soft and (_speed > 0.7 or upper != Upper.NONE or touched):
		stop()
		# Whatever it was up to is over at once.
		_jump = maxf(_jump, 26.0)
	_keep_busy(delta, touched)


## Is anybody steering? The smallest tilt or any button counts; asking for an emote does not.
func _touched() -> bool:
	var i := _fighter.intent
	return i.move.length_squared() > 0.01 or i.jump or i.punch or i.kick or i.headbutt or i.grab or i.guard


## Something is stuck in the fur: it gets shaken off at the next quiet moment.
func itch() -> void:
	_soaked = 1.0


## Left alone: drying off, celebrating, small fidgets, and after a good while something bigger.
func _keep_busy(delta: float, touched: bool) -> void:
	_soaked = minf(1.0, _soaked + delta * 1.6) if inputs.water > 0.3 else maxf(0.0, _soaked - delta * 0.13)
	if base != Base.GROUND or upper != Upper.NONE or _worn != &"" or touched or _speed > 0.25 or _fighter.state != Fighter.State.ACTIVE or inputs.dizzy > 0.2:
		_idle = 0.0
		_lonely = 0.0
		_bored = maxf(_bored, 2.5)
		return
	_idle += delta
	_lonely += delta
	if _move:
		return
	if _soaked > 0.4 and inputs.water < 0.05 and _idle > 0.22:
		_soaked = 0.0
		play(&"shake")
	elif _party != &"":
		if _idle > 0.3:
			play(_party, LEFT if _gait.coin() else RIGHT)
	else:
		_bored -= delta
		if _bored < 0.0:
			_bored = _gait.between(4.0, 8.0)
			var company := inputs.look_at != MotionInputs.NOWHERE and inputs.look_at.distance_to(frame.origin) < 3.5
			if _lonely > 9.0 and not company:
				_lonely = 0.0
				play(&"antic", LEFT if _gait.coin() else RIGHT)
			else:
				play(&"fidget", LEFT if _gait.coin() else RIGHT)


func _leave_ground() -> void:
	_leap_side = LEFT if feet.share_of(0) > feet.share_of(1) else RIGHT
	_jump = maxf(_jump, 34.0 if _velocity.y > 2.5 else 20.0)
	var fell := not _jumped and _velocity.y < 2.5
	_pedal = 1.0 if fell else 0.0
	# Walked off is one thing. Standing there and having it taken away is another.
	_shock = 1.0 if fell and _speed < 2.2 and _move == null else 0.0
	if not _jumped and _velocity.y > 8.5:
		_toss(1.0)


func _toss(amount: float) -> void:
	if _tossed < 0.3:
		_jump = maxf(_jump, 16.0)
	_tossed = maxf(_tossed, amount)


func _land() -> void:
	var impact := -_fall
	_tossed = 0.0
	_shock = 0.0
	_jump = maxf(_jump, 26.0)
	_foot_rate = 70.0
	if impact > 11.0 and wish().length_squared() < 0.09 and _move == null and upper == Upper.NONE:
		play(&"land_heavy", _leap_side)
	else:
		_body.thump(impact * (1.0 - 0.6 * smoothstep(1.0, 5.0, _speed)) * (0.5 if _move else 1.0))
	if _speed > 0.6:
		feet.push_off(0 if _leap_side == LEFT else 1, _speed)


## Runs the current move's clock, its foot steps and its end.
func _move_on(delta: float) -> void:
	if _move == null:
		return
	_move_time += delta
	while _next_step < _move.steps.size() and _move_time >= _move.steps[_next_step][0]:
		var step: Array = _move.steps[_next_step]
		var foot := 0 if step[1] == (_move_side == LEFT) else 1
		if base == Base.GROUND and feet.how == MotionFeet.How.STAND and _active[foot]:
			feet.lift(foot, step[2], 0.07)
		_next_step += 1
	_run_cues(delta)
	if _move.loops or _move_time < _move.length:
		return
	if _brush and _move_name.begins_with("up_") and _speed < 0.25 and _fighter.is_grounded() and inputs.water < 0.15 and _party == &"":
		_brush = false
		play(&"dust_off", _move_side)
	elif _move.again != &"":
		play(_move.again, _move_side if _move.same_side else -_move_side)
	else:
		stop()


func _run_cues(delta: float) -> void:
	if _move.cues.is_empty():
		return
	var t := _move_time
	if _move.loops:
		t = fposmod(t, _move.length)
		if t < delta:
			_next_cue = 0
	while _next_cue < _move.cues.size() and t >= _move.cues[_next_cue][0]:
		if _crumbs == null:
			_crumbs = MotionCrumbs.new()
			add_child(_crumbs)
		var kind: String = _move.cues[_next_cue][1]
		if kind == "fluff_a" or kind == "fluff_b":
			var side := _move_side if kind == "fluff_a" else -_move_side
			var hand := frame * rig.paw(0 if side == LEFT else 1)
			_crumbs.brush(hand, frame.basis.x * side, frame.basis.z, _velocity)
		else:
			_crumbs.throw(kind, frame * rig.head * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.2, 0.0)), _velocity)
		_next_cue += 1


## Builds the wanted controls: legs and hips first, then what the arms are busy with, then the move on top.
func _shape(delta: float) -> void:
	_gait.pose(_want, delta, feet.phase, feet.duty, _speed if base == Base.GROUND else 0.0)
	match base:
		Base.AIR: _shape_air(delta)
		Base.SWIM: _shape_swim(delta)
		Base.HELD:
			var rate := lerpf(0.7, 1.35, inputs.struggle)
			_spin += delta * rate
			MotionMoves.find(&"held").sample(_spin, LEFT, _want)
		Base.HANG:
			MotionMoves.find(&"hang").sample(_held_time, _leap_side, _want)
		Base.LIMP:
			MotionMoves.find(&"limp").sample(0.0, LEFT, _want)
	if base != Base.AIR:
		fright = 0.0
	if base == Base.GROUND and feet.how == MotionFeet.How.SKID:
		if skates > 0.0:
			_shape_skate(delta)
		else:
			MotionMoves.find(&"skid").sample(_clock, _leap_side, _want)
	elif base == Base.GROUND and inputs.water > 0.15:
		_shape_wade()
	match upper:
		Upper.GUARD: _wear(&"guard", _clock, LEFT)
		Upper.REACH: _wear(&"reach", _clock, LEFT)
		Upper.HOLD: _shape_hold()
		Upper.CHARGE: _shape_charge()
		Upper.TEETER: _shape_teeter()
	if _worn != &"" and upper == Upper.NONE and base <= Base.AIR:
		MotionMoves.find(_worn).sample(_clock, _worn_side, _want)
	if _move:
		_move.sample(_move_time, _move_side, _want)
	elif base == Base.GROUND and upper == Upper.NONE and _worn == &"" and _fighter.state == Fighter.State.ACTIVE:
		wits.posture(_want, _speed)


## Push, glide, push, glide. With the stick let go it just rolls along, knees bent.
func _shape_skate(delta: float) -> void:
	var push := wish().length() > 0.25
	if push != _pushing:
		_pushing = push
		_jump = maxf(_jump, 11.0)
		_stroke = 0.0
	_stroke += delta * lerpf(0.8, 1.25, clampf(_speed / 9.0, 0.0, 1.0))
	MotionMoves.find(&"toy_skate" if push else &"toy_coast").sample(_stroke, LEFT, _want)


## An overlay that leaves the legs to whatever they were doing, in the air or on the move.
func _wear(move: StringName, seconds: float, side: int) -> void:
	var hip := _want[MotionRig.HIP]
	var pelvis := _want[MotionRig.PELVIS]
	var left := _want[MotionRig.STEP_L]
	var right := _want[MotionRig.STEP_R]
	var mix := _want[MotionRig.MIX]
	MotionMoves.find(move).sample(seconds, side, _want)
	var going := smoothstep(0.3, 1.5, _speed) if base == Base.GROUND else 1.0
	_want[MotionRig.HIP] += (hip + Vector3(0, 0.035, 0)) * going
	_want[MotionRig.PELVIS] = _want[MotionRig.PELVIS].lerp(pelvis, going * 0.7)
	_want[MotionRig.STEP_L] = _want[MotionRig.STEP_L].lerp(left, going)
	_want[MotionRig.STEP_R] = _want[MotionRig.STEP_R].lerp(right, going)
	_want[MotionRig.MIX].y = mix.y
	_want[MotionRig.MIX].z = mix.z


func _shape_air(delta: float) -> void:
	var t := clampf(0.5 - _velocity.y / 16.0, 0.0, 1.0)
	MotionMoves.find(&"air").sample(t, _leap_side, _want)
	# Ran off the edge: the legs have not noticed yet. A long drop: everything windmills.
	_pedal = maxf(0.0, _pedal - delta * 1.1)
	_shock = maxf(0.0, _shock - delta * 1.3)
	_tossed = maxf(0.0, _tossed - delta * 0.8)
	var flail := maxf(_pedal, smoothstep(9.0, 14.0, -_velocity.y))
	if _fighter.state == Fighter.State.OUT:
		flail = 1.0
	var tossed := smoothstep(0.0, 0.5, _tossed)
	fright = maxf(maxf(flail * smoothstep(0.0, 6.0, -_velocity.y), tossed), minf(1.0, _shock * 1.5))
	if maxf(flail, tossed) <= 0.001:
		return
	_spin += delta * lerpf(1.0, 1.7, _shock)
	var turn := _spin * TAU * 2.3
	for side in 2:
		var sign_of := 1.0 if side == 0 else -1.0
		var arm := Vector3(105.0 + 72.0 * sin(turn * 0.8 + sign_of), 58.0 + 22.0 * cos(turn * 0.8 + sign_of), 22.0 + 14.0 * sin(turn * 1.1))
		var leg := Vector3(20.0 + 52.0 * sin(turn) * sign_of, 9.0, 0.78 + 0.16 * cos(turn) * sign_of)
		_want[MotionRig.ARM_L + side] = _want[MotionRig.ARM_L + side].lerp(arm, flail)
		_want[MotionRig.LEG_L + side] = _want[MotionRig.LEG_L + side].lerp(leg, flail)
	_want[MotionRig.TORSO] += Vector3(10.0, 10.0 * sin(turn), 6.0 * cos(turn * 0.8)) * flail
	if _shock > 0.0:
		_shape_shock(turn, smoothstep(0.0, 0.45, _shock))
	if tossed > 0.0:
		_shape_tossed(turn, tossed)


## Runs on the spot on nothing at all, flapping, and looks down to see why it is not working.
func _shape_shock(turn: float, share: float) -> void:
	var flap := sin(turn * 1.5)
	_want[MotionRig.HIP].y += 0.05 * share
	_want[MotionRig.PELVIS] = _want[MotionRig.PELVIS].lerp(Vector3(-4.0, 0.0, 0.0), share)
	_want[MotionRig.TORSO] = _want[MotionRig.TORSO].lerp(Vector3(-6.0, 8.0 * sin(turn), 0.0), share)
	_want[MotionRig.HEAD] = _want[MotionRig.HEAD].lerp(Vector3(24.0 if _shock > 0.6 else -16.0, 0.0, 0.0), share)
	for side in 2:
		var kick := turn + PI * side
		_want[MotionRig.ARM_L + side] = _want[MotionRig.ARM_L + side].lerp(Vector3(60.0, 84.0 + 34.0 * flap, 16.0), share)
		_want[MotionRig.HAND_L + side] = _want[MotionRig.HAND_L + side].lerp(Vector3(0.0, -34.0 * cos(turn * 1.5), 0.0), share)
		_want[MotionRig.LEG_L + side] = _want[MotionRig.LEG_L + side].lerp(Vector3(22.0 + 56.0 * sin(kick), 9.0, 0.78 + 0.16 * cos(kick)), share)


## Thrown, but awake: the middle of the body goes first and everything loose trails after it, grabbing at the air.
func _shape_tossed(turn: float, share: float) -> void:
	var way := frame.basis.transposed() * _velocity / 6.0
	var ahead := clampf(way.z, -1.0, 1.0)
	var aside := clampf(way.x, -1.0, 1.0)
	_want[MotionRig.PELVIS] = _want[MotionRig.PELVIS].lerp(Vector3(26.0 * ahead, 0.0, 20.0 * aside), share)
	_want[MotionRig.TORSO] = _want[MotionRig.TORSO].lerp(Vector3(-22.0 * ahead + 7.0 * sin(turn * 0.9), 9.0 * sin(turn * 0.7), -9.0 * aside), share)
	_want[MotionRig.HEAD] = _want[MotionRig.HEAD].lerp(Vector3(-10.0 * ahead, 0.0, 8.0 * aside), share)
	for side in 2:
		var out := 1.0 if side == 0 else -1.0
		var part := turn * 0.85 + 2.2 * side
		var arm := Vector3(92.0 - 74.0 * ahead + 44.0 * sin(part), 60.0 - 16.0 * aside * out + 22.0 * cos(part), 22.0 + 16.0 * sin(part - 0.8))
		var leg := Vector3(20.0 - 44.0 * ahead + 34.0 * sin(turn + PI * side), 14.0 - 12.0 * aside * out, 0.84 + 0.12 * cos(turn + PI * side))
		_want[MotionRig.ARM_L + side] = _want[MotionRig.ARM_L + side].lerp(arm, share)
		_want[MotionRig.HAND_L + side] = _want[MotionRig.HAND_L + side].lerp(Vector3(0.0, 34.0 * cos(part), 0.0), share)
		_want[MotionRig.LEG_L + side] = _want[MotionRig.LEG_L + side].lerp(leg, share)


func _shape_swim(delta: float) -> void:
	var through := frame.basis.transposed() * (_velocity - inputs.current)
	var busy := upper != Upper.NONE or _move != null
	swim.pose(_want, delta, through, wish().length(), _turning, inputs.peril, busy, flavour.water)


## Up to the belly in it: elbows out of the wet.
func _shape_wade() -> void:
	var deep := smoothstep(0.15, 0.55, inputs.water)
	var hate := 1.0 + 0.4 * maxf(-flavour.water, 0.0)
	for side in 2:
		_want[MotionRig.ARM_L + side] = _want[MotionRig.ARM_L + side].lerp(Vector3(_want[MotionRig.ARM_L + side].x * 0.5 + 34.0 * hate, 62.0 * hate, 46.0), 0.8 * deep)
	_want[MotionRig.TORSO].x -= 5.0 * deep
	_want[MotionRig.TORSO].z *= 1.0 + 0.5 * deep


func _shape_hold() -> void:
	_wear(&"hold", clampf(inputs.carry, 0.0, 1.0), LEFT)
	var load_up := inputs.burden * lerpf(0.5, 1.0, inputs.carry)
	var strain := sin(_clock * 47.0) + sin(_clock * 71.0 + 1.3)
	var sway := sin(_clock * 3.1)
	_want[MotionRig.HIP] += Vector3(0.016 * sway, -0.035, 0.0) * load_up
	_want[MotionRig.TORSO] += Vector3(-5.0 + 0.7 * strain, 0.0, 4.0 * sway) * load_up
	_want[MotionRig.ARM_L] += Vector3(1.6 * strain, 0.0, 14.0 + 5.0 * sway) * load_up
	_want[MotionRig.ARM_R] += Vector3(1.6 * strain, 0.0, 14.0 - 5.0 * sway) * load_up


func _shape_charge() -> void:
	var side := inputs.charge_side
	var full := clampf(inputs.charge, 0.0, 1.0)
	_wear(&"charge", full, side)
	# The shake grows with the wind-up and turns to a hard buzz when full.
	var big := full * full
	var a := sin(_clock * 118.0) * 0.6 + sin(_clock * 83.0 + 0.7) * 0.4
	var b := sin(_clock * 97.0 + 2.0)
	_want[MotionRig.HIP] += Vector3(0.007 * a, 0.004 * b, 0.0) * big
	_want[MotionRig.TORSO] += Vector3(1.6 * b, 2.6 * a, 1.6 * a) * big
	_want[MotionRig.HEAD] += Vector3(1.2 * a, 1.5 * b, 0.0) * big
	var arm := MotionRig.ARM_L if side >= 0 else MotionRig.ARM_R
	_want[arm] += Vector3(5.0 * a, 3.0 * b, 6.0 * b) * big


## Arms going round and round, tipping out over the drop and just making it back.
func _shape_teeter() -> void:
	var way := frame.basis.transposed() * inputs.edge
	if inputs.at_speed:
		var flap := sin(_clock * 16.0)
		_want[MotionRig.TORSO].x -= 13.0
		_want[MotionRig.HEAD].x += 6.0
		_want[MotionRig.ARM_L] = Vector3(82.0 + flap * 60.0, 66.0, 24.0)
		_want[MotionRig.ARM_R] = Vector3(82.0 - flap * 60.0, 66.0, 24.0)
		return
	var turn := _clock * 1.7
	# Leans out slowly and snatches itself back.
	var rock := sin(turn * TAU * 0.5 + 0.5 * sin(turn * TAU * 0.5))
	var out := 0.5 + 0.5 * rock
	_want[MotionRig.HIP] = Vector3(-0.07 * way.x * out, -0.05 - 0.05 * (1.0 - out), -0.08 * way.z * out)
	_want[MotionRig.PELVIS] = Vector3(-12.0 * way.z * out + 5.0 * rock, 0.0, 12.0 * way.x * out + 3.0 * rock)
	_want[MotionRig.TORSO] = Vector3(way.z * lerpf(-14.0, 40.0, out) + 4.0 * rock, 0.0, -way.x * lerpf(-14.0, 36.0, out))
	_want[MotionRig.HEAD] = Vector3(20.0 * way.z * out, 0.0, -10.0 * way.x * out)
	for side in 2:
		_want[MotionRig.ARM_L + side] = Vector3(turn * 360.0 + 150.0 * side, 58.0, 10.0)
		_want[MotionRig.HAND_L + side] = Vector3(0.0, 30.0, 0.0)
	_want[MotionRig.MIX].x = 0.6


## Decides how the feet are placed, then lets them walk.
func _plant(delta: float, switched: float) -> void:
	feet.stilts = skates
	var skidding := feet.how == MotionFeet.How.SKID
	var braking := _speed > (1.1 if skidding else 4.6) and wish().dot(Vector2(_velocity.x, _velocity.z)) < 0.12 * _speed
	var striding := _speed > (0.3 if feet.how == MotionFeet.How.WALK else 0.5)
	var stepping := _move != null and not _move.steps.is_empty() and _move_time < _move.length * 0.7
	if base != Base.GROUND:
		feet.how = MotionFeet.How.AIR
	elif skates > 0.0 and _speed > 0.5:
		feet.how = MotionFeet.How.SKID
	elif braking and _move == null and upper == Upper.NONE:
		if not skidding:
			_leap_side = LEFT if feet.share_of(0) > feet.share_of(1) else RIGHT
			_jump = maxf(_jump, 30.0)
		feet.how = MotionFeet.How.SKID
	else:
		if skidding:
			_jump = maxf(_jump, 13.0)
		var walk := striding and not (stepping and _speed < 3.0) and not (_move and not _move.walks and _speed < 3.0)
		if walk and feet.how != MotionFeet.How.WALK and feet.how != MotionFeet.How.AIR:
			# Push off with the trailing foot.
			var way := Vector3(_velocity.x, 0.0, _velocity.z)
			feet.push_off(0 if feet.spot[0].dot(way) < feet.spot[1].dot(way) else 1, _speed)
			_jump = maxf(_jump, 22.0)
		feet.how = MotionFeet.How.WALK if walk else MotionFeet.How.STAND
	var on := [_want[MotionRig.MIX].y > 0.5, _want[MotionRig.MIX].z > 0.5]
	for foot in 2:
		var active: bool = base == Base.GROUND and on[foot]
		if active != _active[foot]:
			if active:
				var at := frame * _foot_was[foot].origin
				at.y = frame.origin.y
				feet.spot[foot] = at
				at.y = feet.floor_height(foot, inputs)
				feet.touch(foot, at, _facing)
			_active[foot] = active
			_foot_gap[foot] = Vector3.INF
			_foot_rate = maxf(_foot_rate, 34.0) if active else maxf(switched, 30.0)
		var step := _final[MotionRig.STEP_L + foot]
		var side := 1.0 if foot == 0 else -1.0
		_home[foot] = Vector3(side * (0.15 + step.x), side * deg_to_rad(step.z), step.y if feet.how != MotionFeet.How.WALK else -0.1 * smoothstep(1.5, 6.5, _speed))
	feet.update(delta, frame.origin, _facing, _velocity, _home, inputs, _active)
	for foot in 2:
		probe[foot] = feet.spot[foot] if feet.planted[foot] else feet.aim[foot] if _active[foot] else frame * _foot_was[foot].origin
	# Ride low enough for the lower foot to reach.
	var ride := 0.0
	var crest := 0.0
	for foot in 2:
		if _active[foot] and feet.planted[foot]:
			crest = clampf(feet.spot[foot].y - frame.origin.y, crest, 0.25 + skates)
	_crest = lerpf(_crest, crest, 1.0 - exp(-24.0 * delta))
	if base == Base.GROUND and _active[0] and _active[1]:
		var left := feet.floor_height(0, inputs) - frame.origin.y
		var right := feet.floor_height(1, inputs) - frame.origin.y
		var tilt := 1.0 - feet.up[0].y * feet.up[1].y
		_sag = move_toward(_sag, clampf(_sag + _strain * 2.0, 0.0, 0.07), delta * (1.5 if _strain > 0.002 else 0.06))
		ride = clampf(minf(left, right) - _sag - 0.12 * tilt, -0.22, 0.12 + skates)
	_strain = 0.0
	_ride = lerpf(_ride, ride, 1.0 - exp(-14.0 * delta))
	_final[MotionRig.HIP].y += _ride
	# Legs need room to fold: a crouch on planted feet bottoms out gently.
	_stood = move_toward(_stood, 1.0 if base == Base.GROUND and (_active[0] or _active[1]) else 0.0, delta * 18.0)
	var under := -0.17 + _crest - _final[MotionRig.HIP].y
	if under > 0.0:
		_final[MotionRig.HIP].y += _stood * (under - 0.075 * (1.0 - exp(-under / 0.075)))


func _solve(delta: float) -> void:
	rig.solve_body(_final)
	for side in 2:
		rig.clear_head(side, deg_to_rad(_final[MotionRig.HAND_L + side].y), 1.0 if _fresh else 1.0 - exp(-60.0 * delta))
	var to_local := frame.affine_inverse()
	var stride := to_local.basis * _velocity * delta
	var fade := exp(-_foot_rate * delta)
	for foot in 2:
		var ankle: Vector3
		var facing_now := Basis.IDENTITY
		if _active[foot]:
			var level := feet.turned(foot)
			ankle = to_local * feet.ankle(foot, level)
			facing_now = to_local.basis * level * Basis(Vector3.RIGHT, deg_to_rad(feet.pitch[foot]))
			# A foot kicked up under a crouch, or cut short up there, stays short of the hip, or the knee would fold through it.
			var top := rig.hip_joint(foot).y - 0.2
			_tuck[foot] = move_toward(_tuck[foot], 0.0 if feet.planted[foot] else 1.0, delta * 40.0)
			if ankle.y > top:
				var ground := feet.floor_height(foot, inputs) - frame.origin.y + MotionRig.ANKLE
				top += maxf(0.0, ground - top) * (1.0 - _tuck[foot])
				if ankle.y > top:
					ankle.y = top + 0.05 * (1.0 - exp((top - ankle.y) / 0.05))
		else:
			ankle = rig.free_ankle(foot, _final[MotionRig.LEG_L + foot])
		if _fresh or _woken:
			_foot_gap[foot] = Vector3.ZERO
			_foot_turn[foot] = Quaternion.IDENTITY
		var fresh := _foot_gap[foot] == Vector3.INF
		if fresh:
			_foot_gap[foot] = _foot_was[foot].origin - ankle
		_foot_gap[foot] *= fade
		ankle += _foot_gap[foot]
		# Mid-dropkick, the new foothold can change again as the gait starts.
		# Keep the return stroke continuous until the shoe is back underneath.
		if _active[foot] and _foot_gap[foot].length_squared() > 0.0004:
			var landing := _foot_was[foot].origin.move_toward(ankle, delta * 13.0)
			_foot_gap[foot] += landing - ankle
			ankle = landing
		var relaxed := rig.solve_leg(foot, ankle, facing_now.x if _active[foot] else rig.hips.basis.x)
		if not _active[foot]:
			var point := _final[MotionRig.FOOT_L + foot]
			facing_now = relaxed * Basis(Vector3.UP, deg_to_rad(point.y) * (1.0 if foot == 0 else -1.0)) * Basis(Vector3.RIGHT, deg_to_rad(point.x))
		if fresh:
			_foot_turn[foot] = _foot_was[foot].basis.get_rotation_quaternion() * facing_now.get_rotation_quaternion().inverse()
		if absf(_foot_turn[foot].w) < 0.99999:
			_foot_turn[foot] = Quaternion.IDENTITY.slerp(_foot_turn[foot], fade)
			facing_now = Basis(_foot_turn[foot] * facing_now.get_rotation_quaternion())
		rig.set_foot(foot, facing_now)
		if _active[foot]:
			var short := ankle.distance_to(rig.ankle_of(foot)) if feet.planted[foot] else 0.0
			# Let go one tick before the leg runs out, not one after.
			var next := ankle - rig.hip_joint(foot) - stride
			feet.strained[foot] = short > 0.02 or next.length() > rig.leg_length * 1.02
			_strain = maxf(_strain, short)
		_foot_was[foot] = Transform3D(facing_now, rig.ankle_of(foot))
	_foot_rate = lerpf(_foot_rate, 40.0, 1.0 - exp(-6.0 * delta))
	if upper == Upper.HOLD or base == Base.HANG or _grip_weight[0] + _grip_weight[1] > 0.0:
		_grip(delta, to_local)
	# A Fighter's skin swings its own ears and tail.
	if not inputs.has_frame:
		rig.solve_riders()


func _grip(delta: float, to_local: Transform3D) -> void:
	for side in 2:
		var at := inputs.grip[side] if upper == Upper.HOLD else MotionInputs.NOWHERE
		if base == Base.HANG and inputs.ledge != MotionInputs.NOWHERE:
			at = inputs.ledge + frame.basis.x * (0.27 if side == 0 else -0.27)
		var on := at != MotionInputs.NOWHERE
		if on:
			at = to_local * at
			_grip_at[side] = at if _grip_weight[side] < 0.01 else _grip_at[side].lerp(at, 1.0 - exp(-30.0 * delta))
		_grip_weight[side] = move_toward(_grip_weight[side], 1.0 if on else 0.0, delta * 8.0)
		if _grip_weight[side] > 0.001:
			rig.reach(side, _grip_at[side], smoothstep(0.0, 1.0, _grip_weight[side]))


func _on_step(foot: int, point: Vector3) -> void:
	if feet.how != MotionFeet.How.WALK:
		return
	stepped.emit(foot, point, _speed > 5.4)
	if announce_steps:
		Bus.stepped.emit(_fighter, point, _speed > 5.4)


func _on_blocked(target: Fighter, by: Fighter, power: float, _point: Vector3, perfect: bool) -> void:
	if target == _fighter and (_move == null or _move.soft or _move_name == &"guard_hit"):
		wits.on_blocked(by, perfect)
		play(&"guard_hit")
		_body.shove(Vector3(0, 0, -minf(power, 12.0) * 0.1))


func _on_hit(target: Fighter, by: Fighter, _name: StringName, power: float, _point: Vector3, direction: Vector3) -> void:
	wits.on_hit(target, by, power)
	if target == _fighter:
		_rock_from(power, direction)


func _rock_from(power: float, direction: Vector3) -> void:
	_brush = false
	_body.shove(frame.basis.inverse() * direction.normalized() * minf(power, 14.0) * 0.14)
	if power > 4.0:
		_toss(clampf(power / 8.0, 0.5, 0.8))
	if _move and _move.soft:
		stop()


func _on_emoted(who: Fighter, emote: int) -> void:
	if who != _fighter:
		return
	if emote > 0 and emote < EMOTES.size():
		play(EMOTES[emote])
	elif _move and _move.soft:
		stop()


func _on_round_ended(winner: Fighter) -> void:
	if _fighter.state == Fighter.State.OUT or winner == null:
		return
	take_bow(winner == _fighter or _fighter.is_ally(winner))


## A mode can beat the whole party, without any winning fighter.
func take_bow(won: bool) -> void:
	_party = &"victory" if won else flavour.loses
	_idle = 0.0
	_brush = false
	wits.forget()


func _on_round_started(_number: int) -> void:
	_party = &""
	_brush = false
	_soaked = 0.0
	inputs.water = 0.0
	inputs.peril = 0.0
	wits.forget()
	stop()


func _on_fell_out(who: Fighter, by: Fighter) -> void:
	var at := who.global_position
	at.y = maxf(at.y, _fighter.global_position.y - 3.0)
	wits.on_fell_out(who, by, at)


## Something big happened in the arena. Look at it, and jump if it was right here.
func _on_arena_moment(_id: StringName, point: Vector3, power: float) -> void:
	var away := point.distance_to(frame.origin)
	if power < 0.4 or away > MotionWits.NEAR + 3.0:
		return
	wits.notice(point, 1.2, 2)
	if power >= 0.6 and away < MotionWits.CLOSE and _idle > 0.1 and (_move == null or _move.soft and _party == &""):
		play(&"startle", LEFT if _gait.coin() else RIGHT)
