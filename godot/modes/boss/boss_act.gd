class_name BossAct
extends RefCounted
## One thing Grumblegear does, from the first hint to the last wobble. It is over when tick() says so.

var boss: Boss
var rig: BossRig
var look: BossLook
var step := 0
## Seconds since the last next().
var since := 0.0
var age := 0.0
## Parts that hurt when bonked, as long as there is budget: how much this one opening may cost him.
var weak: Array[StringName] = []
var budget := 0.0
var left := 0.0
## Nothing at all hurts him now.
var tough := false


func begin() -> void:
	pass


func tick(_delta: float) -> bool:
	return true


func stop() -> void:
	pass


func run(delta: float) -> bool:
	age += delta
	since += delta
	return tick(delta)


func next(to := -1) -> void:
	step = step + 1 if to < 0 else to
	since = 0.0


## Show a soft spot for so many seconds.
func open(parts: Array[StringName], seconds: float, share := 0.27) -> void:
	weak = parts
	left = seconds * [1.3, 1.0, 0.86][boss.skill]
	budget = boss.full * share
	boss.opened()
	moment(&"boss_button", weak_at(), 0.1)


func close() -> void:
	weak = []


## Where the soft spot is, for arrows and friends.
func weak_at() -> Vector3:
	if weak.is_empty():
		return Vector3.INF
	match weak[0]:
		&"key": return rig.key_at()
		&"head": return rig.nose_at()
		&"glove_0": return rig.glove_at(0) + Vector3.UP * 0.4
	return rig.glove_at(1) + Vector3.UP * 0.4


## Where somebody coming from here should stand to hit it, and which way to face.
func hit_from(from: Vector3, seat: int) -> Dictionary:
	var at := weak_at()
	at.y = 0.0
	var apart := 1.32
	if weak[0] == &"key":
		var back := -rig.facing()
		var spot := rig.position + back * 2.72 + back.cross(Vector3.UP) * ((seat % 3) - 1) * 0.75
		return {spot = Vector3(spot.x, 0, spot.z), toward = -back}
	if weak[0] == &"head":
		at -= rig.facing() * 0.5
		apart = 1.6
	var gap := Vector3(from.x, 0, from.z) - at
	# From further off they spread out. Close by everybody stays on their own side.
	var spread := ((seat % 3) - 1) * 0.5 if gap.length() > 2.4 else 0.0
	gap = gap.normalized().rotated(Vector3.UP, spread) if gap.length() > 0.1 else Vector3.BACK
	return {spot = at + gap * apart, toward = -gap}


## Somebody hit him. True: dealt with here, nothing else happens.
func struck(_part: BossPart, _by: Fighter, _move: StringName, _power: float, _point: Vector3, _way: Vector3) -> bool:
	return false


## Somebody blocked this perfectly.
func parried(_by: Fighter) -> void:
	pass


## A wind-up mouse got him.
func stung() -> void:
	pass


## Is this a bad place to be in the next moments?
func threatens(_at: Vector3, _ahead: float) -> bool:
	return false


## Seconds since the mark stopped following anybody, or below 0.
func locked() -> float:
	return -1.0


func moment(id: StringName, at: Vector3, power: float) -> void:
	boss.moment(id, at, power)


static func flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0, v.z)
