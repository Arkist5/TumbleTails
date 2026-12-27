class_name GaleVent
extends Node3D
## A pinwheel set in the floor. Whoever stands on it floats up, and drifts for a moment after leaving.

const REACH := 0.95
const SPEED := 6.4
const DRIFT := 1.15
const FLOAT := 12.5

var height := 4.8
var chunk: StringName
var running := true
## How fast the wheel turns, 0..1: it whirs up under somebody.
var spin := 0.35
var wheel: Node3D
var _riders := {}
## How long each has been in the stream.
var _aloft := {}
## Where it puts down whoever just hangs there.
var _land := Vector3.ZERO


func setup(data: Dictionary, on: StringName) -> void:
	position = Vector3(data.at[0], data.at[1], data.at[2])
	height = data.height
	chunk = on
	_land = Vector3(data.land[0], position.y, data.land[1])


func reset() -> void:
	_riders.clear()
	_aloft.clear()
	running = true
	spin = 0.35


func _physics_process(delta: float) -> void:
	var busy := false
	if running:
		for fighter in Fighter.all:
			if fighter.state == Fighter.State.OUT or not fighter.is_node_ready():
				continue
			busy = _lift(fighter, delta) or busy
	spin = move_toward(spin, 1.0 if busy else 0.35 if running else 0.0, delta * 2.0)


func _lift(fighter: Fighter, delta: float) -> bool:
	var limp := fighter.is_limp()
	var at := fighter.center() - Vector3.UP * (0.3 if limp else 0.8)
	var gap := at - global_position
	var inside := Vector2(gap.x, gap.z).length() < REACH and gap.y > -0.5 and gap.y < height + 0.6
	if inside:
		if not _riders.has(fighter):
			Bus.arena_moment.emit(&"updraft", global_position, 0.25)
		_riders[fighter] = DRIFT
		_aloft[fighter] = _aloft.get(fighter, 0.0) + delta
		if _aloft[fighter] > 0.9 and gap.y > height * 0.55 and Vector2(fighter.intent.move).length() < 0.25:
			# Not steering: it leans over and sets you down.
			fighter.push((_land - global_position).normalized() * 11.0)
		var wanted := SPEED * clampf((height - gap.y) / 1.6, -0.6, 1.0)
		fighter.push(Vector3.UP * clampf(Tuning.GRAVITY + (wanted - fighter.velocity().y) * 7.0, 0.0, 70.0))
		return true
	if _riders.has(fighter):
		_riders[fighter] -= delta
		if _riders[fighter] <= 0.0 or fighter.is_grounded() and gap.y > 0.5:
			_riders.erase(fighter)
			_aloft.erase(fighter)
		elif fighter.velocity().y < 0.0:
			# Falling back is soft: enough to steer across to the next island.
			fighter.push(Vector3.UP * FLOAT)
	return false


func holds(at: Vector3) -> bool:
	var gap := at - global_position
	return running and Vector2(gap.x, gap.z).length() < REACH and gap.y > -0.5 and gap.y < height
