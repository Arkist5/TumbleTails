class_name FightCamera
extends Camera3D
## One camera for everybody. It keeps a steady angle, always frames the people who are still in,
## and takes in bots as long as that does not make the people small.

const FOV := 36.0
const PITCH := deg_to_rad(-31.0)
## Everybody in view, or the people close together: how near and how far it may stand.
const NEAREST := 10.8
## Bots only widen the shot up to here. People always fit, whatever it takes.
const BOT_REACH := 18.0
## ... or this much further than the people need by themselves, up to the outer limit.
const BOT_EXTRA := 2.5
const BOT_FURTHEST := 22.0
## Closing in waits until it is worth this many metres, so the picture does not breathe in and out.
const PATIENCE := 1.3
const LOOK_AHEAD := 0.32
## Side, top and bottom of the screen kept clear, as a share of half the screen.
const BORDER := Vector3(0.09, 0.29, 0.08)
## The first countdown has a line of help along the bottom.
const BORDER_TIP := Vector3(0.12, 0.31, 0.24)
## Seconds to settle. It backs off quicker than it closes in, so nobody outruns it.
const SETTLE_OUT := 0.42
const SETTLE_IN := 1.15
const SETTLE_SIDE := 0.42
const TOP_SPEED := 17.0

var game: Match
var tempo: Tempo
## Follows only this one. Null: everybody, as always.
var whom: Fighter
var nearest := NEAREST
var furthest := BOT_FURTHEST
## How far back it has to stand for all the people, bots left out. SplitView asks.
var apart := 0.0
## How far ahead of it is what it looks at. The opening sweep ends on that.
var reach := 18.0
## Extra height the top border needs, for HUD tests.
var push := 0.0

var _at := Vector3.ZERO
var _speed := Vector3.ZERO
var _weights: Dictionary[Fighter, float] = {}
var _ahead: Dictionary[Fighter, Vector3] = {}
var _yaw := 0.0
var _placed := false
var _shake := 0.0
var _shake_time := 0.0
var _kick := Vector3.ZERO
var _kick_speed := Vector3.ZERO
var _wide := 0.0
var _star: Fighter
var _star_time := 0.0
var _star_pull := 0.0


func _init() -> void:
	fov = FOV
	near = 0.2
	far = 400.0
	process_priority = 50
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func _ready() -> void:
	Bus.hit.connect(_on_hit)
	Bus.blocked.connect(func(_t: Fighter, _b: Fighter, _power: float, _p: Vector3, perfect: bool) -> void:
		if perfect:
			jolt(0.18))
	Bus.arena_moment.connect(func(id: StringName, point: Vector3, power: float) -> void:
		if ToyTuning.is_quiet(id):
			return
		jolt(0.3 * clampf(power, 0.0, 1.5) * _closeness(point)))
	Bus.fell_out.connect(func(fighter: Fighter, _by: Fighter) -> void:
		jolt(0.3 if fighter.is_bot else 0.5))
	Bus.landed.connect(func(fighter: Fighter, speed: float) -> void:
		if speed > 9.0 and not fighter.is_bot:
			jolt(0.12))


## Look at the whole arena at once, or start from where the last shot was.
func cut() -> void:
	_placed = false
	_star = null
	_star_pull = 0.0


## Lean in on somebody for a moment, for the blow that ends a round.
func push_in(on: Fighter, seconds: float) -> void:
	_star = on
	_star_time = seconds


## strength 0..1.
func jolt(strength: float) -> void:
	_shake = maxf(_shake, strength)


func _process(delta: float) -> void:
	if game == null or game.arena == null:
		return
	if _last_shot():
		return
	var step := minf(Tempo.real(delta), 0.1) if not get_tree().paused else 0.0
	fov = game.entrance.lens(FOV)
	var view := Basis.from_euler(Vector3(PITCH + _tilt(), _aim_yaw(), 0))
	var target := _target(view, step)
	if not _placed:
		_placed = true
		_at = target
		_speed = Vector3.ZERO
	else:
		_follow(target, view, step)
		if game.mode is Expedition and game.phase == Match.Phase.FIGHT and step > 0.0:
			_keep_riders(view, step)
	_react(view, step)


func _last_shot() -> bool:
	if not game.mode or not game.mode.closing or not game.arena is RoyalCourt:
		return false
	var stage := game.arena as RoyalCourt
	fov = RoyalLens.CURTAIN
	global_transform = RoyalLens.finish(stage.finale,stage.bearing)
	return true


