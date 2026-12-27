class_name CastleKingLook
extends Node3D
## The king as you see him: smug on his throne, beside himself in anybody's arms, sulking on the ground, and
## fatter with every cake, cheeks and belly first. Nothing here changes what he does in the game.
## He is modelled with 1 = his radius and stands on his node's origin minus that radius.

enum Mood { SMUG, PROUD, CONTENT, PANIC, SULK, MUNCH }

const SLIM := CastleKing.RADIUS
const NECK := Vector3(0, 1.37, 0.07)
const EYE_SLANT := 0.30
const CAMERA_YAW := 0.0
## Which way an arm points and which way its back faces, for his left; how far the shoulder comes forward;
## upper lid (0 half shut, more is shut), lower lid (less is shut), brow height and slope, iris,
## head nods, tilts.
const POSES := {
	Mood.SMUG: [Vector3(-0.36, -0.22, 0.60), Vector3(0.45, 0.3, 0.85), 0.0, -0.34, 1.15, 0.02, 0.12, 1.0, -0.30, 0.06],
	Mood.PROUD: [Vector3(0.52, 0.85, 0.34), Vector3(0.0, 0.2, 1.0), 0.0, -0.42, 0.62, 0.07, -0.05, 1.0, -0.34, 0.0],
	Mood.CONTENT: [Vector3(-0.36, -0.22, 0.60), Vector3(0.45, 0.3, 0.85), 0.0, -0.62, 0.85, 0.04, 0.0, 1.0, -0.22, 0.07],
	Mood.PANIC: [Vector3(0.62, 0.72, 0.32), Vector3(0.0, 0.2, 1.0), 0.0, -1.05, 1.6, 0.09, -0.5, 0.54, -0.26, 0.0],
	Mood.SULK: [Vector3(-0.80, -0.06, 0.62), Vector3(0.3, 0.5, 0.8), 0.22, -0.20, 1.10, -0.055, 0.5, 0.95, -0.10, -0.04],
	Mood.MUNCH: [Vector3(-0.30, 0.02, 0.62), Vector3(0.45, 0.3, 0.85), 0.05, 0.55, 0.40, 0.05, -0.12, 1.0, -0.22, 0.0],
}

## The same rig, with a few much shorter poses. He tries to hold it in, lets rip, follows the
## crown with his eyes and straightens his bow as if nothing happened. In flight he banks like
## a glider, folds up on landing, then gives a little royal wave. Keep the backs of the
## paws facing out or down as the arms cross through forward, so the wrists don't flip.
const HOLD := [Vector3(-0.17, 0.30, 0.92), Vector3(0.50, -0.55, 0.60), 0.11, -1.0, 1.38, 0.07, -0.38, 0.64, -0.25, -0.02]
const BLAST := [Vector3(0.93, 0.47, 0.17), Vector3(0.30, -0.75, 0.60), 0.0, 0.65, 0.55, -0.03, 0.42, 0.6, -0.54, 0.0]
const GAWK := [Vector3(0.55, 0.18, 0.70), Vector3(0.30, -0.75, 0.60), 0.0, -1.2, 1.4, 0.08, -0.32, 0.81, -0.46, 0.0]
const PRIM := [Vector3(-0.46, 0.17, 0.68), Vector3(0.65, -0.55, 0.25), 0.09, -0.16, 0.91, 0.0, 0.21, 1.0, -0.34, 0.0]
const GLIDE := [Vector3(0.97, 0.32, 0.25), Vector3(0.70, -0.70, -0.20), 0.0, -0.94, 1.4, 0.08, -0.27, 0.72, -0.30, 0.0]
const FOLD := [Vector3(-0.45, -0.03, 0.68), Vector3(0.20, -0.90, 0.20), 0.08, 0.56, 0.41, -0.02, 0.15, 1.0, -0.22, 0.0]
const WAVE := [Vector3(0.57, 0.83, 0.4), Vector3(0.50, -0.55, 0.60), 0.0, -0.68, 0.90, 0.04, -0.20, 1.0, -0.35, 0.0]

