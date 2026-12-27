class_name MotionWits
extends RefCounted
## What an animal has noticed and how it feels about everything: where its head and eyes go, and its face.
## Blows, knockouts and hits still set the skin's mood themselves; this is the face underneath.

const NEAR := 7.0
## Moments in the arena close enough to jump at.
const CLOSE := 3.0
## Only someone close to the arc of a wind-up reads it as a threat.
const REACH := 4.2
const PROUD := 1.44
const PARRY := 0.78

var angry := 0.0
var pleased := 0.0
var alarm := 0.0
var loaded := false
var proud := 0.0
var parried := 0.0

var _f: Fighter
var _flavour: MotionFlavour
var _who: Fighter
var _spot := Vector3.ZERO
var _left := 0.0
var _weight := 0
var _shoulder := 0.0


func setup(fighter: Fighter, flavour: MotionFlavour) -> void:
	_f = fighter
	_flavour = flavour
	forget()


func forget() -> void:
	_who = null
	_left = 0.0
	_weight = 0
	angry = 0.0
	pleased = 0.0
	_clear_reaction()


func _clear_reaction() -> void:
	alarm = 0.0
	loaded = false
	proud = 0.0
	parried = 0.0


## Something worth a look. Heavier things win; the same weight again replaces what was there.
func notice(what: Variant, seconds: float, weight: int) -> void:
	if _left > 0.0 and weight < _weight:
		return
	_who = what as Fighter if what is Fighter else null
	if _who:
		_spot = _who.center() + Vector3.UP * 0.35
	elif what is Vector3:
		_spot = what
	else:
		return
	_left = seconds
	_weight = weight
	_shoulder = 0.0


func step(dt: float) -> void:
	_left = maxf(0.0, _left - dt)
	angry = maxf(0.0, angry - dt)
	pleased = maxf(0.0, pleased - dt)
	alarm = maxf(0.0, alarm - dt)
	proud = maxf(0.0, proud - dt)
	parried = maxf(0.0, parried - dt)


## Where to look: at what was noticed, or else at `usual`.
func look(usual: Vector3) -> Vector3:
	if _left <= 0.0:
		return usual
	if _who:
		if not is_instance_valid(_who) or not _who.is_inside_tree():
			_left = 0.0
			return usual
		if _who.state != Fighter.State.OUT:
			_spot = _who.center() + Vector3.UP * 0.35
		if _weight >= 3:
			# When the hitter is behind, look over one shoulder. Keep that
			# side until the rival comes into view to avoid a 116 degree snap.
			var eye := _f.center() + Vector3.UP * 0.35
			var gap := _spot - eye
			if gap.dot(_f.forward()) < 0.0:
				if _shoulder == 0.0:
					_shoulder = 1.0 if gap.dot(_f.left()) >= 0.0 else -1.0
				return eye + _f.left() * _shoulder * Vector2(gap.x, gap.z).length() + Vector3.UP * gap.y
			_shoulder = 0.0
	return _spot


func on_hit(target: Fighter, by: Fighter, power: float) -> void:
	if target == _f:
		_clear_reaction()
		if by and by != _f:
			notice(by, 1.7, 3)
			angry = 2.2
		pleased = 0.0
	elif by == _f and power > 7.0:
		pleased = maxf(pleased, 0.7)


## A curious double take at the raised paw. If they keep winding up, brace.
## The two rays for a whole charge happen on the signals, never per tick.
func on_charging(by: Fighter, full: bool) -> void:
	if by == _f or _f.is_ally(by) or _f.state != Fighter.State.ACTIVE or not by.is_inside_tree():
		return
	var eye := _f.center() + Vector3.UP * 0.35
	var to := by.center() + Vector3.UP * 0.35 - eye
	if to.length_squared() > REACH * REACH or absf(to.y) > 1.7:
		return
	var way := to.normalized()
	if by.forward().dot(-way) < 0.55 or _f.forward().dot(way) < -0.23:
		return
	if not _f.driver.look(eye, eye + to).is_empty():
		return
	_clear_reaction()
	loaded = full
	alarm = 0.54 if full else Tuning.HAYMAKER_FULL + 0.08
	notice(by, alarm + 0.2, 3)


func on_thrown(by: Fighter, target: Node3D, _power: float) -> void:
	if by != _f or not target is Fighter or _f.is_ally(target) or target == _f:
		return
	_clear_reaction()
	proud = PROUD
	notice(target, PROUD, 3)


