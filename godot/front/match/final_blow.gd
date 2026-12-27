class_name FinalBlow
extends RefCounted
## Spots the blow that ends a round while it is still in the air, so the slow motion and the
## camera push land on the hit and not on the splash far below.

const LOOK := 1.7
const STEP := 0.1

signal spotted(loser: Fighter, by: Fighter)

var victim: Fighter
var _wait := 0.0
var _used := false


func reset() -> void:
	victim = null
	_used = false


func on_blow(target: Fighter, power: float) -> void:
	if power > 4.0:
		victim = target
		# Let the physics take the hit before reading the speed it gave.
		_wait = 0.035


func watch(game: Match, delta: float) -> void:
	if _used or victim == null:
		return
	_wait -= delta
	if _wait > 0.0:
		return
	if game.fallen.has(victim) or _wait < -0.5:
		victim = null
		return
	if not _would_end(game) or victim.is_grounded() and victim.velocity().y < 0.5:
		return
	if _is_doomed(game):
		_used = true
		if game.tempo:
			game.tempo.slow_motion(0.28, 0.95)
		spotted.emit(victim, victim.last_hit_by if is_instance_valid(victim.last_hit_by) else null)


func _would_end(game: Match) -> bool:
	if game.mode.returns or game.gets_another_go(victim):
		return false
	var left := game.living()
	left.erase(victim)
	return left.size() == 1 or not left.is_empty() and game.setup.teams and left.all(func(other: Fighter) -> bool: return other.team == left[0].team)


## Follow the arc the victim is on. If it meets nothing solid on the way down, it is over.
func _is_doomed(game: Match) -> bool:
	var space := game.get_world_3d().direct_space_state
	var from := victim.center()
	var velocity := victim.velocity()
	for step in int(LOOK / STEP):
		velocity.y -= Tuning.GRAVITY * STEP
		var to := from + velocity * STEP
		var ray := PhysicsRayQueryParameters3D.create(from, to, 1)
		if not space.intersect_ray(ray).is_empty():
			return false
		from = to
	return from.y < game.arena.focus().position.y - 1.0
