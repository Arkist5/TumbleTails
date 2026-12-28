class_name SnowCoat
extends RefCounted
## Snow in the fur. A storm dusts it, a snowball packs it, and a good shake gets rid of it.

const MOST := 0.68
const CAKED := 0.3
const MELT := 0.045
const SHAKE := 0.55

var _on: Dictionary[Fighter, float] = {}
var _shown: Dictionary[Fighter, float] = {}
var _owed := 0.0


func clear() -> void:
	for who in _on:
		if is_instance_valid(who):
			who.skin.set_snowy(0.0)
	_on.clear()
	_shown.clear()


func pack(who: Fighter, amount: float) -> void:
	_on[who] = minf(MOST, on(who) + amount)


func on(who: Fighter) -> float:
	return _on.get(who, 0.0)


func step(who: Fighter, storm: float, sparks: Bursts, dt: float) -> void:
	var snow := on(who)
	if who.motion.playing() == &"shake":
		_fling(who, snow, sparks, dt)
		snow -= SHAKE * dt
	elif who.is_limp() and who.center().y < 1.0:
		snow += 0.22 * dt
	else:
		snow = move_toward(snow, storm * 0.3, (0.03 if snow < storm * 0.3 else MELT) * dt)
	snow = clampf(snow, 0.0, MOST)
	_on[who] = snow
	if snow > CAKED + 0.08 and who.motion.playing() != &"shake":
		who.motion.itch()
	if absf(snow - _shown.get(who, 0.0)) > 0.02 or snow == 0.0 and _shown.get(who, 0.0) > 0.0:
		_shown[who] = snow
		who.skin.set_snowy(snow)


func _fling(who: Fighter, snow: float, sparks: Bursts, dt: float) -> void:
	_owed += dt * 70.0 * snow
	while _owed >= 1.0:
		_owed -= 1.0
		var out := Vector3.BACK.rotated(Vector3.UP, randf() * TAU)
		sparks.one(Bursts.Kind.PUFF, Color("f7fbff"), who.center() + out * 0.4 + Vector3.UP * randf_range(-0.2, 0.7),
				out * randf_range(1.8, 4.0) + Vector3.UP * randf_range(0.6, 2.6), 0.5, {size = 0.11, growth = 1.2, gravity = 8.0, spin = 3.0})
