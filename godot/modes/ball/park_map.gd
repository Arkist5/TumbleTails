class_name ParkMap
## Where things are in the park. The Blender script reads the same file.

const RULE := "res://modes/ball/layout.json"

static var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(RULE))
## Goal line and touchline, metres from the centre spot.
static var line: float = data.line
static var side: float = data.side
static var corner: float = data.corner
## Half the hole in the boards at the halfway line.
static var gap: float = data.gap
static var board: float = data.board
## Half the goal mouth with the mittens in, and with them out of the way.
static var mouth: float = data.mouth
static var wide: float = data.wide
static var bar: float = data.bar
static var deep: float = data.deep


static func spots(key: String) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for at: Array in data[key]:
		out.append(Vector3(at[0], 0, at[1]))
	return out


## The inside of the boards from the goal at +x round to the goal at -x and back. x, z.
static func outline(steps := 8) -> PackedVector2Array:
	var out := PackedVector2Array()
	for quarter in 4:
		var way := Vector2(1 if quarter in [0, 3] else -1, 1 if quarter < 2 else -1)
		var middle := Vector2(line - corner, side - corner) * way
		for step in steps + 1:
			var turn := PI * 0.5 * (quarter + float(step) / steps)
			out.append(middle + Vector2(cos(turn), sin(turn)) * corner)
	return out


## Metres inside the boards; below zero is outside.
static func room(at: Vector3) -> float:
	var p := Vector2(absf(at.x), absf(at.z)) - Vector2(line - corner, side - corner)
	return corner - Vector2(maxf(p.x, 0.0), maxf(p.y, 0.0)).length() - minf(maxf(p.x, p.y), 0.0)


static func in_goal(at: Vector3) -> bool:
	return absf(at.x) > line - 0.6 and absf(at.x) < line + deep - 0.35 and absf(at.z) < wide - 0.25


## The goal a side attacks is at +x for side 0 and -x for side 1.
static func goal_way(team: int) -> float:
	return 1.0 if team == 0 else -1.0
