class_name Ledge
extends RefCounted
## Catching an edge on the way down, hanging from it and climbing up. Edges are found with
## rays, so any solid geometry works, moving or not.

const HANG := 1.18
const OUT := 0.37
const REACH := 0.78
const REFLEX_REACH := 0.62
## People who drop beside an edge catch it without the button and have this long to decide.
const REFLEX_TIME := 0.9

var cooldown := 0.0

var _f: Fighter
var _on: Node3D
var _lip_local := Vector3.ZERO
var _out_local := Vector3.ZERO
var _auto := 0.0
var _reflexed := false
var _climb := 0.0
var _into := Vector3.ZERO
var _top := 0.0


func _init(fighter: Fighter) -> void:
	_f = fighter


func drop() -> void:
	if _f.state == Fighter.State.HANGING and _on:
		_f.state = Fighter.State.ACTIVE
		_f.body.tone = 1.0
	_on = null
	_climb = 0.0


## Called every tick in the air. True when an edge was caught.
func seek(move: Vector3) -> bool:
	if _climb > 0.0:
		_finish_climb()
		return false
	if cooldown > 0.0 or _f.driver.flow.y > 0.4 or _f.strikes.move != &"" or _f.roll > 0.0 or _f.grip.is_busy() or _f.stamina < 3.0:
		return false
	var wants := _f.is_held(Fighter.GRAB)
	if not wants and (_f.is_bot or _reflexed or _f.driver.flow.y > -1.0):
		return false
	var line := move.normalized() if move.length() > 0.3 else _f.forward()
	for turn: float in [0.0, 0.6, -0.6]:
		if _try(line.rotated(Vector3.UP, turn), REACH if wants else REFLEX_REACH):
			_auto = 0.0 if wants else REFLEX_TIME
			_reflexed = not wants
			return true
	return false


func _try(line: Vector3, reach: float) -> bool:
	var feet := _f.driver.global_position
	var driver := _f.driver
	var above := feet + line * reach
	var down := driver.look(above + Vector3.UP * 1.95, above + Vector3.UP * 0.7, Layers.WORLD)
	if down.is_empty() or down.normal.y < 0.75:
		return false
	var top: float = down.position.y
	var wall := driver.look(Vector3(feet.x, top - 0.12, feet.z), Vector3(above.x, top - 0.12, above.z), Layers.WORLD)
	if wall.is_empty() or absf(wall.normal.y) > 0.6:
		return false
	# Room for the body where we will hang, and for a head above the edge.
	var under := driver.look(feet + Vector3.UP * 0.2, feet + Vector3.DOWN * 0.35, Layers.WORLD)
	if not under.is_empty() or not driver.look(down.position + Vector3.UP * 0.05, down.position + Vector3.UP * 1.1, Layers.WORLD).is_empty():
		return false
	var out: Vector3 = wall.normal
	out.y = 0.0
	out = out.normalized()
	_on = wall.collider as Node3D
	var back := _on.global_transform.affine_inverse()
	_lip_local = back * Vector3(wall.position.x, top, wall.position.z)
	_out_local = back.basis * out
	_f.strikes.cancel()
	_f.state = Fighter.State.HANGING
	_f.driver.flow = Vector3.ZERO
	_f.driver.leave_ground()
	Bus.ledge_caught.emit(_f)
	return true


func hang(dt: float) -> void:
	if not is_instance_valid(_on) or not _on.is_inside_tree():
		_let_go()
		return
	_auto = 0.0 if _f.is_held(Fighter.GRAB) else maxf(0.0, _auto - dt)
	if (not _f.is_held(Fighter.GRAB) and _auto <= 0.0) or _f.stamina <= 0.0:
		_let_go()
		return
	var edge := lip()
	var out := _outward()
	var goal := edge + out * OUT + Vector3.DOWN * HANG
	var driver := _f.driver
	driver.global_position = driver.global_position.lerp(goal, 1.0 - exp(-25.0 * dt))
	driver.flow = Vector3.ZERO
	_f.facing = lerp_angle(_f.facing, atan2(-out.x, -out.z), 1.0 - exp(-25.0 * dt))
	_f.spend(14.0 * dt)
	# The rest of the body just hangs.
	var body := _f.body
	for part: int in [Ragdoll.THIGH_L, Ragdoll.THIGH_R, Ragdoll.FOOT_L, Ragdoll.FOOT_R]:
		body.slack[part] = 0.88
	body.slack[Ragdoll.HIPS] = 0.6
	if _f.is_tapped(Fighter.KICK | Fighter.PUNCH) and _f.stamina >= 15.0:
		_leave(8.6)
		_f.strikes.begin(&"dropkick", -out)
	elif _f.is_tapped(Fighter.JUMP) or _f.is_tapped(Fighter.HEADBUTT) or _f.stick().dot(-out) > 0.6 and _auto <= 0.0 and _f.is_tapped(Fighter.GRAB):
		_leave(7.2)
		Bus.jumped.emit(_f)


func lip() -> Vector3:
	return _on.global_transform * _lip_local


func _outward() -> Vector3:
	var out := _on.global_transform.basis * _out_local
	out.y = 0.0
	return out.normalized()


func _let_go() -> void:
	drop()
	cooldown = 0.38


func _leave(up: float) -> void:
	_into = -_outward()
	_top = lip().y
	_f.state = Fighter.State.ACTIVE
	_on = null
	_climb = 0.6
	cooldown = 0.42
	_f.driver.flow = Vector3.UP * up
	_f.motion.play(&"climb", 1)


## The wall stops any forward speed until the hips clear the edge, so it is given then.
func _finish_climb() -> void:
	_climb -= 1.0 / 120.0
	if _f.driver.global_position.y > _top - FighterDriver.STEP + 0.05:
		var speed := _into * 3.1
		_f.driver.flow.x = speed.x
		_f.driver.flow.z = speed.z
		_climb = 0.0


## Landing makes the free catch available again.
func rest() -> void:
	_reflexed = false
	_climb = 0.0


func bend() -> void:
	if _f.state != Fighter.State.HANGING or _on == null:
		return
	var edge := lip()
	var out := _outward()
	for i in 2:
		var side := _f.left() * (0.23 if i == 0 else -0.23)
		_f.body.reach(Ragdoll.ARM_L + i, edge + side + Vector3.UP * 0.04 - out * 0.05, 1.0, side * 3.0 + out)