var king: CastleKing
## For photographs: this mood, whatever is going on.
var posed := -1
var _body := Node3D.new()
var _torso: MeshInstance3D
var _head: MeshInstance3D
var _crown: MeshInstance3D
var _lining: MeshInstance3D
var _smile: MeshInstance3D
var _pout: MeshInstance3D
var _maw: MeshInstance3D
var _teeth: MeshInstance3D
var _nose: MeshInstance3D
# His left first.
var _cheeks: Array[MeshInstance3D] = []
var _ears: Array[MeshInstance3D] = []
var _eyes: Array[MeshInstance3D] = []
var _lids: Array[MeshInstance3D] = []
var _lows: Array[MeshInstance3D] = []
var _brows: Array[MeshInstance3D] = []
var _arms: Array[MeshInstance3D] = []
var _feet: Array[MeshInstance3D] = []
var _rest: Dictionary[Node3D, Transform3D] = {}

var _gulp := 9.0
var _in := 9.0
var _home_for := 9.0
var _was_home := true
var _wide := SLIM
var _fat := 0.0
var _clock := 0.0
var _tumble := 0.0
var _turn := 0.0
var _facing := 0.0
var _nod := 0.0
var _gaze := Vector2.ZERO
var _blink := 1.0
var _twitch := 0.0
var _crumb := 0.0
var _mouths: Array[float] = [1.0, 0.0, 0.0]
var _ordinary: Array = (POSES[Mood.SMUG] as Array).duplicate()
var _pose: Array = (POSES[Mood.SMUG] as Array).duplicate()
var _act := Gags.new()
var _speed := Vector3.ZERO
var _jelly := CastleKingArt.Spring.new(210.0, 7.0)
var _lean := CastleKingArt.Spring.new(120.0, 8.0)
var _roll := CastleKingArt.Spring.new(120.0, 8.0)
var _flop := CastleKingArt.Spring.new(260.0, 8.0)
var _hat := CastleKingArt.Spring.new(170.0, 6.5)
var _hat_up := CastleKingArt.Spring.new(140.0, 11.0)


func setup(of: CastleKing) -> void:
	king = of
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_body)
	_torso = _add("Torso", _body, "fur")
	_add("Cape%d" % king.side, _torso, "fur")
	_add("Bow%d" % king.side, _torso)
	_head = _add("Head", _body, "fur")
	_crown = _add("Crown", _head)
	_lining = CastleKingArt.line_crown(_crown)
	_nose = _add("Nose", _head)
	_teeth = _add("Teeth", _head)
	_smile = _add("Smile", _head)
	_pout = _add("Pout", _head)
	_maw = _add("Maw", _head)
	_add("Whiskers", _head).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for letter: String in ["L", "R"]:
		_cheeks.append(_add("Cheek" + letter, _head, "fur"))
		_ears.append(_add("Ear" + letter, _head, "fur"))
		var eye := _add("Eye" + letter, _head, "eye")
		_eyes.append(eye)
		_lids.append(_add("Lid" + letter, eye))
		_lows.append(_add("Low" + letter, eye))
		_brows.append(_add("Brow" + letter, _head))
		_arms.append(_add("Arm" + letter, _torso, "fur"))
		_add("Hand" + letter, _arms[-1])
		_feet.append(_add("Foot" + letter, _torso))


func _add(called: String, on: Node3D, kind := "sweet") -> MeshInstance3D:
	var node := CastleKingArt.part(called, on, kind)
	node.lod_bias = 4.0
	_rest[node] = node.transform
	return node


func gulp() -> void:
	_gulp = 0.0
	_jelly.speed += 7.0


func appear() -> void:
	_in = 0.0
	_home_for = 9.0


## The warning follows the match clock. It can pause in flight, or be called off entirely.
func prepare_burp(amount: float) -> void:
	_act.warning = clampf(amount, 0.0, 1.0)


func burp() -> void:
	_act.warning = 0.0
	_act.belch = 0.0


func relay() -> void:
	for index in _arms.size():
		_act.before_throw[index] = _arms[index].basis
	_act.toss = 0.0
	_act.land = 9.0


func caught() -> void:
	_act.land = 0.0


func reset_gags() -> void:
	_act = Gags.new()


func mood() -> Mood:
	if posed >= 0:
		return posed as Mood
	var lead := king.carrier()
	if king.is_flying() or lead and lead.team != king.side:
		return Mood.PANIC
	if _gulp < 1.9:
		return Mood.MUNCH
	if lead:
		return Mood.CONTENT
	if king.is_home():
		return Mood.PROUD if _home_for < 1.7 else Mood.SMUG
	return Mood.SULK


