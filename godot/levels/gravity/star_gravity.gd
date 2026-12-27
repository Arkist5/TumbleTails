class_name StarGravity
extends Node3D
## Which way down is, and how much of it. Runs the rhythm, pushes every animal, tells every prop,
## and makes heavy landings shake the floor.

enum Pull { NORMAL, MOON, HEAVY }

const FORCE := [20.0, 7.0, 31.0]
const OVER := 36.0
const LASTS := [9.0, 10.5, 8.0]
const MOMENTS: Array[StringName] = [&"normal_warp_up", &"moon_warp_up", &"heavy_warp_down"]
const TEXT := ["Gravity is back to normal!", "Moon gravity: jump high!", "Heavy gravity: stomp!"]
## Lights and chimes for this long before a change.
const TELL := 1.8
## A struck dial takes this long to come round.
const SPIN := 1.3
const REST := 1.6
## Landing at least this fast in heavy gravity is a stomp.
const STOMP := 7.6

signal turning(to: int, seconds: float)
signal turned(to: int)
signal stomped(at: Vector3, power: float)

var pull := Pull.NORMAL
var running := false
## Seconds until the next change.
var left := 0.0
var warned := false
## Who struck the dial for the change that is coming, or made the last one.
var by: Fighter
var props: Array[RuinsProp] = []
var force := 20.0
var map: StarMap
var _since := 99.0
var _told := {}


func _ready() -> void:
	Bus.landed.connect(_on_landed)


func reset() -> void:
	running = false
	pull = Pull.NORMAL
	force = FORCE[0]
	left = LASTS[0]
	warned = false
	by = null
	_since = 99.0
	_told.clear()
	_tell_props()


func next() -> int:
	return (pull + 1) % 3


## 0 long after a change .. 1 now.
func nearness() -> float:
	return clampf(1.0 - left / LASTS[pull], 0.0, 1.0)


## A blow to the dial brings the next state at once, for everybody.
func strike(who: Fighter) -> bool:
	if not can_strike():
		return false
	by = who
	left = SPIN
	_tell()
	return true


func _tell() -> void:
	warned = true
	turning.emit(next(), left)
	Bus.arena_moment.emit(&"gravity_chime", global_position + Vector3.UP, 0.5)
	Bus.arena_warning.emit(&"gravity", TEXT[next()])


func _physics_process(delta: float) -> void:
	_since += delta
	if running:
		left -= delta
		if not warned and left <= TELL:
			by = null
			_tell()
		if left <= 0.0:
			_turn()
	force = lerpf(force, FORCE[pull], 1.0 - exp(-7.0 * delta))
	for fighter in Fighter.all:
		# Feet on the floor feel nothing, and an animal standing still can go on resting.
		if fighter.state == Fighter.State.OUT or fighter.is_grounded() or fighter.state == Fighter.State.HANGING:
			continue
		var extra := Tuning.GRAVITY - _force_at(fighter.center())
		if absf(extra) > 0.05:
			fighter.push(Vector3.UP * extra)


## Space beyond the floor is no place to float about in: whoever goes over goes down.
func _force_at(at: Vector3) -> float:
	if at.y < -0.5:
		return maxf(force, OVER)
	if force < Tuning.GRAVITY:
		var flat := Vector2(at.x, at.z)
		var past := flat.length() - map.rim(flat.angle())
		return lerpf(force, Tuning.GRAVITY, smoothstep(2.4, 3.8, past)) if past > 2.4 else force
	return force


func _turn() -> void:
	pull = next() as Pull
	left = LASTS[pull]
	warned = false
	_since = 0.0
	_tell_props()
	turned.emit(pull)
	Bus.arena_moment.emit(MOMENTS[pull], global_position + Vector3.UP, 0.75)
	if by == null or not is_instance_valid(by):
		return
	# Whoever was over nothing when the ground's pull changed can thank the one who changed it.
	for fighter in Fighter.all:
		if fighter != by and fighter.state != Fighter.State.OUT and not fighter.is_grounded() and not map.is_floor(fighter.center()):
			fighter.note_hit(by)


func _tell_props() -> void:
	for prop in props:
		prop.gravity_scale = FORCE[pull] / Tuning.GRAVITY
		prop.linear_damp = 0.35 if pull == Pull.MOON else 0.0
		if pull != Pull.MOON or prop.is_gone() or prop.freeze:
			continue
		# Loose things lift off and turn over, each its own way.
		prop.sleeping = false
		prop.linear_velocity += Vector3(randf_range(-0.4, 0.4), randf_range(2.2, 3.4), randf_range(-0.4, 0.4))
		prop.angular_velocity += Vector3(randf_range(-1.4, 1.4), randf_range(-1.4, 1.4), randf_range(-1.4, 1.4))


func _on_landed(fighter: Fighter, speed: float) -> void:
	if pull != Pull.HEAVY or not running or speed < STOMP or _told.get(fighter, 0.0) > Time.get_ticks_msec():
		return
	_told[fighter] = Time.get_ticks_msec() + 250
	var at := fighter.center() - Vector3.UP * 0.75
	var power := clampf(remap(speed, STOMP, 15.0, 3.6, 8.6), 3.6, 8.6)
	var reach := remap(power, 3.6, 8.6, 2.1, 3.6)
	stomped.emit(at, power / 8.6)
	Bus.arena_moment.emit(&"gravity_stomp", at, power / 9.0)
	var who := fighter if not fighter.is_limp() else fighter.last_hit_by
	for other in Fighter.all:
		if other == fighter or other.state == Fighter.State.OUT or not other.is_grounded() or fighter.is_ally(other):
			continue
		var gap := other.center() - fighter.center()
		if absf(gap.y) > 1.0:
			continue
		gap.y = 0.0
		if gap.length() < reach:
			var close := 1.0 - 0.5 * gap.length() / reach
			other.take_hit(who if who != other else null, &"stomp", power * close, at, (gap.normalized() + Vector3.UP * 0.5).normalized())


func can_strike() -> bool:
	return running and not warned and _since >= REST