func on_blocked(by: Fighter, perfect: bool) -> void:
	_clear_reaction()
	if perfect:
		parried = PARRY
	if by:
		notice(by, PARRY, 3)


## Small changes to a loose stance only. Never move a paw during an attack,
## a block or a grab, or give a fighter extra time before it can act.
func posture(c: PackedVector3Array, speed: float) -> void:
	if alarm > 0.0:
		var weight := smoothstep(0.0, 0.16, alarm) * (1.0 if loaded else 0.44)
		c[MotionRig.TORSO].x -= 12.0 * weight
		c[MotionRig.HEAD] += Vector3(4.0, 0.0, -10.0 if not loaded else 3.0) * weight
		c[MotionRig.ARM_L] += Vector3(28.0, 16.0, 18.0) * weight
		c[MotionRig.ARM_R] += Vector3(21.0, 19.0, 13.0) * weight
	elif proud > 0.0 or parried > 0.0:
		# Chin first, then the shoulder comes up to meet it.
		var left := maxf(proud, parried)
		var lift := smoothstep(0.0, 0.25, left) * (1.0 - smoothstep(2.0, 5.0, speed))
		var side := 1.0 if _f.animal % 2 == 0 else -1.0
		c[MotionRig.TORSO] += Vector3(-8.0, -6.0 * side, -4.0 * side) * lift
		c[MotionRig.HEAD] += Vector3(-7.0, 5.0 * side, 12.0 * side) * lift
		c[MotionRig.ARM_L if side > 0.0 else MotionRig.ARM_R] += Vector3(-8.0, 16.0, 32.0) * lift


func on_knocked_out(target: Fighter, by: Fighter) -> void:
	if target == _f:
		forget()
		return
	if by == _f:
		pleased = 1.6
	if _sees(target.center()):
		notice(target, 1.2, 1)


func on_fell_out(who: Fighter, by: Fighter, last_seen: Vector3) -> void:
	if who == _f:
		return
	if by == _f:
		pleased = 2.0
	if _sees(last_seen):
		notice(last_seen, 1.5, 2)


func _sees(at: Vector3) -> bool:
	return at.distance_squared_to(_f.global_position) < NEAR * NEAR


## The face for what is going on right now.
func feeling(motion: Motion) -> StringName:
	var clip := motion.clip()
	if clip:
		if not clip.faces.is_empty():
			return clip.face_at(motion.clip_time())
		var called := motion.playing()
		if called.begins_with("victory"):
			return _flavour.wins
		match called:
			&"haymaker", &"dropkick", &"throw_forward", &"throw_up", &"throw_back": return &"roar"
			&"punch", &"dash", &"kick", &"headbutt", &"knee", &"roll", &"climb": return &"effort"
			&"up_front", &"up_back": return &"queasy"
			&"land_heavy": return &"effort"
	match motion.base:
		Motion.Base.LIMP, Motion.Base.HELD: return &"scared"
		Motion.Base.HANG: return &"effort"
		Motion.Base.SWIM:
			if motion.swim.panic > 0.4:
				return &"scared"
			return &"happy" if _flavour.water > 0.5 else &"sad" if _flavour.water < -0.3 else &"calm"
		Motion.Base.AIR:
			if motion.fright > 0.25:
				return &"scared"
	match motion.upper:
		Motion.Upper.TEETER: return &"scared"
		Motion.Upper.CHARGE: return &"roar" if motion.inputs.charge > 0.9 else &"effort"
		Motion.Upper.GUARD: return &"smug" if parried > 0.0 else &"wary"
		Motion.Upper.HOLD: return &"effort" if motion.inputs.burden > 0.5 else &"joy"
		Motion.Upper.REACH: return &"focused"
	if motion.inputs.dizzy > 0.3:
		return &"queasy"
	if alarm > 0.0:
		return &"scared" if loaded else &"awe" if alarm > 0.45 else &"wary"
	if parried > 0.0:
		return &"smug"
	if proud > 0.0:
		if proud > 0.61 and proud < 0.84:
			return &"wink" if _flavour.wins == &"smug" else &"laugh"
		return &"smug"
	if pleased > 0.0:
		return _flavour.wins if _flavour.wins != &"roar" else &"smug"
	if angry > 0.0:
		return &"angry"
	if motion.base == Motion.Base.AIR:
		return &"joy" if motion.rising() else &"calm"
	if motion.rushing():
		return {&"happy": &"joy", &"smug": &"smug", &"roar": &"effort"}.get(_flavour.wins, &"calm")
	return _flavour.idle_face