## A roof can lurch underneath both players. The ordinary spring should
## keep tracking their fight, including the last jump off a sinking deck.
func _keep_riders(view: Basis, step: float) -> void:
	var party := PackedVector3Array()
	var guests := PackedVector3Array()
	var trip := game.mode as Expedition
	for hero in trip.team:
		if whom and hero != whom:
			continue
		if game.fallen.has(hero):
			var pad := game.mode.home_of(hero)
			if pad.is_finite() and game.waiting.get(hero, INF) < .95:
				party.append(pad + Vector3.UP * 2.51)
		else:
			var at := hero.center()
			party.append(at)
			# A pirate boarding just outside one edge is easy to lose
			# when the other player is manning the opposite cannon.
			# Meet approaching guards gradually, never track a distant
			# landing or follow someone thrown over the side.
			for guard in trip.guards:
				if guard.state != Fighter.State.ACTIVE or not trip.active(guard):
					continue
				var way := guard.center() - at
				if absf(way.y) > 1.94 or way.length_squared() > 7.35 * 7.35:
					continue
				var weight := 1. - smoothstep(5.31,7.35,way.length())
				guests.append(at + way.limit_length(5.12) * weight)
	var aspect := get_viewport().get_visible_rect().size.aspect()
	var from := _at
	if not guests.is_empty():
		guests.append_array(party)
		var room := Framing.contain(_at,guests,view,fov,aspect,.68,Vector3(.055,.12,.065))
		from += ((room - _at) * (1. - exp(-19. * step))).limit_length(10. * step)
	var fit := Framing.contain(from,party,view,fov,aspect,.91,Vector3(.12,.18,.09))
	_at = _at.move_toward(fit, step * 34.0)


func _tilt() -> float:
	return 0.0


func _aim_yaw() -> float:
	var wanted: Variant = game.arena.get(&"camera_yaw")
	return wanted if wanted is float else _yaw


## How much of the picture the last thing out of the sky has claimed, 0..1.
var _surprise := 0.0
var _surprise_at := Vector3.ZERO


func _target(view: Basis, step: float) -> Vector3:
	var points := PackedVector3Array()
	var pads := PackedFloat32Array()
	var aspect := get_viewport().get_visible_rect().size.aspect()
	var border := BORDER_TIP if not game.entrance.spots.is_empty() else BORDER
	if game.clouds:
		border.x += game.clouds.side_room(step)
	var left := game.living()
	var people := left.filter(func(fighter: Fighter) -> bool: return not fighter.is_bot)
	if whom:
		people = [whom]
	elif game.mode.roams:
		# Who fell is still somewhere: on the way back home.
		people = game.fighters.filter(func(fighter: Fighter) -> bool: return not fighter.is_bot)
	var lead: Array = people if not people.is_empty() else left
	if lead.is_empty():
		_box(points, pads, game.arena.focus())
		return Framing.fit(points, pads, view, fov, aspect, border, nearest)
	# Whoever has gone over the edge is let go, unless there is nobody else to look at.
	var standing := lead.filter(func(fighter: Fighter) -> bool: return not _is_gone(fighter))
	if standing.is_empty():
		standing = left.filter(func(fighter: Fighter) -> bool: return not _is_gone(fighter))
	if standing.is_empty():
		standing = lead
	var middle := Vector3.ZERO
	for fighter: Fighter in standing:
		middle += held(fighter) / standing.size()
	points.append(middle)
	pads.append(0.9)
	for fighter: Fighter in lead:
		_weights[fighter] = move_toward(_weights.get(fighter, 1.0), 1.0 if standing.has(fighter) else 0.0, step * 2.5)
		if _weights[fighter] > 0.01:
			_add(points, pads, fighter, smoothstep(0.0, 1.0, _weights[fighter]), middle, step)
	# Only the distance between players can split an Adventure. A guard
	# or ticket on another coach should never peel a pair apart.
	var separate := game.mode is Expedition and not whom and lead.size() == 2
	if separate:
		apart = _depth(Framing.fit(points, pads, view, fov, aspect, border, nearest), middle, view)
	for point in game.mode.watch_from(whom):
		points.append(point)
		pads.append(1.4)
	_make_room(points, pads, middle, step)
	var alone := _depth(Framing.fit(points, pads, view, fov, aspect, border, nearest), middle, view)
	if not separate:
		apart = alone
	var reach := minf(maxf(BOT_REACH, alone + BOT_EXTRA), furthest)
	var others := left.filter(func(fighter: Fighter) -> bool: return not lead.has(fighter))
	others.sort_custom(func(a: Fighter, b: Fighter) -> bool:
		return a.center().distance_squared_to(middle) < b.center().distance_squared_to(middle))
	var full := false
	for fighter: Fighter in others:
		if _is_gone(fighter):
			_weights[fighter] = move_toward(_weights.get(fighter, 1.0), 0.0, step * 3.0)
			if _weights[fighter] > 0.01:
				_add(points, pads, fighter, smoothstep(0.0, 1.0, _weights[fighter]), middle, step)
			continue
		var with := points.duplicate()
		var with_pads := pads.duplicate()
		with.append(held(fighter))
		with_pads.append(1.1)
		var spot := Framing.fit(with, with_pads, view, fov, aspect, border, nearest)
		# Keep a bot that is already in the shot a little longer, so the edge never flickers.
		var limit: float = reach + 2.0 * _weights.get(fighter, 0.0)
		full = full or _depth(spot, middle, view) > limit
		var weight := float(_weights.get(fighter, 1.0))
		if game.mode is Expedition and full and (not _placed or fighter.center().distance_to(middle) > 14.):
			weight = minf(weight, 1.0 - smoothstep(14.,22.,fighter.center().distance_to(middle)))
		_weights[fighter] = move_toward(weight, 0.0 if full else 1.0, step * (2.2 if game.mode is Expedition else .9))
		if _weights[fighter] > 0.01:
			_add(points, pads, fighter, smoothstep(0.0, 1.0, _weights[fighter]), middle, step)
	var fitted := Framing.fit(points, pads, view, fov, aspect, border, nearest)
	return _lean(_steady(fitted, view), view, step)


