extends RefCounted
## Read the exchange, without changing a single fighting input or aim. We keep a
## shoulder view for a moment after contact. A rear attack gets a short signal
## even if the player chooses to keep looking somewhere else.

const RANGE := 5.3
const REMEMBER := 0.80
const SHOULDER := deg_to_rad(46.0)
const HIGH := deg_to_rad(6.5)

var rival: Fighter
var warning := 0.0
var hard := false
var direction := Vector2.DOWN
var pitch := 0.0
var blend := 0.0
var _left := 0.0
var _side := 0.0
var _rate := 0.0
var _pulse := 0.0
var _relative := Vector3.ZERO


func clear(cut := true) -> void:
	rival = null
	_left = 0.0
	_pulse = 0.0
	_side = 0.0
	_rate = 0.0
	# A grab or a KO ends the warning immediately. Only a camera cut
	# should drop six degrees of elevation in one frame.
	if cut:
		pitch = 0.0
	warning = 0.0
	blend = 0.0


## Evaluate the wind-up continuously. Someone may charge around a corner
## after it started, or abandon it by jumping behind a wall.
func read(game: Match, me: Fighter, view: Camera3D, step: float) -> void:
	if game.phase != Match.Phase.FIGHT or me.state != Fighter.State.ACTIVE or me.is_bot:
		clear(false)
		return
	_left = maxf(0.0, _left - step)
	_pulse = maxf(0.0, _pulse - step)
	var best := INF
	var danger := INF
	var picked: Fighter
	var moving := me.strikes.is_quick() or me.strikes.windup > 0.0 or me.strikes.guarding or me.grip.is_reaching()
	var from := me.center()
	var face := me.forward()
	var keep := false
	for other in game.fighters:
		if other == me or other.state != Fighter.State.ACTIVE or game.fallen.has(other) or me.is_ally(other):
			continue
		var striking := other.strikes.is_quick() or other.strikes.windup > 0.0
		if not striking and not moving and other != rival:
			continue
		var to := other.center() - from
		if absf(to.y) > 1.9 or to.length_squared() > RANGE * RANGE:
			continue
		var flat := Vector3(to.x, 0, to.z)
		var far := flat.length()
		if far < 0.16:
			continue
		var way := flat / far
		var across := way.dot(face)
		var toward := -way.dot(other.forward())
		var charges := other.strikes.windup > 0.0 or other.strikes.move in [&"dash", &"dropkick", &"haymaker"]
		var reach := 4.65 if charges else 2.5
		var incoming := striking and toward > 0.58 and far <= reach
		var engaged := moving and across > 0.18 and far < 3.65
		if not (incoming or engaged or other == rival):
			continue
		var eye := from + Vector3.UP * 0.28
		if not me.driver.look(eye, eye + to, Layers.WORLD).is_empty():
			continue
		if other == rival:
			keep = true
		if incoming and (across < -0.15 or not view.is_position_in_frustum(other.center())):
			var urgency := far - (1.25 if charges else 0.0)
			if urgency < danger:
				danger = urgency
				hard = charges
				_relative = way
				_pulse = 0.19
		if not (engaged or incoming):
			continue
		# Prefer the animal we're already trading blows with. Merely crossing
		# the camera or standing next to a teammate never steals its focus.
		var score := far - 1.15 * across - (1.2 if other == rival else 0.0) - (0.5 if engaged else 0.0)
		if score < best:
			picked = other
			best = score
	if picked:
		if picked != rival:
			_side = 0.0
		rival = picked
		_left = REMEMBER
	elif _left <= 0.0 or not keep:
		rival = null
		_left = 0.0
	warning = move_toward(warning, 1.0 if _pulse > 0.0 else 0.0, (15.0 if _pulse > 0.0 else 7.0) * step)
	if warning > 0.0:
		var back := view.global_basis.z.slide(Vector3.UP).normalized()
		direction = Vector2(_relative.dot(Vector3.UP.cross(back)), _relative.dot(back)).normalized()


## A bounded, damped correction. Either stick can veto it: a manual look
## stops it immediately, and committed travel hands the lead back to running.
func pan(me: Fighter, yaw: float, step: float, swing: float, allowed: bool, running: float) -> float:
	var weight := 0.0
	var turn := 0.0
	if not allowed or swing <= 0.0:
		_rate = 0.0
	elif rival and _left > 0.0 and not me.grip.is_busy():
		var to := rival.center() - me.center()
		var off := angle_difference(yaw, atan2(-to.x, -to.z))
		if _side == 0.0 or (absf(off) < 2.4 and absf(off) > 0.32):
			_side = signf(off) if absf(off) > 0.075 else (1.0 if me.seat == 0 else -1.0)
		# A rival passing directly behind us mustn't reverse a turn in progress.
		if absf(off) >= 2.4:
			off = _side * absf(off)
		weight = smoothstep(0.0, 0.40, _left) * (1.0 - 0.85 * running)
		# Straight down a wind-up, one round head hides the other. Open
		# the angle for the person throwing that punch, then hold still.
		var spread := deg_to_rad(23.0) if me.strikes.windup > 0.0 or me.strikes.is_quick() else 0.0
		var error := off * _side - clampf(off * _side, spread, SHOULDER) if absf(off) < 2.4 else absf(off) - SHOULDER
		turn = _side * clampf(2.1 * error, -swing * 0.27, swing * 0.27)
	blend = move_toward(blend, weight, step * (5.5 if weight > blend else 3.8))
	pitch = lerpf(pitch, HIGH * blend * minf(1.0, swing * 0.25), 1.0 - exp(-6.0 * step))
	_rate = lerpf(_rate, turn * blend, 1.0 - exp(-9.0 * step))
	return _rate * step