func _process(delta: float) -> void:
	if delta <= 0.0:
		return
	_clock += delta
	_gulp += delta
	_in += delta
	_blink += delta
	_twitch += delta
	var at_home := king.is_home()
	_home_for = _home_for + delta if at_home and _was_home else (0.0 if at_home else 9.0)
	_was_home = at_home
	var now := mood()
	_fat = lerpf(_fat, king.bites, 1.0 - exp(-5.0 * delta))
	_wide = lerpf(_wide, king.radius(), 1.0 - exp(-6.0 * delta))
	_feel(delta)
	_look_about(now, delta)
	_act.advance(delta, king.is_flying())
	var want: Array = POSES[now]
	var ease_ := 1.0 - exp(-(16.0 if now == Mood.PANIC else 9.0) * delta)
	for index in want.size():
		_ordinary[index] = lerp(_ordinary[index], want[index], ease_)
		_pose[index] = _ordinary[index]
	if _act.base < 1.0:
		_overlay(HOLD, _act.hold)
		_overlay(BLAST, _act.blast)
		_overlay(GAWK, _act.gawk)
		_overlay(PRIM, _act.prim)
		_overlay(GLIDE, _act.glide)
		_overlay(FOLD, _act.fold)
		_overlay(WAVE, _act.wave)
	_show_body(now, delta)
	_show_head(now, delta)
	_show_face(now, delta)


## Ordinary moods keep running underneath, ready for a blocked throw or a reset.
func _overlay(key: Array, weight: float) -> void:
	if weight <= 0.0:
		return
	for index in key.size():
		_pose[index] += (key[index] - _ordinary[index]) * weight


## How he is thrown about, as he feels it: every soft part hangs behind.
func _feel(delta: float) -> void:
	var speed := king.linear_velocity
	var push := ((speed - _speed) / maxf(delta, 0.008)).limit_length(60.0)
	_speed = _speed.lerp(speed, 1.0 - exp(-18.0 * delta))
	var mine := global_basis.orthonormalized().inverse() * push
	_jelly.step(-mine.y * 0.0035, delta)
	_lean.step(-mine.z * 0.006, delta)
	_roll.step(mine.x * 0.006, delta)
	_flop.step(-mine.y * 0.010 - mine.z * 0.012, delta)
	_hat.step(mine.x * 0.010 + mine.z * 0.004, delta)
	_hat_up.step(clampf(-speed.y * 0.035, 0.0, 0.30), delta)
	_hat_up.value = maxf(_hat_up.value, 0.0)


## He turns himself a little toward whoever is watching, his head more, and his eyes go to whoever is near.
func _look_about(now: Mood, delta: float) -> void:
	var ahead := king.global_basis.z
	var yaw := atan2(ahead.x, ahead.z)
	var watch := wrapf(CAMERA_YAW - yaw, -PI, PI)
	var most: float = {Mood.SMUG: 0.85, Mood.PROUD: 1.2, Mood.MUNCH: 0.9, Mood.SULK: 0.7, Mood.PANIC: 0.65, Mood.CONTENT: 0.65}[now]
	_turn = lerp_angle(_turn, clampf(watch, -most, most), 1.0 - exp(-5.0 * delta))
	var someone := king.carrier()
	var closest := 5.0
	if someone == null:
		for fighter in Fighter.all:
			var far := fighter.global_position.distance_to(king.global_position)
			if far < closest and fighter.state != Fighter.State.OUT:
				closest = far
				someone = fighter
	var seen := clampf(watch - _turn, -1.15, 1.15)
	var toward := seen
	# Whoever watches does it from above.
	var up := 0.22
	if someone and is_instance_valid(someone):
		var gap := someone.center() - king.global_position
		toward = wrapf(atan2(gap.x, gap.z) - yaw - _turn, -PI, PI)
		up = clampf((gap.y - 0.35) / maxf(Vector2(gap.x, gap.z).length(), 0.5), -0.5, 0.5)
	if now == Mood.PANIC:
		# To the camera for help, to the thief, to the camera.
		toward = seen + 0.8 * sin(_clock * 5.0)
		up = 0.15 * sin(_clock * 3.1)
	elif now == Mood.SULK:
		# Will not look at anybody. Peeks, though.
		seen = clampf(seen - 0.45, -1.15, 1.15) if fmod(_clock, 3.6) < 2.7 else seen
		toward = lerpf(seen, toward, 0.0 if fmod(_clock, 3.6) < 2.6 else 1.0)
	elif someone == null and fmod(_clock, 7.0) > 4.6:
		toward = seen + 0.5 * signf(sin(_clock * 0.9))
	var head := clampf(lerpf(seen, toward, 0.35), -1.15, 1.15)
	_facing = lerpf(_facing, head, 1.0 - exp(-7.0 * delta))
	_gaze = _gaze.lerp(Vector2(clampf(toward - _facing, -0.55, 0.55), up), 1.0 - exp(-14.0 * delta))