## Something big came out of the sky close by: nobody should be flattened by what they could not see.
func _make_room(points: PackedVector3Array, pads: PackedFloat32Array, middle: Vector3, step: float) -> void:
	var at := game.surprises.watch() if game.surprises else Vector3.INF
	var near := at != Vector3.INF and at.distance_to(middle) < 11.0
	if near:
		_surprise_at = at
	_surprise = move_toward(_surprise, 1.0 if near else 0.0, step * (1.6 if near else 0.7))
	if _surprise > 0.01:
		points.append(middle.lerp(_surprise_at, smoothstep(0.0, 1.0, _surprise)))
		pads.append(1.7)


## Backs off as soon as it has to, but closes in only when there is something to gain.
func _steady(fitted: Vector3, view: Basis) -> Vector3:
	var spot := view.inverse() * fitted
	if not _placed:
		_wide = spot.z
	_wide = clampf(_wide, spot.z, spot.z + PATIENCE)
	spot.z = _wide
	return view * spot


func _add(points: PackedVector3Array, pads: PackedFloat32Array, fighter: Fighter, weight: float, middle: Vector3, step: float) -> void:
	var at := held(fighter)
	var velocity := fighter.velocity() if game.entrance.spots.is_empty() and not game.fallen.has(fighter) else Vector3.ZERO
	var other := game.mode.looks_at(fighter) if not fighter.is_bot else Vector3.INF
	if other != Vector3.INF:
		# Rather the far end of the shot than the one who aims it.
		at = at.lerp(other, 0.5)
		points.append(middle.lerp(other, weight))
		pads.append(3.0)
	velocity.y *= 0.25
	var wanted := (velocity * LOOK_AHEAD).limit_length(2.4)
	_ahead[fighter] = _ahead.get(fighter, Vector3.ZERO).lerp(wanted, 1.0 - exp(-3.0 * step))
	points.append(middle.lerp(at, weight))
	pads.append(1.2)
	points.append(middle.lerp(at + _ahead[fighter], weight))
	pads.append(0.9)


## Where the camera thinks somebody is: never further out than just past the edge of the arena.
func held(fighter: Fighter) -> Vector3:
	if game.fallen.has(fighter) and game.mode.home_of(fighter) != Vector3.INF:
		return game.mode.home_of(fighter)
	var area := game.arena.focus().grow(0.8 if fighter.is_bot else 3.8)
	var at := fighter.center()
	if game.entrance.spots.has(fighter):
		at = game.entrance.spots[fighter].origin + Vector3.UP * 0.85
	return at.clamp(Vector3(area.position.x, game.arena.focus().position.y - 1.0, area.position.z), area.end + Vector3.UP * 3.0)


