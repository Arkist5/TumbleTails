class_name FollowCamera
extends FightCamera
## A camera for one person. It keeps its distance, goes where they go, and they turn it themselves. Left alone
## it swings round behind whoever is running. Foreground softens scenery that gets in the way.

## Looking up or down by hand stays between these.
const LOWEST := deg_to_rad(4.0)
const HIGHEST := deg_to_rad(62.0)
## The middle of the picture, above the middle of the animal.
const OVER := 0.55
const SETTLE := 0.07
const SETTLE_UP := 0.16
## Seconds after a hand was on the camera before it swings by itself again.
const HANDS_OFF := 1.1
## Small changes of distance keep the eye out of solid props. Closer than
## this, a character can fill a whole view and cover their opponent.
const TUCK := 17.0
const UNTUCK := 3.0
const UNTUCK_WAIT := 0.22
const CLOSEST := 6.2
const BODY := 0.72
const HIGHER := [deg_to_rad(6.0), deg_to_rad(12.0), deg_to_rad(17.5)]
## Seconds for the way back home after a fall.
const GLIDE := 0.9
## A cloud arrives after .9 seconds. Let its rider see the fight first.
const LIFT_OFF := 0.74
const LAND := 0.42
const PERCH := deg_to_rad(38.0)

var yaw := 0.0
var tilt := 0.0
## Half a screen is narrow, so there it stands a little further back.
var roomier := 1.0
## Where it stands now, in metres from the animal.
var boom := 9.0
## Share of the wanted distance a wall has left it, for tests.
var squeezed := 1.0
var duel := preload("res://front/camera/duel.gd").new()

var _court := RoyalLens.new()
var _pivot := Vector3.ZERO
var _lift := 0.0
var _alone := 9.0
var _nudge := Vector2.ZERO
var _free := 0.0
var _behind := false
var _glide := 1.0
var _glide_from := Vector3.ZERO
var _glide_yaw := 0.0
var _was_down := false
var _aiming := 0.0
var _aim_at := Vector3.ZERO
var _ball := SphereShape3D.new()
var _ask := PhysicsShapeQueryParameters3D.new()
var _watching := false
var _change := 1.0
var _start := Vector3.ZERO
var _pitch := 0.0
var _lens := 50.0
var _loft := Vector3.ZERO
var _rise := 0.0
var _over := 0.0
var _linger := 0.0
var _blocked := 0.0
var _welcome := 0.0
var _under := 0.0
var _flank := 0.0
var _sweep := 0.0
var _flank_rate := 0.0


static func is_wanted(setup: MatchSetup) -> bool:
	return Settings.lineup.camera == 0 and setup.people.size() in [1, 2]


static func behind(facing: float) -> float:
	return wrapf(facing + PI, -PI, PI)


func _ready() -> void:
	super()
	_ball.radius = BODY
	_ask.shape = _ball
	_ask.collision_mask = Layers.WORLD
	game.phase_changed.connect(func(phase: Match.Phase) -> void:
		if phase == Match.Phase.INTRO or phase == Match.Phase.COUNT and game.round_number > 1:
			cut())
	game.returned.connect(func(fighter: Fighter) -> void:
		if fighter == whom:
			_behind = true)


## Swing round to behind the animal.
func recentre() -> void:
	_behind = true
	_alone = 0.0
	_lift = 0.0


func _input(event: InputEvent) -> void:
	# Two fingers on a trackpad, or a mouse with its right button held. Only for whoever is on the keyboard.
	var device := _device()
	if device == null or device.is_pad() or get_tree().paused or _watching:
		return
	if event is InputEventPanGesture:
		_nudge += event.delta * 0.045
	elif event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_RIGHT:
		_nudge += event.relative * 0.006