func _show_body(now: Mood, delta: float) -> void:
	var held := king.carrier() != null
	var breath := 0.012 * sin(_clock * (2.1 if now != Mood.PANIC else 9.0))
	var chew := 0.03 * sin(_clock * 19.0) * smoothstep(1.9, 1.2, _gulp)
	var squash := clampf(_jelly.value, -0.24, 0.24) + breath + chew
	var hop := 0.0
	if now == Mood.PROUD:
		hop = absf(sin(_home_for * 9.2)) * 0.26 * exp(-_home_for * 1.3)
		squash += 0.07 * cos(_home_for * 18.4) * exp(-_home_for * 1.3)
	elif now == Mood.MUNCH and king.carrier() == null and _gulp > 0.9:
		hop = absf(sin((_gulp - 0.9) * 10.5)) * 0.15 * exp(-(_gulp - 0.9) * 1.6)
	if _act.base < 1.0:
		# Brace, uncoil, land. In somebody's arms his belly springs up but his seat stays put.
		squash *= 0.35 + 0.65 * _act.base
		squash += 0.055 * _act.hold + 0.13 * _act.pinch - 0.14 * _act.hic
		squash += -0.18 * _act.blast + 0.12 * Gags.beat(_act.belch, 0.20, 0.29, 0.30, 0.42) + 0.10 * _act.dip
		squash += 0.20 * _act.fold - 0.10 * _act.wave - 0.06 * _act.glide
		squash = clampf(squash, -0.24, 0.25)
		hop *= _act.base
		if not held:
			hop += _wide * (0.10 * _act.hic + 0.31 * Gags.arc(_act.belch, 0.03, 0.29))
	var share := _fat / float(CastleKing.MOST)
	var grow := Look.ease_back(clampf(_in / 0.35, 0.05, 1.0))
	# The belly goes out faster than it goes up.
	_torso.scale = Vector3(_wide * (1.0 + 0.10 * share) * (1.0 + squash * 0.7), _wide * (1.0 + 0.10 * share) * (1.0 - squash), _wide * (1.0 + squash * 0.7))
	_torso.position = Vector3(0, -king.radius() + hop, 0)
	var speed := king.linear_velocity
	if king.is_flying() and speed.length() > 5.0 and _act.wings == 0.0:
		_tumble += delta * 7.0
	else:
		_tumble = lerp_angle(_tumble, 0.0, 1.0 - exp(-9.0 * delta))
	var panic := now == Mood.PANIC
	var hand := 1.0 if king.side == 0 else -1.0
	var sway := 0.10 * sin(_clock * 15.0) if panic else 0.022 * sin(_clock * 1.3)
	var steady := 0.45 + 0.55 * _act.base
	var pitch := _tumble + clampf(_lean.value, -0.35, 0.35) * steady - 0.12 * _act.glide
	var bank := hand * (_act.bank + 0.085 * _act.hic - 0.075 * _act.wave)
	_body.scale = Vector3.ONE * grow
	_body.rotation = Vector3(pitch, _turn, clampf(_roll.value, -0.35, 0.35) * steady + sway * _act.base + bank)
	var opening := _act.toss < Gags.UNFOLD and king.is_flying() and _act.land > 0.9 and _act.belch > 1.28
	var spread := 1.0 if opening else _act.glide
	for index in 2:
		var side := 1.0 - 2.0 * index
		var beat := _clock * 17.0 + index * PI
		var gesture := Vector3.ZERO
		if panic:
			gesture = Vector3(0.45 * sin(beat), 0.30 * cos(beat), 0.30 * sin(beat * 0.5))
		elif now == Mood.PROUD:
			gesture = Vector3(0.25 * sin(_clock * 14.0), 0.1, 0)
		elif now == Mood.SMUG:
			# Pats his belly now and then.
			gesture = Vector3(0, 0.10, 0.10) * maxf(0.0, sin(_clock * 9.0 + index * PI)) * smoothstep(0.75, 0.95, sin(_clock * 0.7 + king.side))
		elif now == Mood.MUNCH:
			gesture = Vector3(0, 0.12 * sin(_clock * 19.0 + index), 0)
		var way: Vector3 = _pose[0] + gesture * _act.base
		way.y += 0.17 * _act.hic - 0.22 * _act.pinch
		if opening:
			way = GLIDE[0]
		# One hand keeps a tight grip on the bow while the other waves.
		if side == hand:
			way.y += 0.27 * spread
			way.x += 0.28 * _act.wave * sin(24.0 * _act.land)
			way += Vector3(0.38, -0.27, 0.10) * (_act.wave * _act.warning)
			way += Vector3(0.94, -0.44, -0.11) * _act.prim
		else:
			way.y -= 0.49 * spread
			way += (PRIM[0] - WAVE[0]) * _act.wave
			way.y += 0.075 * _act.prim * sin(22.0 * _act.belch)
		way.x *= side
		var back: Vector3 = GLIDE[1] if opening else _pose[1]
		if side != hand:
			back += (PRIM[1] - WAVE[1]) * _act.wave
		back.x *= side
		var place := _rest[_arms[index]].origin + Vector3(0, 0.05 * side * float(_pose[2]) / 0.22, _pose[2])
		place.y -= 0.045 * _act.hold
		var reach := _aim(way, back)
		if opening:
			# He may have been patting his belly or flailing wildly on release. Go straight
			# from that exact orientation to the spread instead of passing through panic.
			reach = _act.before_throw[index].slerp(reach, smoothstep(0.0, Gags.UNFOLD, _act.toss))
		_arms[index].transform = Transform3D(reach, place)
		var foot := _rest[_feet[index]]
		var kick := 0.0
		if panic:
			kick = 0.75 * sin(_clock * 19.0 + index * PI)
		elif now == Mood.PROUD or now == Mood.MUNCH:
			kick = 0.22 * sin(_clock * 12.0 + index * PI)
		elif now == Mood.SULK:
			kick = -0.25 * maxf(0.0, sin(_clock * 7.0)) * float(index)
		else:
			kick = 0.10 * sin(_clock * 1.9 + index * 1.4)
		kick *= _act.base
		kick += 0.40 * _act.hic - 0.12 * _act.pinch + 0.76 * _act.blast
		kick += 0.46 * _act.gawk * sin(24.0 * _act.belch + index * PI)
		kick += 0.45 * _act.glide * side * hand + 0.58 * _act.fold - 0.23 * _act.wave * side * hand
		# Pivot through the ankle, not the heel. A big kick from the heel would pull
		# the whole foot away from his belly, especially on the largest king.
		var sole := foot.basis * Basis(Vector3.RIGHT, kick) * Basis(Vector3.BACK, 0.12 * sin(_clock * 2.3 + index * 2.0))
		var ankle := Vector3(0, 0.26, 0)
		var anchor := foot.origin + foot.basis * ankle + Vector3(0, 0.05 * absf(kick), -0.11 if held else -0.08)
		_feet[index].transform = Transform3D(sole, anchor - sole * ankle)