func _is_gone(fighter: Fighter) -> bool:
	return game.entrance.spots.is_empty() and not (game.fallen.has(fighter) and game.mode.roams) and fighter.center().y < game.arena.focus().position.y - 0.9 and fighter.velocity().y < -2.0


func _lean(fitted: Vector3, view: Basis, step: float) -> Vector3:
	_star_time -= step
	# Watch the loser sail over the edge, not all the way down: the winner is the next thing to see.
	var wanted := (0.72 if game.phase == Match.Phase.FIGHT else 0.88) if _star and _star_time > 0.0 and not _is_gone(_star) else 0.0
	_star_pull = lerpf(_star_pull, wanted, 1.0 - exp(-(5.0 if wanted > 0.0 else 2.2) * step))
	if _star == null or _star_pull < 0.01:
		return fitted
	var area := game.arena.focus().grow(1.0)
	var at := _star.center().clamp(area.position, area.end + Vector3.UP * 3.0)
	var close := at + view.z * 8.6 + view.y * 0.5
	return fitted.lerp(close, _star_pull)


## Critically damped springs, worked out in camera space so in-and-out has its own pace.
func _follow(target: Vector3, view: Basis, step: float) -> void:
	if step <= 0.0:
		return
	var inverse := view.inverse()
	var from := inverse * _at
	var to := inverse * target
	var speed := inverse * _speed
	var hurry := 0.55 if _star_pull > 0.05 else 1.0
	for axis in 3:
		var settle := SETTLE_SIDE
		if axis == 2:
			settle = SETTLE_OUT if to.z > from.z else SETTLE_IN
		var omega := 4.0 / (settle * hurry * 2.0)
		var gap := from[axis] - to[axis]
		# A spring's top speed grows with the distance. Past this it only takes longer.
		omega = minf(omega, TOP_SPEED * 2.7 / maxf(absf(gap), 0.1))
		var decay := exp(-omega * step)
		var temp := (speed[axis] + omega * gap) * step
		speed[axis] = (speed[axis] - omega * temp) * decay
		from[axis] = to[axis] + (gap + temp) * decay
	_at = view * from
	_speed = view * speed


func _react(view: Basis, step: float) -> void:
	var level: float = [0.0, 0.5, 1.0][Settings.values.shake]
	_shake = maxf(0.0, _shake - step * 2.6)
	_shake_time += step
	# In steps of a 60th at most: one long frame would throw the spring, and the view, into the sky.
	var parts := maxi(ceili(minf(step, 0.25) * 60.0 - 0.01), 1)
	var bit := minf(step, 0.25) / parts
	for part in parts:
		_kick_speed += (-_kick * 260.0 - _kick_speed * 26.0) * bit
		_kick += _kick_speed * bit
	var amount := _shake * _shake * level
	var t := _shake_time
	# Two slow sines per axis, not noise: it reads as a thump and not as a blur.
	var sway := Vector3(sin(t * 47.0) + 0.5 * sin(t * 83.0), sin(t * 53.0 + 1.0) + 0.5 * sin(t * 91.0), 0) * 0.16 * amount
	var roll := sin(t * 41.0) * 0.012 * amount
	global_transform = Transform3D(view * Basis(Vector3.BACK, roll), _at + view * sway + _kick * level)
	if game.entrance.is_sweeping():
		global_transform = game.entrance.shoot(global_transform, reach)


func _on_hit(target: Fighter, by: Fighter, _move: StringName, power: float, point: Vector3, direction: Vector3) -> void:
	var ours := _is_mine(target) or by != null and _is_mine(by)
	var s := clampf((power - 4.0) / 11.0, 0.0, 1.0)
	var near := 1.0 if ours else 0.3 * _closeness(point)
	if s > 0.12:
		jolt((0.22 + 0.6 * s) * near)
		_kick_speed += direction.normalized() * (0.8 + 3.2 * s) * near


func _closeness(point: Vector3) -> float:
	var best := 99.0
	for fighter in game.living() if game else []:
		if _is_mine(fighter):
			best = minf(best, fighter.center().distance_to(point))
	return 0.5 if best == 99.0 else clampf(1.4 - best / 10.0, 0.25, 1.0)


func _is_mine(fighter: Fighter) -> bool:
	return fighter == whom if whom else not fighter.is_bot


func _depth(spot: Vector3, middle: Vector3, view: Basis) -> float:
	return (middle - spot).dot(-view.z)


func _box(points: PackedVector3Array, pads: PackedFloat32Array, area: AABB) -> void:
	for corner in 8:
		points.append(area.get_endpoint(corner))
		pads.append(0.0)