func _process(delta: float) -> void:
	if game == null or game.arena == null or whom == null:
		return
	if _last_shot():
		return
	var royal := game.arena as RoyalCourt
	var step := minf(Tempo.real(delta), 0.1) if not get_tree().paused else 0.0
	var dials := Settings.follow
	if not _placed:
		_placed = true
		_court.reset()
		yaw = behind(whom.facing)
		_lift = 0.0
		_behind = false
		duel.clear()
		_nudge = Vector2.ZERO
		_watching = false
		_change = 1.0
		_free = 0.0
		tilt = deg_to_rad(dials.tilt)
		fov = dials.wide
		_pivot = _wanted()
		_glide = 1.0
		_was_down = game.fallen.has(whom)
		_alone = 9.0
		_aiming = 0.0
		_clear_lift()
		_welcome = 0.0
		boom = dials.far * roomier
		if game.arena is SnowGlobe:
			boom += SnowGlobe.STEP_BACK
		if royal:
			boom = _court.arm(boom)
		_at = _pivot + Basis.from_euler(Vector3(-tilt, yaw, 0)).z * boom
	# A castle always has a known home. Everywhere else, a respawn spot is
	# picked at the instant of return, sometimes after the floor has moved.
	# Never ask for a second roll or follow the discarded body.
	var watch := game.fallen.has(whom) and not game.mode.home_of(whom).is_finite()
	if _watching != watch:
		_change_view(watch)
	if watch:
		_overlook(step)
		return
	_change = minf(1.0, _change + step / LAND)
	var settle := smoothstep(0.0, 1.0, _change)
	fov = lerpf(_lens, dials.wide, settle)
	if royal:
		_court.step(royal,whom,step)
		fov = game.entrance.lens(minf(80.,fov+2.))
	_turn(dials, step)
	tilt = lerpf(_pitch, tilt, settle)
	_go(step)
	_look_over(step)
	var view := Basis.from_euler(Vector3(-tilt, yaw, 0))
	var wanted: float = dials.far * roomier
	if game.arena is SnowGlobe:
		wanted += SnowGlobe.STEP_BACK
	if royal:
		wanted = _court.arm(wanted)
	# All four safe arrival pads must fit on a narrow half-screen. An
	# opponent can still drive the returning player to the opposite end.
	if _welcome > 0.0:
		var aspect := maxf(0.4, get_viewport().get_visible_rect().size.aspect())
		# At a narrow aspect ratio, moving far enough back would put the
		# controller in charge of a speck. Widen just for the arrival.
		var room := maxf(19.0, wanted + 8.0)
		var lens := rad_to_deg(2.0 * atan(7.4 / (aspect * room)))
		fov = lerpf(fov, maxf(fov, minf(84.0, lens)), _welcome)
		var far := 7.4 / (tan(deg_to_rad(fov) * 0.5) * aspect)
		wanted = lerpf(wanted, clampf(far, wanted, room + 1.5), _welcome)
	_reach_out(view, wanted, step)
	_at = _pivot + view.z * boom
	if royal:
		_at.y += _court.extra(_welcome,_lift,boom)
		var orbit: bool = _alone>HANDS_OFF and not _behind and _glide>=1. and dials.swing>.0 \
				and _aiming==.0 and absf(_lift)<.11 and _welcome<.43 and not game.fallen.has(whom)
		var wide := get_viewport().get_visible_rect().size.aspect()
		_at = _court.compose(_at,view,fov,wide,royal.king,whom,orbit,step)
	if _aiming > 0.0:
		var both := PackedVector3Array([_pivot, _aim_at])
		var fitted := Framing.fit(both, PackedFloat32Array([1.6, 3.0]), view, fov, get_viewport().get_visible_rect().size.aspect(), BORDER, dials.far)
		_at = _at.lerp(fitted, smoothstep(0.0, 1.0, _aiming))
	reach = boom
	_at = _lean(_at, view, step)
	if _change < 1.0:
		_at = _start.lerp(_at, settle)
	_react(view, step)


func _change_view(watch: bool) -> void:
	duel.clear()
	_clear_lift()
	_watching = watch
	_start = _at
	_pitch = tilt
	_lens = fov
	_change = 0.0
	_nudge = Vector2.ZERO
	_aiming = 0.0
	_glide = 1.0
	_was_down = watch
	if not watch:
		_pivot = _wanted()
		boom = Settings.follow.far * roomier
		_alone = HANDS_OFF
		_behind = true


