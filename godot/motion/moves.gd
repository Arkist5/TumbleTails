class_name MotionMoves
## Every hand-keyed move by name, baked once and shared.

const Defeats := preload("res://motion/moves_defeat.gd")

static var _all := {}


static func warm() -> void:
	if _all.is_empty():
		_all.merge(MotionMovesFight.build())
		_all.merge(MotionMovesBody.build())
		_all.merge(MotionMovesShow.build())
		_all.merge(MotionMovesToys.build())
		_all.merge(MotionMovesIdle.build())
		_all.merge(MotionMovesFeel.build())
		_all.merge(MotionMovesStage.build())
		_all.merge(Defeats.build())


static func find(move: StringName) -> MotionClip:
	warm()
	assert(_all.has(move), "unknown move " + move)
	return _all[move]


static func has(move: StringName) -> bool:
	warm()
	return _all.has(move)


static func names() -> Array:
	warm()
	return _all.keys()
