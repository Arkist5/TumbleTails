extends SceneTree
## Every button does what it did in the old game, on a pad and on both halves of a keyboard.

const PAD := {
	JOY_BUTTON_Y: "jump", JOY_BUTTON_X: "punch", JOY_BUTTON_A: "kick", JOY_BUTTON_B: "headbutt",
	JOY_BUTTON_RIGHT_SHOULDER: "guard", JOY_BUTTON_LEFT_STICK: "run",
}
const LEFT := {KEY_SPACE: "jump", KEY_F: "punch", KEY_G: "kick", KEY_H: "headbutt", KEY_E: "grab", KEY_X: "guard"}
const RIGHT := {KEY_I: "jump", KEY_J: "punch", KEY_K: "kick", KEY_L: "headbutt", KEY_O: "grab", KEY_B: "guard"}
const ALL := ["jump", "punch", "kick", "headbutt", "grab", "guard", "run"]

var kit: RefCounted
var players: Node
var intent: RefCounted


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	kit = load("res://tests/front_kit.gd").new(self, "buttons")
	await kit.open_game()
	players = kit.main.players
	# The menus must not react while every button is being tried.
	for link in players.menu.get_connections():
		players.menu.disconnect(link.callable)
	intent = load("res://core/intent.gd").new()
	players.sit(0, players.call(&"_pad", 0))
	for button: int in PAD:
		await _only(PAD[button], func(down: bool) -> void: kit.pad_state(button, down), "pad")
	for axis: int in [JOY_AXIS_TRIGGER_RIGHT, JOY_AXIS_TRIGGER_LEFT]:
		await _only("grab" if axis == JOY_AXIS_TRIGGER_RIGHT else "run", func(down: bool) -> void: kit.axis(axis, 0.9 if down else 0.0), "trigger")
	var dpad := [JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN]
	for index in 4:
		await _emote(index + 1, func(down: bool) -> void: kit.pad_state(dpad[index], down), "pad")

	for half in 2:
		players.sit(0, players.halves[half])
		var keys: Dictionary = [LEFT, RIGHT][half]
		var where: String = ["left keys", "right keys"][half]
		for code: int in keys:
			await _only(keys[code], func(down: bool) -> void: kit.key_state(code, down), where)
		await _only("run", func(down: bool) -> void: kit.key_state(KEY_SHIFT, down, KEY_LOCATION_RIGHT if half else KEY_LOCATION_LEFT), where)
		for index in 4:
			var code: int = [[KEY_1, KEY_2, KEY_3, KEY_4], [KEY_7, KEY_8, KEY_9, KEY_0]][half][index]
			await _emote(index + 1, func(down: bool) -> void: kit.key_state(code, down), where)
		var move: Array = [[KEY_W, KEY_S, KEY_A, KEY_D], [KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT]][half]
		var ways := [Vector2(0, -1), Vector2(0, 1), Vector2(-1, 0), Vector2(1, 0)]
		var right := true
		for index in 4:
			kit.key_state(move[index], true)
			_read()
			right = right and intent.move.is_equal_approx(ways[index])
			kit.key_state(move[index], false)
			_read()
		kit.check(right, "%s: four directions" % where)
		kit.key_state(move[0], true)
		kit.key_state(move[3], true)
		_read()
		kit.check(absf(intent.move.length() - 1.0) < 0.01, "%s: diagonals are no faster" % where)
		kit.key_state(move[0], false)
		kit.key_state(move[3], false)
		_read()

	players.sit(0, players.pads[0])
	kit.pad_state(JOY_BUTTON_X, true)
	kit.pad_state(JOY_BUTTON_X, false)
	_read()
	kit.check(intent.punch, "a tap shorter than a tick still punches")
	_read()
	kit.check(not intent.punch, "once")
	kit.axis(JOY_AXIS_LEFT_X, 0.15)
	_read()
	kit.check(intent.move == Vector2.ZERO, "a drifting stick stands still")
	kit.axis(JOY_AXIS_LEFT_X, 0.0)
	kit.axis(JOY_AXIS_LEFT_Y, -1.0)
	_read(PI * 0.5)
	kit.check(intent.move.distance_to(Vector2(-1, 0)) < 0.01, "up means away from the camera, wherever it stands")
	kit.axis(JOY_AXIS_LEFT_Y, 0.0)
	_circle()
	_trigger()
	_burst()
	kit.axis(JOY_AXIS_TRIGGER_RIGHT, 1)
	_read()
	players.settle(true)
	_read()
	kit.check(intent.grab, "holding RT through a pause keeps hold of whatever was carried")
	kit.axis(JOY_AXIS_TRIGGER_RIGHT, 0)
	kit.axis(JOY_AXIS_TRIGGER_RIGHT, 1)
	Input.flush_buffered_events()
	players.settle(true)
	_read()
	kit.check(not intent.grab, "letting go and pressing again in a menu ends the carry")
	kit.axis(JOY_AXIS_TRIGGER_RIGHT, 0)
	_read()
	kit.axis(JOY_AXIS_TRIGGER_RIGHT, 1)
	_read()
	players.settle()
	_read()
	kit.check(not intent.grab, "a fresh round still clears all controls")
	kit.axis(JOY_AXIS_TRIGGER_RIGHT, 0)
	_read()
	kit.pad_state(JOY_BUTTON_A, true)
	Input.flush_buffered_events()
	players.settle()
	_read()
	kit.check(not intent.kick, "the press that closed a menu does not kick")
	kit.pad_state(JOY_BUTTON_A, false)
	kit.pad_state(JOY_BUTTON_A, true)
	_read()
	kit.check(intent.kick, "the next one does")
	await kit.finish()