## Watch everyone still playing, including the bots. Keep the same compass
## heading through the lift so aiming a fish never changes direction mid-throw.
func _overlook(step: float) -> void:
	var points := PackedVector3Array()
	var pads := PackedFloat32Array()
	for fighter in game.fighters:
		if game.fallen.has(fighter) or _is_gone(fighter):
			continue
		points.append(held(fighter))
		pads.append(1.65)
	for point in game.mode.watch_points():
		if point.is_finite():
			points.append(point)
			pads.append(1.5)
	if points.is_empty():
		_box(points, pads, game.arena.focus())
	var view := Basis.from_euler(Vector3(-PERCH, yaw, 0))
	var aspect := maxf(get_viewport().get_visible_rect().size.aspect(), 0.5)
	var lens := clampf(Settings.follow.wide, 47.0, 57.0)
	var border := Vector3(0.15, 0.29, 0.17)
	var aside := 0.0
	if game.clouds:
		# When split, the shared camera is already advancing side_room.
		var room := game.clouds.side_room(step if self == game.camera else 0.0)
		if not game.waiting.has(whom) and not whom.is_bot:
			# One rider per view. Give the throw buttons their outside edge
			# without an equally big empty space along the split.
			var width := maxf(0.82, aspect)
			border.x = minf(0.44, (0.30 + 0.31 * room) / width)
			aside = (0.18 if whom.seat == 0 else -0.18) / width
	var goal := Framing.fit(points, pads, view, lens, aspect, border, 12.0, aside)
	var hurry := 6.0 if (goal - _loft).dot(view.z) >= 0.0 else 3.8
	_loft = goal if _change == 0.0 else _loft.lerp(goal, 1.0 - exp(-step * hurry))
	_change = minf(1.0, _change + step / LIFT_OFF)
	var amount := smoothstep(0.0, 1.0, _change)
	tilt = lerpf(_pitch, PERCH, amount)
	fov = lerpf(_lens, lens, amount)
	view = Basis.from_euler(Vector3(-tilt, yaw, 0))
	_at = _lean(_start.lerp(_loft, amount), view, step)
	reach = (_at - points[0]).dot(view.z)
	_nudge = Vector2.ZERO
	_react(view, step)


func _device() -> Device:
	if game == null or game.players == null or whom == null or whom.is_bot or whom.seat >= game.players.seats.size():
		return null
	return game.players.seats[whom.seat]


func _wanted() -> Vector3:
	var target := held(whom)
	# In Adventure the track, sea and chasm sit well below the floor.
	# Follow the last part of a spill before the flight to the checkpoint.
	if game.mode is Expedition and not game.fallen.has(whom) and game.entrance.spots.is_empty():
		var area := game.arena.focus()
		var here := whom.center()
		# A personal camera can stay with a horizontal throw past the
		# shared play area. No other player has to fit inside this pane.
		var limits := area.grow((game.mode as Expedition).follow_margin)
		target.x = clampf(here.x,limits.position.x,limits.end.x)
		target.z = clampf(here.z,limits.position.z,limits.end.z)
		target.y = minf(target.y, maxf(area.position.y - 3.45, here.y))
	return target + Vector3.UP * OVER


# ---- Turning ----------------------------------------------------------------------------