## -Y of an arm along `way`, its +Z toward `back`.
func _aim(way: Vector3, back: Vector3) -> Basis:
	var y := -way.normalized()
	var x := y.cross(back).normalized()
	return Basis(x, y, x.cross(y))


func _show_head(now: Mood, delta: float) -> void:
	var share := _fat / float(CastleKing.MOST)
	var grown := SLIM * (1.0 + 0.22 * share)
	var hand := 1.0 if king.side == 0 else -1.0
	_nod = lerpf(_nod, float(_ordinary[8]), 1.0 - exp(-9.0 * delta))
	var munch := 0.05 * sin(_clock * 19.0) if now == Mood.MUNCH else 0.0
	var shake := 0.07 * sin(_clock * 23.0) if now == Mood.PANIC else 0.0
	var pitch := lerpf(float(_pose[8]), _nod, _act.base) + (munch + clampf(_lean.value * 0.7, -0.3, 0.3)) * _act.base
	pitch += -0.17 * _act.hic + 0.12 * _act.pinch + 0.24 * _act.dip
	var yaw := _facing * (0.45 + 0.55 * _act.base - 0.25 * _act.hold - 0.18 * _act.wave) + shake * _act.base
	yaw += hand * (0.16 * _act.prim + 0.03 * _act.pinch * sin(_act.warning * 68.0))
	var tilt := float(_pose[9]) + clampf(_roll.value * 0.8, -0.3, 0.3) * _act.base
	tilt += hand * (0.16 * _act.gawk - 0.15 * _act.prim + 0.19 * _act.wave - 0.40 * _act.bank)
	var neck := NECK + Vector3(0, 0.07, 0.07) * share
	# Clear the ermine collar even when the belly is at its widest.
	neck += Vector3(0, 0.065, 0.09) * (1.0 - _act.base) + Vector3.UP * 0.075 * _act.blast
	_head.transform = Transform3D(
		Basis.from_euler(Vector3(pitch, yaw, tilt)).scaled_local(Vector3(grown, grown * (1.0 - _jelly.value * 0.3), grown)),
		_torso.position + neck * _torso.scale)
	_show_crown(share, hand)
	var chew := smoothstep(1.9, 1.5, _gulp) * _act.base
	for index in 2:
		var side := 1.0 - 2.0 * index
		var full := 1.0 + 0.26 * share + chew * (0.26 + 0.11 * sin(_clock * 19.0 + index * 1.6))
		var wobble := clampf(_jelly.value * 1.3, -0.3, 0.3) * (0.45 + 0.55 * _act.base)
		var puff := _act.puff * (1.0 + 0.09 * side * hand * _act.hic)
		puff += 0.20 * _act.fold + 0.10 * _act.dip
		var size := Vector3(full, 1.0 + (full - 1.0) * 0.6 - wobble * 0.5, 1.0 + (full - 1.0) * 0.1 + wobble * 0.3)
		size += Vector3(0.82, 0.58, 0.48) * puff
		var pouch := _rest[_cheeks[index]].origin + Vector3((full - 1.0) * 0.45 * side, -0.05 * share - wobble * 0.12, -0.10 * share)
		pouch += Vector3(0.31 * side, -0.075, 0.055) * puff
		_cheeks[index].transform = Transform3D(
			Basis.from_scale(size).rotated(Vector3.BACK, clampf(_roll.value, -0.25, 0.25)), pouch)
		var flick := 0.35 * sin(_twitch * 40.0) * exp(-_twitch * 9.0) if (index == 0) == (sin(_clock * 0.37) > 0.0) else 0.0
		var laid := (-0.55 if now == Mood.SULK else (0.25 if now == Mood.PANIC else 0.0)) * _act.base
		laid += 0.37 * _act.hic - 0.50 * _act.blast - 0.46 * _act.glide + 0.43 * _act.dip
		_ears[index].basis = _rest[_ears[index]].basis * Basis.from_euler(Vector3(clampf(_flop.value, -0.7, 0.7) + laid + flick, 0, 0.12 * side * laid))
	if _twitch > 2.6 and randf() < delta * 0.5:
		_twitch = 0.0
	# Nose going all the time, as they do.
	var sniff := 1.0 + 0.07 * sin(_clock * 13.0) * smoothstep(-0.2, 0.6, sin(_clock * 1.1))
	_nose.scale = Vector3(sniff, 2.0 - sniff, 1.0)