func _circle() -> void:
	var slowest := 1.0
	var fastest := 0.0
	var error := 0.0
	var gentle := 0.0
	var idle := true
	for degree in 360:
		var way := Vector2.RIGHT.rotated(deg_to_rad(degree))
		var yaw := 0.71 * sin(deg_to_rad(degree))
		for reach: float in [0.18, 0.595, 1.0]:
			kit.axis(JOY_AXIS_LEFT_X, way.x * reach)
			kit.axis(JOY_AXIS_LEFT_Y, way.y * reach)
			_read(yaw)
			var move: Vector2 = intent.move
			if reach < 0.19:
				idle = idle and move.is_zero_approx()
			elif reach < 1.0:
				gentle = maxf(gentle, move.distance_to(way.rotated(-yaw) * 0.5))
			else:
				slowest = minf(slowest, move.length())
				fastest = maxf(fastest, move.length())
				error = maxf(error, absf(way.rotated(-yaw).angle_to(move)))
	kit.axis(JOY_AXIS_LEFT_X, 0.0)
	kit.axis(JOY_AXIS_LEFT_Y, 0.0)
	_read()
	print("  pad circle %.4f to %.4f, maximum error %.2f degrees, half pace error %.3f" % [slowest, fastest, rad_to_deg(error), gentle])
	kit.check(idle, "drift at any heading stays still")
	kit.check(slowest > 0.999 and fastest < 1.001, "the outer rim gives full speed in every direction")
	kit.check(error < 0.001 and gentle < 0.001, "the pad aims true even at half speed as the camera turns")


func _trigger() -> void:
	kit.axis(JOY_AXIS_TRIGGER_RIGHT, 0.37)
	_read()
	kit.check(not intent.grab, "resting a finger on the trigger does not grab")
	kit.axis(JOY_AXIS_TRIGGER_RIGHT, 0.40)
	_read()
	var held: bool = intent.grab
	for sample: float in [0.36, 0.40, 0.37, 0.35, 0.39]:
		kit.axis(JOY_AXIS_TRIGGER_RIGHT, sample)
		_read()
		held = held and intent.grab
	kit.check(held, "a wavering trigger keeps hold of the prize")
	kit.axis(JOY_AXIS_TRIGGER_RIGHT, 0.24)
	_read()
	kit.check(not intent.grab, "lifting the finger releases at once")
	kit.axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	_read()


func _burst() -> void:
	for index in 7:
		kit.pad_state(JOY_BUTTON_RIGHT_SHOULDER, index % 2 == 0)
	for frame in 9:
		_read()
	kit.check(intent.guard, "a full input buffer settles on the actual button position")
	kit.pad_state(JOY_BUTTON_RIGHT_SHOULDER, false)
	_read()
	kit.check(not intent.guard, "the next release gets through")


func _read(yaw := 0.0) -> void:
	Input.flush_buffered_events()
	players.fill(intent, 0, yaw)


func _only(name: String, press: Callable, where: String) -> void:
	press.call(true)
	_read()
	var down := ALL.filter(func(button: String) -> bool: return intent.get(button))
	press.call(false)
	_read()
	kit.check(down == [name] and not intent.get(name), "%s: %s" % [where, name])


func _emote(number: int, press: Callable, where: String) -> void:
	press.call(true)
	_read()
	var got: int = intent.emote
	press.call(false)
	_read()
	kit.check(got == number and intent.emote == 0, "%s: emote %d" % [where, number])
