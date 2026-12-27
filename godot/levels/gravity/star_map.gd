class_name StarMap
extends RuinsMap
## The observatory's floors. The two flights of steps are slopes on their own floor piece.


func _init() -> void:
	super("res://levels/gravity/star_layout.json")


func _prepare() -> void:
	for ramp: Dictionary in data.ramps:
		_add(ramp.id, ramp.id, points(ramp.poly), ramp.a, _fall_of(ramp.chunk), ramp.b, ramp.c)
	super()


## Distance from the middle to the end of the floor along a bearing, right now.
func rim(angle: float) -> float:
	var way := Vector2.from_angle(angle)
	for reach: float in [11.0, 10.4, 9.6, 8.6, 7.4, 6.4]:
		if surface_under(Vector3(way.x * reach, 4.0, way.y * reach), 0.6) >= 0:
			return reach
	return 4.9
