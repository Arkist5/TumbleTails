extends SceneTree
## Two on one keyboard: a key held down while somebody joins or leaves does not leave a cursor running by itself.
## godot --headless --fixed-fps 60 --path godot -s tests/hunt_keys.gd

var kit: RefCounted
var main: Node
var steps := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	kit = load("res://tests/front_kit.gd").new(self, "hunt_keys")
	await kit.open_game()
	main = kit.main
	main.players.menu.connect(func(action: StringName, _device: RefCounted) -> void: steps += int(action in [&"up", &"down", &"left", &"right"]))
	main.go(&"lineup")
	await kit.seconds(1.0)
	main.players.stand_all()
	main.page.open()
	await kit.key(KEY_ENTER)
	var alone: int = main.players.seat_of(main.players.halves[0])
	kit.check(alone == 0, "the left half plays alone")
	# The right half still steers for them, until it joins.
	kit.key_state(KEY_RIGHT, true)
	await kit.frames(5)
	await kit.key(_ok_of(1))
	kit.check(main.players.count() == 2, "the right half joins with an arrow key down")
	kit.key_state(KEY_RIGHT, false)
	await kit.frames(5)
	steps = 0
	await kit.seconds(2.0)
	kit.check(steps == 0, "and nobody's cursor runs by itself: %d steps" % steps)
	# Both hold the same way, and one lets go.
	kit.key_state(KEY_D, true)
	kit.key_state(KEY_RIGHT, true)
	await kit.frames(5)
	kit.key_state(KEY_RIGHT, false)
	steps = 0
	await kit.seconds(1.0)
	kit.check(steps >= 3, "the other one still goes on: %d steps" % steps)
	kit.key_state(KEY_D, false)
	await kit.frames(5)
	steps = 0
	await kit.seconds(1.0)
	kit.check(steps == 0, "until they let go too")
	await kit.finish()


func _ok_of(half: int) -> Key:
	var script: GDScript = load("res://front/play/device.gd")
	for code: Key in script.KEYS[half]:
		if script.KEYS_MENU.get(script.KEYS[half][code], script.KEYS[half][code]) == &"ok":
			return code
	return KEY_ENTER