func _show_crown(share: float, hand: float) -> void:
	var rest := _rest[_crown]
	var at := rest.origin + Vector3(0, _hat_up.value + 0.02 * share, 0)
	var tilt := clampf(_hat.value, -0.4, 0.4)
	var spin := 0.0
	if _act.base < 1.0:
		var up := Gags.arc(_act.belch, 0.065, 0.55)
		var bounce := Gags.arc(_act.belch, 0.55, 0.73)
		var catch_hop := Gags.arc(_act.land, 0.04, 0.34)
		var height := 0.11 * bounce + 0.32 * catch_hop + 0.065 * _act.hic
		if up > 0.0:
			# Follow a free arc above his seat. The head ducks while the crown is still
			# going up. Inheriting that dip would make the crown bounce in midair.
			var progress := inverse_lerp(0.065, 0.55, _act.belch)
			var head_size := _head.scale.x
			var seat := (NECK.y + 0.07 * share + 0.065) * _wide * (1.0 + 0.10 * share) - king.radius()
			var start := _wide * (0.60 if king.carrier() == null else 0.40)
			var high := seat + head_size * (0.81 + 0.86 * up) + lerpf(start, -0.10 * _wide, progress)
			var clear := maxf(0.0, high - (_head.transform * at).y)
			height += clear / head_size * Gags.beat(_act.belch, 0.065, 0.11, 0.48, 0.55)
		at += _head.basis.orthonormalized().inverse() * Vector3(hand * 0.23 * up, height, 0)
		tilt += hand * (0.29 * up - 0.24 * _act.dip + 0.18 * catch_hop)
		spin = hand * TAU * smoothstep(0.105, 0.53, _act.belch)
	_lining.visible = at.y > 0.98 or absf(tilt) > 0.19
	var hat := rest.basis.orthonormalized().rotated(Vector3.BACK, tilt) * Basis(Vector3.UP, spin)
	_crown.transform = Transform3D(hat.scaled_local(Vector3.ONE * (1.0 - 0.16 * share)), at)