func _turn(dials: Dictionary, step: float) -> void:
	var device := _device()
	var look := device.look.limit_length() if device else Vector2.ZERO
	if device and device.recentre:
		device.recentre = false
		recentre()
	# Gentle near the middle of the stick, full speed at the edge.
	look *= look.length()
	var speed: float = dials.turn * deg_to_rad(32.0)
	var by: Vector2 = look * speed * step + _nudge * (dials.turn / 5.0)
	_nudge = Vector2.ZERO
	yaw -= by.x
	_lift += by.y * 0.55
	_alone += step
	if by.length() > 0.0001:
		_alone = 0.0
		_behind = false
	var target := game.mode.looks_at(whom)
	duel.read(game, whom, self, step)
	var run := whom.velocity()
	run.y = 0.0
	var pace := smoothstep(1.2, 5.0, run.length()) if whom.intent.move.length() > 0.3 else 0.0
	var auto_turn := _alone > HANDS_OFF and not _behind and target == Vector3.INF and not game.fallen.has(whom)
	yaw += duel.pan(whom, yaw, step, dials.swing, auto_turn, pace)
	_aiming = move_toward(_aiming, 1.0 if target != Vector3.INF else 0.0, step * 1.6)
	if target != Vector3.INF:
		_aim_at = target if _aiming < 0.1 else _aim_at.lerp(target, 1.0 - exp(-8.0 * step))
		var way := _pivot - target
		if _alone > HANDS_OFF:
			_ease_to(atan2(way.x, way.z), 3.0, step)
	elif _behind:
		_ease_to(behind(whom.facing), 7.0, step)
		if absf(angle_difference(yaw, behind(whom.facing))) < 0.05:
			_behind = false
	elif auto_turn and not whom.is_limp() and game.arena is RoyalCourt:
		yaw = _court.heading(whom,yaw,dials.swing,step)
	elif auto_turn and not whom.is_limp() and game.arena is SnowGlobe:
		yaw += (game.arena as SnowGlobe).turn_for(whom, yaw) * dials.swing * 0.34 * step
	elif auto_turn and not whom.is_limp() and pace > 0.0:
		# Nothing for straight ahead and nothing for straight at the camera, most for sideways.
		var off := angle_difference(yaw, atan2(-run.x, -run.z))
		yaw += sin(off) * dials.swing * 0.3 * pace * step * (1.0 - duel.blend)
	yaw = wrapf(yaw, -PI, PI)
	var base := _court.elevation(dials.tilt) if game.arena is RoyalCourt else deg_to_rad(dials.tilt)
	_lift = clampf(_lift, LOWEST - base, HIGHEST - base)
	tilt = minf(HIGHEST, base + _lift + duel.pitch)


func _ease_to(wanted: float, rate: float, step: float) -> void:
	yaw += angle_difference(yaw, wanted) * (1.0 - exp(-rate * step))


# ---- Going along ------------------------------------------------------------------------

func _go(step: float) -> void:
	var to := _wanted()
	var down := game.fallen.has(whom)
	if down and not _was_down:
		# Who fell comes back at home, so the camera goes ahead.
		_glide = 0.0
		_glide_from = _pivot
		_glide_yaw = yaw
	_welcome = move_toward(_welcome, 1.0 if down else 0.0, step * (1.4 if down else 1.85))
	_was_down = down
	if _glide < 1.0:
		_glide = minf(_glide + step / GLIDE, 1.0)
		var t := smoothstep(0.0, 1.0, _glide)
		_pivot = _glide_from.lerp(to, t)
		var middle := game.mode.return_look(whom) - to
		yaw = lerp_angle(_glide_yaw, atan2(-middle.x, -middle.z), t)
		return
	var flat := 1.0 - exp(-step / lerpf(SETTLE, 0.21, _welcome))
	var delay := SETTLE_UP
	if game.mode is Expedition and not down:
		var spill := smoothstep(.64,1.83,game.arena.focus().position.y-to.y+OVER)
		delay = lerpf(SETTLE_UP,.088,spill)
	var up := 1.0 - exp(-step / delay)
	_pivot = Vector3(lerpf(_pivot.x, to.x, flat), lerpf(_pivot.y, to.y, up), lerpf(_pivot.z, to.z, flat))


func _clear_lift() -> void:
	_rise = 0.0
	_over = 0.0
	_linger = 0.0
	_blocked = 0.0
	_under = 0.
	_flank = 0.
	_sweep = 0.
	_flank_rate = 0.


## Try looking over a wall before relying on the cutaway. Probe from the
## ordinary pitch, so finding a clear line high up never makes us bob.
func _look_over(step: float) -> void:
	var lift := 0.0
	var under := false
	if _alone > HANDS_OFF and _glide >= 1.0 and _aiming == 0.0 and _welcome == 0.0 and Settings.follow.swing > 0.0:
		var space := whom.get_world_3d().direct_space_state
		var to := whom.center() + Vector3.UP * 0.30
		var query := PhysicsRayQueryParameters3D.create(_spot(tilt), to, Layers.WORLD)
		if not space.intersect_ray(query).is_empty():
			for climb: float in HIGHER:
				if tilt + climb > HIGHEST:
					break
				query.from = _spot(tilt + climb)
				if space.intersect_ray(query).is_empty():
					lift = climb
					break
			under = lift == 0. and game.mode is CastleMode
	_skirt(step, under)
	_blocked = _blocked + step if lift > 0.0 else 0.0
	_linger -= step
	if _blocked >= 0.07 and lift >= _over:
		_linger = 0.25
		_over = lift
	elif _linger <= 0.0:
		_over = lift if _blocked >= 0.07 else 0.0
	var amount := deg_to_rad(48.0 if _over > _rise else 23.0)
	_rise = move_toward(_rise, _over, amount * step)
	tilt = minf(HIGHEST, tilt + _rise)


