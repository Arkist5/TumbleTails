class_name EmberHeat
extends Node3D
## Hot tails. A yelp, a pop into the air, three seconds of running faster with a smoking bottom,
## and whoever you bump into gets it next, and gets launched.

const LASTS := 3.2
## Upward speed of the pop.
const POP := 6.6
## Extra metres per second while hot.
const HURRY := 2.3
const REACH := 1.0
## Freshly hot tails do not pass on at once, and a tail that has just cooled stays cool a while.
const FRESH := 0.4
const REST := 1.7
const LAUNCH := 8.2

var look: EmberLook
## Fighter -> {left, age, by}
var hot := {}
var _rest := {}


func _ready() -> void:
	Bus.grabbed.connect(_on_grabbed)


func reset() -> void:
	for fighter: Variant in hot.keys():
		if is_instance_valid(fighter):
			cool(fighter)
	hot.clear()
	_rest.clear()


func is_hot(fighter: Fighter) -> bool:
	return hot.has(fighter)


## `by` is whoever turned the heat on them, if anybody did.
func catch_fire(fighter: Fighter, by: Fighter, pop := POP) -> bool:
	if hot.has(fighter) or _rest.has(fighter) or fighter.state == Fighter.State.OUT or fighter.safe > 0.0:
		return false
	if by == fighter or fighter.is_ally(by):
		by = null
	if by:
		fighter.note_hit(by)
	hot[fighter] = {left = LASTS, age = 0.0, by = by}
	hop(fighter, pop)
	fighter.skin.set_mood(&"scared", LASTS)
	look.light_tail(fighter)
	Bus.arena_moment.emit(&"ember_yelp", fighter.center(), 0.35)
	return true


## One shove upward, standing or limp.
static func hop(fighter: Fighter, speed: float, side := Vector3.ZERO) -> void:
	var already := maxf(0.0, fighter.velocity().y)
	fighter.push((Vector3.UP * maxf(0.0, speed - already) + side) * Engine.physics_ticks_per_second)


func cool(fighter: Fighter) -> void:
	if not hot.has(fighter):
		return
	hot.erase(fighter)
	_rest[fighter] = REST
	look.put_out(fighter)


func _physics_process(delta: float) -> void:
	for fighter: Variant in _rest.keys():
		_rest[fighter] -= delta
		if _rest[fighter] <= 0.0:
			_rest.erase(fighter)
	for who: Variant in hot.keys():
		if not is_instance_valid(who):
			hot.erase(who)
			continue
		var fighter: Fighter = who
		var tail: Dictionary = hot[fighter]
		tail.left -= delta
		tail.age += delta
		if tail.left <= 0.0 or fighter.state == Fighter.State.OUT:
			cool(fighter)
			continue
		if fighter.state == Fighter.State.ACTIVE:
			fighter.push(fighter.stick() * HURRY * (Tuning.RATE_RUN if fighter.is_grounded() else Tuning.RATE_AIR))
		if tail.age > FRESH:
			_look_for_a_victim(fighter)


func _look_for_a_victim(fighter: Fighter) -> void:
	for other in Fighter.all:
		if other == fighter or hot.has(other) or _rest.has(other) or other.state == Fighter.State.OUT:
			continue
		var gap := other.center() - fighter.center()
		if absf(gap.y) < 1.1 and Vector2(gap.x, gap.z).length() < REACH:
			pass_on(fighter, other)
			return


func pass_on(from: Fighter, to: Fighter) -> void:
	if not hot.has(from) or hot.has(to) or from.is_ally(to) or to.safe > 0.0:
		return
	var away := to.center() - from.center()
	away.y = 0.0
	away = away.normalized() if away.length() > 0.05 else from.forward()
	cool(from)
	_rest.erase(to)
	to.take_hit(from, &"prop", LAUNCH, to.center() - away * 0.3, (away + Vector3.UP * 0.7).normalized())
	catch_fire(to, from, 4.6)
	look.puff(to.center(), 1.0)


func _on_grabbed(fighter: Fighter, target: Node3D) -> void:
	var other := target as Fighter
	if other == null:
		return
	if hot.has(fighter) and hot[fighter].age > FRESH:
		pass_on(fighter, other)
	elif hot.has(other):
		pass_on(other, fighter)