func _show_face(now: Mood, delta: float) -> void:
	if _blink > 2.4 and randf() < delta * 0.7 and now != Mood.PANIC:
		_blink = 0.0
	var shut := 1.0 - smoothstep(0.05, 0.11, absf(_blink - 0.09))
	var hand := 1.0 if king.side == 0 else -1.0
	var look := _gaze * _act.base
	look += Vector2(0, -0.32) * _act.hold + Vector2(0.15 * hand, 0.46) * _act.gawk
	look += Vector2(-0.45 * hand, -0.05) * _act.prim + Vector2(hand * 0.21, 0.04) * _act.glide
	shut = clampf(shut * _act.base + _act.hic + 0.72 * _act.pinch + _act.blast + _act.dip + _act.fold, 0.0, 1.0)
	for index in 2:
		var side := 1.0 - 2.0 * index
		var closed := maxf(shut, _act.wink if side == hand else 0.0)
		# When he squeezes his eyes shut the seam has to stay above the full pouches.
		var seam := lerpf(0.07 - 0.18 * _act.wink, 0.75, _act.base)
		_lids[index].basis = Basis(Vector3.RIGHT, lerpf(float(_pose[3]), seam, closed))
		_lows[index].basis = Basis(Vector3.RIGHT, lerpf(float(_pose[4]), seam - 0.04 + 0.09 * _act.base, closed)) * Basis(Vector3.BACK, PI)
		var squeeze := (1.0 - _act.base) * closed
		_eyes[index].basis = _rest[_eyes[index]].basis.scaled_local(Vector3(1.0, 1.0 - 0.19 * squeeze, 1.0 - 0.30 * squeeze))
		var inward := EYE_SLANT * side * (0.55 + 0.67 * _act.hold)
		_eyes[index].set_instance_shader_parameter(&"gaze", Vector2(tan(clampf(look.x - inward, -0.9, 0.9)), look.y))
		_eyes[index].set_instance_shader_parameter(&"calm", float(_pose[7]) * (1.0 + (0.05 * sin(_clock * 31.0) * _act.base if now == Mood.PANIC else 0.0)))
		var rest := _rest[_brows[index]]
		var lift := float(_pose[5]) + (0.03 * maxf(0.0, sin(_clock * 0.8)) * float(index) * _act.base if now == Mood.SMUG else 0.0)
		lift += -0.12 * _act.pinch + 0.05 * side * hand * (_act.prim - _act.wink)
		var angle := float(_pose[6]) + 0.82 * _act.pinch
		_brows[index].transform = Transform3D(rest.basis * Basis(Vector3.BACK, angle * side), rest.origin + Vector3(0, lift, 0.02))
	_show_mouth(now, delta)


func _show_mouth(now: Mood, delta: float) -> void:
	var open := 0.0
	var goal := 0
	if now == Mood.PANIC:
		goal = 2
		open = 0.88 + 0.22 * sin(_clock * 13.0)
	elif now == Mood.SULK:
		goal = 1
	elif now == Mood.PROUD or now == Mood.MUNCH and _gulp < 0.16:
		goal = 2
		open = 0.75
	for index in 3:
		_mouths[index] = lerpf(_mouths[index], 1.0 if index == goal else 0.0, 1.0 - exp(-22.0 * delta))
	# His lips stay sealed until impact. The teeth still hang from the upper jaw as he opens wide.
	var chew := 1.0 + (0.22 * sin(_clock * 19.0) * _act.base if now == Mood.MUNCH else 0.0)
	var pout := _mouths[1] * _act.base + _act.hold + _act.fold
	var maw := _mouths[2] * _act.base + _act.blast + _act.gawk + _act.glide
	open = open * _mouths[2] * _act.base + 1.41 * _act.blast + 0.64 * _act.gawk + 0.83 * _act.glide
	_smile.visible = _mouths[0] * _act.base + _act.prim + _act.wave > 0.5
	_smile.scale = Vector3(2.0 - chew, chew, 1.0)
	_pout.visible = pout > 0.5
	_pout.scale.x = 1.0 + 0.05 * sin(_clock * 8.0) - 0.12 * _act.pinch
	_maw.visible = maw > 0.3 and not (_pout.visible or _smile.visible)
	_maw.scale = Vector3(0.75 + 0.25 * open + 0.24 * _act.blast, maxf(0.15, open), 1.0 - 0.30 * _act.blast)
	_maw.position = _rest[_maw].origin + Vector3(0, -0.008, 0.015) * _act.blast
	_teeth.position = _rest[_teeth].origin + Vector3(0, 0.02, 0.016) * _act.blast
	_teeth.visible = not _pout.visible
	if now == Mood.MUNCH and _act.base > 0.6:
		_crumb -= delta
		if _crumb <= 0.0 and ToyFx.here:
			_crumb = 0.09
			var at := _head.global_transform * Vector3(0, 0.10, 0.80)
			ToyFx.here.bursts.spray(Bursts.Kind.PUFF, [Color("f0c27a"), Color("ff9dbb"), Color("fff4e0")], 2, at, _head.global_basis.z.normalized(), 1.5, 1.4, 0.5, {size = 0.05, gravity = 8.0, drag = 0.6, growth = 0.8})