## At the very foot of the cake wall no reasonable pitch can see the
## field. The cutaway works immediately. If the player stays here, ease
## round the nearer end of the wall. No tug on a look, run, aim or duel.
func _skirt(step: float, under: bool) -> void:
	if not under or duel.blend > .12 or _behind or not whom.is_grounded() or whom.velocity().length_squared() > 13.:
		# Once clear, coast a few degrees. A manual look or a change
		# of target takes control immediately, even in this short tail.
		if _flank_rate != 0. and _alone > HANDS_OFF and _aiming == 0. and _welcome == 0. and not _behind and Settings.follow.swing > 0.:
			_flank_rate = move_toward(_flank_rate, 0., deg_to_rad(240.) * step)
			yaw = wrapf(yaw + _flank_rate * step, -PI, PI)
		else:
			_flank_rate = 0.
		_flank = 0.
		_sweep = 0.
		_under = .0
		return
	_under += step
	if _under < .28:
		return
	if _flank == .0:
		var space := whom.get_world_3d().direct_space_state
		var to := whom.center() + Vector3.UP * .30
		var query := PhysicsRayQueryParameters3D.create(_pivot, to, Layers.WORLD)
		# Choose a side once. Even standing still, the head moves by a
		# few inches, so choosing it again each frame can alternate ends.
		for angle: float in [18., 34., 51., 71., 90., 109.]:
			for side: float in [1., -1.]:
				var turn := yaw + deg_to_rad(angle * side)
				query.from = _pivot + Basis.from_euler(Vector3(-tilt, turn, 0)).z * boom
				if space.intersect_ray(query).is_empty():
					_flank = side
					break
			if _flank != .0:
				break
		if _flank == .0:
			_under = .0
			return
	var pace := deg_to_rad(minf(56., Settings.follow.swing * 14.))
	var turn := minf(deg_to_rad(112.) - _sweep, pace * smoothstep(.28,.52,_under) * step)
	_sweep += turn
	_flank_rate = _flank * turn / maxf(step,.00001)
	yaw = wrapf(yaw + _flank * turn, -PI, PI)


func _spot(angle: float) -> Vector3:
	return _pivot + Basis.from_euler(Vector3(-angle, yaw, 0)).z * boom


## Smooth both ways, even when something rises up between us. The old
## one-frame wall snap could travel eight metres in a sixtieth of a second.
func _reach_out(view: Basis, wanted: float, step: float) -> void:
	var room := wanted
	if _glide >= 1.0 and _aiming < 0.5:
		room = _room(view, wanted)
	squeezed = minf(1.0, room / wanted)
	if room != wanted:
		_free = 0.0
		boom = move_toward(boom, lerpf(boom, room, 1.0 - exp(-TUCK * step)), 12.0 * step)
	else:
		_free += step
		if _free > UNTUCK_WAIT:
			boom = lerpf(boom, room, 1.0 - exp(-UNTUCK * step))


func _room(view: Basis, wanted: float) -> float:
	var space := whom.get_world_3d().direct_space_state
	_ask.transform.origin = _pivot + view.z * wanted
	if space.intersect_shape(_ask, 1).is_empty():
		return wanted
	# Prefer the side of the wall we're on. Test a little further back,
	# too, in case a ledge has come right up behind the animal.
	var side := 1.0 if boom > wanted + 0.18 else -1.0
	for i in range(1, 7):
		for offset in [side, -side]:
			var spot := wanted + float(offset) * i * 0.55
			if spot >= minf(CLOSEST, wanted):
				_ask.transform.origin = _pivot + view.z * spot
				if space.intersect_shape(_ask, 1).is_empty():
					return spot
	return wanted
