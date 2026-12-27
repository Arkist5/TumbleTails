class_name BossProp
extends RuinsProp
## Toys to throw. One that hits Grumblegear stings him; one that falls off comes back out of the toybox.

const AWAY := 3.5

var arena: Node
var _gone_for := 0.0


static func add_kinds() -> void:
	KINDS.alpha = {mass = 9.0, hurt = 1.0, breaks = INF, sound = &"wood"}
	KINDS.marble = {mass = 11.0, hurt = 1.05, breaks = INF, sound = &"stone"}
	KINDS.reel = {mass = 7.0, hurt = 0.95, breaks = INF, sound = &"wood"}


func _touched(other: Node) -> void:
	# Everybody is a friend here: toys that he bats about or that drop from the sky hurt no animal.
	if RuinsBell.fighter_of(other):
		return
	if other is BossPart and thrower and _was.length() > 4.0 and _art.visible:
		var by := thrower
		thrower = null
		(other as BossPart).struck(by, &"throw", minf(_was.length(), 13.0), global_position, _was.normalized())
		return
	super(other)


func _physics_process(delta: float) -> void:
	super(delta)
	if is_gone():
		_gone_for -= delta
		if _gone_for <= 0.0:
			_come_back()
	elif global_position.y < -6.5:
		lose()
		_gone_for = AWAY


func _come_back() -> void:
	reset()
	var x := randf_range(-3.5, 3.5)
	global_position = Vector3(x, 5.0, -6.4)
	linear_velocity = Vector3(randf_range(-2, 2), 4.0, randf_range(4.0, 7.5))
	reset_physics_interpolation()
	Bus.mode_moment.emit(&"boss_toy", global_position, 0.2)