## All timing in one place. Only the warning is in fractions. The rest are seconds since
## the event, so a pass of any length can be caught and slow motion works the same as usual.
class Gags:
	const UNFOLD := 0.125
	var before_throw: Array[Basis] = [Basis.IDENTITY, Basis.IDENTITY]
	var warning := 0.0
	var belch := 9.0
	var toss := 9.0
	var land := 9.0
	var wings := 0.0
	var base := 1.0
	var hold := 0.0
	var blast := 0.0
	var gawk := 0.0
	var prim := 0.0
	var glide := 0.0
	var fold := 0.0
	var wave := 0.0
	var puff := 0.0
	var hic := 0.0
	var pinch := 0.0
	var dip := 0.0
	var bank := 0.0
	var wink := 0.0

	func advance(delta: float, flying: bool) -> void:
		if warning == 0.0 and belch > 1.3 and toss > 1.3 and land > 0.9 and base == 1.0:
			return
		belch += delta
		toss += delta
		land += delta
		# A catch replaces the glide immediately. If it hit a wall instead, fold the wings
		# back into the regular sulk. An unrelated throw mustn't start this pose again.
		var soaring := toss < 9.0 and land >= 0.9 and (flying or toss <= 0.08)
		if land >= 0.10:
			wings = move_toward(wings, 1.0 if soaring else 0.0, delta / UNFOLD)
		if not soaring and wings == 0.0:
			toss = 9.0
		blast = beat(belch, 0.0, 0.09, 0.17, 0.31)
		gawk = beat(belch, 0.17, 0.31, 0.51, 0.63)
		prim = beat(belch, 0.51, 0.63, 0.97, 1.28)
		var room := maxf(0.0, 1.0 - blast - gawk - prim)
		fold = beat(land, 0.0, 0.095, 0.16, 0.31) * room
		wave = beat(land, 0.16, 0.31, 0.56, 0.86) * room
		room = maxf(0.0, room - fold - wave)
		glide = wings * room
		room -= glide
		# The last held pose unwinds into the blast, even when the match clears the warning.
		var charge := 1.0 if belch < 0.09 else warning
		hold = smoothstep(0.0, 0.17, charge) * room
		base = maxf(0.0, room - hold)
		hic = hold * (beat(charge, 0.16, 0.21, 0.23, 0.33) + beat(charge, 0.49, 0.54, 0.56, 0.67))
		pinch = hold * smoothstep(0.70, 0.95, charge)
		# Two gulps, then both pouches let go just after the mouth opens.
		puff = 0.38 * smoothstep(0.0, 0.28, warning) + 0.62 * smoothstep(0.42, 0.88, warning)
		# Keep some pressure during a pass but leave space for the raised hands.
		puff *= 1.0 - 0.58 * (glide + fold + wave)
		puff = maxf(puff, 1.0 - smoothstep(0.04, 0.17, belch))
		dip = beat(belch, 0.47, 0.55, 0.57, 0.71)
		bank = glide * (0.35 * cos(minf(toss, 1.0) * 6.3))
		wink = wave * beat(land, 0.29, 0.37, 0.48, 0.57)

	## Rise, hold, release. Neighbouring poses share the same pair of transition times.
	static func beat(t: float, start: float, peak: float, end: float, rest: float) -> float:
		return smoothstep(start, peak, t) * (1.0 - smoothstep(end, rest, t))

	## A free hop with a firm landing, for his crown, his bottom and the smaller rebounds.
	static func arc(t: float, start: float, end: float) -> float:
		var u := clampf((t - start) / (end - start), 0.0, 1.0)
		return 4.0 * u * (1.0 - u)
