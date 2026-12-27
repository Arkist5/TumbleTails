class_name StarPull
extends Node3D
## The pull star. A ring of light says where, the star drops in, hovers, drags in everything loose
## and everybody who does not run, then pops and flings the lot.

enum Phase { WAITING, COMING, PULLING }

const FIRST := 12.0
const COMING := 1.9
const PULLING := 3.4
const REACH := 5.6
const HOLD := 1.5
const HEIGHT := 2.0

signal coming(at: Vector3)
signal popped(at: Vector3)

var map: StarMap
var props: Array[RuinsProp] = []
var phase := Phase.WAITING
var left := FIRST
var running := false
var spot := Vector3.ZERO
## Whoever last hit or threw each animal, so the pop is theirs.
var _blame := {}
var _hum := 0.0


func _ready() -> void:
	Bus.hit.connect(func(target: Fighter, who: Fighter, _m: StringName, _p: float, _at: Vector3, _d: Vector3) -> void: _note(target, who))
	Bus.thrown.connect(func(who: Fighter, target: Node3D, _p: float) -> void:
		if target is Fighter:
			_note(target, who))


func _note(target: Fighter, who: Fighter) -> void:
	if who and who != target:
		_blame[target] = [who, Time.get_ticks_msec()]


func reset() -> void:
	running = false
	phase = Phase.WAITING
	left = FIRST
	_blame.clear()


## 0..1 through the phase.
func share() -> float:
	match phase:
		Phase.COMING:
			return 1.0 - left / COMING
		Phase.PULLING:
			return 1.0 - left / PULLING
	return 0.0


func heart() -> Vector3:
	return spot + Vector3.UP * HEIGHT


## Bots keep clear from the moment the ring shows.
func threatens(at: Vector3, ahead: float) -> bool:
	if phase == Phase.WAITING:
		return false
	if phase == Phase.COMING and left > ahead + 0.7:
		return false
	return Vector2(at.x - spot.x, at.z - spot.z).length() < 3.7


func _physics_process(delta: float) -> void:
	if not running:
		return
	left -= delta
	if phase == Phase.PULLING:
		_pull(delta)
	if left > 0.0:
		return
	match phase:
		Phase.WAITING:
			_choose()
			phase = Phase.COMING
			left = COMING
			coming.emit(spot)
			Bus.arena_moment.emit(&"star_coming_chime", spot, 0.7)
			Bus.arena_warning.emit(&"star", "Pull star! Run, or throw someone in!")
		Phase.COMING:
			phase = Phase.PULLING
			left = PULLING
			Bus.arena_moment.emit(&"star_pull", heart(), 0.8)
		Phase.PULLING:
			_pop()
			phase = Phase.WAITING
			left = randf_range(9.0, 13.0)


## Near the thick of it, on floor that will last, but not so near the rim that a pop is hopeless.
func _choose() -> void:
	var best := -INF
	var crowd: Array[Fighter] = []
	for fighter in Fighter.all:
		if fighter.state != Fighter.State.OUT:
			crowd.append(fighter)
	for attempt in 24:
		var angle := randf() * TAU
		var reach := randf_range(2.6, 9.2)
		var at := Vector3(cos(angle) * reach, 5.0, sin(angle) * reach)
		var under := map.surface_under(at, 6.5)
		if under < 0 or map.surfaces[under].is_block:
			continue
		at.y = map.surfaces[under].height(Vector2(at.x, at.z))
		var score := randf() * 2.0
		for fighter in crowd:
			score += maxf(0.0, 4.5 - fighter.center().distance_to(at))
		for turn in 8:
			var beside := at + Vector3(cos(turn * TAU / 8.0), 0.4, sin(turn * TAU / 8.0)) * Vector3(2.2, 1, 2.2)
			score -= 0.0 if map.is_floor(beside, 5.0) else 0.9
		if score > best:
			best = score
			spot = at


func _pull(delta: float) -> void:
	var heart_at := heart()
	var strength := smoothstep(0.0, 0.18, share())
	_hum -= delta
	if _hum <= 0.0:
		_hum = 1.7
		Bus.arena_moment.emit(&"star_pull", heart_at, 0.3)
	for fighter in Fighter.all:
		if fighter.state == Fighter.State.OUT or fighter.state == Fighter.State.HANGING:
			continue
		var gap := heart_at - fighter.center()
		var far := gap.length()
		if far > REACH:
			continue
		if far < HOLD or (far < 2.4 and not fighter.is_grounded()):
			# Caught: turning slowly round the star, paws paddling.
			var speed := fighter.velocity()
			var round_it := Vector3(-gap.z, 0, gap.x).normalized() * 3.0
			var want := gap * 3.2 + round_it - speed
			fighter.push((want * 7.0).limit_length(60.0) * strength + Vector3.UP * Tuning.GRAVITY)
		else:
			var near := 1.0 - far / REACH
			var level := Vector3(gap.x, 0, gap.z).normalized()
			var firm := fighter.is_grounded()
			fighter.push((level * lerpf(14.0, 42.0, near) if firm else gap / far * lerpf(12.0, 34.0, near)) * strength)
			if firm and far < 2.15:
				fighter.push(Vector3.UP * 42.0 * strength)
	for prop in props:
		if prop.is_gone() or prop.freeze:
			continue
		var gap := heart_at - prop.global_position
		var far := gap.length()
		if far < REACH + 1.0:
			prop.sleeping = false
			var want := gap.normalized() * minf(far * 3.0, 7.0) + Vector3(-gap.z, 0, gap.x).normalized() * 2.5
			prop.linear_velocity += (want - prop.linear_velocity) * minf(1.0, 3.2 * delta * strength)
			prop.linear_velocity.y += Tuning.GRAVITY * prop.gravity_scale * delta * strength


func _pop() -> void:
	var heart_at := heart()
	Bus.arena_moment.emit(&"star_burst", heart_at, 1.0)
	popped.emit(heart_at)
	var light: bool = get_parent().gravity.pull == StarGravity.Pull.MOON
	for fighter in Fighter.all:
		if fighter.state == Fighter.State.OUT:
			continue
		var gap := fighter.center() - heart_at
		var far := gap.length()
		if far > 3.6:
			continue
		var way := Vector3(gap.x, 0, gap.z)
		if way.length() < 0.15:
			way = Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
		var known: Array = _blame.get(fighter, [])
		var who: Fighter = known[0] if known and is_instance_valid(known[0]) and Time.get_ticks_msec() - int(known[1]) < 6000 else null
		# Lighter air carries them further, so the same star gives a gentler shove.
		var power := 12.4 if far < 2.3 else 6.5
		fighter.take_hit(who, &"star", power * (0.76 if light else 1.0), heart_at, (way.normalized() + Vector3.UP * 0.55).normalized())
	for prop in props:
		if prop.is_gone() or prop.freeze:
			continue
		var gap := prop.global_position - heart_at
		if gap.length() < 3.4:
			var way := Vector3(gap.x, 0.5, gap.z).normalized()
			prop.linear_velocity = way * randf_range(8.0, 11.0) + Vector3.UP * 2.0
			prop.angular_velocity = Vector3(randf_range(-6, 6), randf_range(-6, 6), randf_range(-6, 6))
			Crowd.launch(prop, prop.thrower)
