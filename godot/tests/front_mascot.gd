extends SceneTree
## The animals in the menus: every part is made of moves that exist, they always end up where they belong, the show
## on the home screen plays through, and none of it leaks into a match or listens to one.

const DT := 1.0 / 60.0

var _failed := 0
var _heard := {}
var _bus: Node


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	seed(20261225)
	_bus = root.get_node("Bus")
	for entry in _bus.get_script().get_script_signal_list():
		var id: StringName = entry.name
		_bus.connect(id, (func(name: StringName) -> void: _heard[name] = true).bind(id).unbind(entry.args.size()))
	_parts()
	for animal: int in [0, 7, 11]:
		_lands(animal)
	_deaf()
	_show()
	_podium()
	_check(_heard.is_empty(), "the menus said something on the Bus: %s" % [_heard.keys()])
	print("front_mascot: ", "%d failed" % _failed if _failed else "all well")
	quit(1 if _failed else 0)


func _check(good: bool, what: String) -> void:
	if not good:
		_failed += 1
		printerr("FAIL ", what)


func _make(animal: int, at := Vector3.ZERO) -> Node3D:
	var mascot: Node3D = load("res://front/stage/mascot.gd").new(animal)
	mascot.position = at
	root.add_child(mascot)
	mascot.set_process(false)
	return mascot


func _live(mascots: Array, seconds: float, each := Callable()) -> void:
	for tick in ceili(seconds / DT):
		if each:
			each.call()
		for mascot: Node in mascots:
			mascot._process(DT)


func _strayed(mascot: Node3D) -> float:
	return mascot.global_spot().distance_to(mascot.global_position)


func _parts() -> void:
	var moves: GDScript = load("res://motion/moves.gd")
	var parts: Dictionary = load("res://front/stage/mascot.gd").PARTS
	for part: StringName in parts:
		for entry: Array in parts[part]:
			var move := StringName(entry[0])
			_check(move in [&"", &"loses", &"victory", &"fidget", &"antic"] or moves.has(move), "%s asks for %s, which is no move" % [part, move])
		var mascot := _make(9)
		mascot.play(part)
		var seen := {}
		_live([mascot], 14.0, func() -> void: seen[mascot._puppet.motion.playing()] = true)
		seen.erase(&"")
		_check(seen.size() >= 2, "%s has variety, saw %s" % [part, seen.keys()])
		_check(_strayed(mascot) < 0.05, "%s stays on its spot, %.2f m off" % [part, _strayed(mascot)])
		mascot.free()


func _lands(animal: int) -> void:
	var mascot := _make(animal, Vector3(3, 1.32, 1))
	mascot.arrive(1.5)
	_check(_strayed(mascot) > 1.2, "animal %d arrives from above" % animal)
	_live([mascot], 1.5)
	_check(_strayed(mascot) < 0.02, "animal %d lands on its step" % animal)
	mascot.play(&"cheer")
	mascot.hop()
	_live([mascot], 0.2)
	_check(_strayed(mascot) > 0.2, "animal %d hops" % animal)
	_live([mascot], 1.2)
	_check(_strayed(mascot) < 0.02, "animal %d comes down again" % animal)
	mascot.free()


## A match going on somewhere else is none of its business.
func _deaf() -> void:
	var mascot := _make(1)
	mascot.act(&"")
	_live([mascot], 0.5)
	_bus.round_ended.emit(null)
	_bus.arena_moment.emit(&"bang", Vector3.ZERO, 10.0)
	_heard.clear()
	_live([mascot], 1.0)
	_check(mascot._puppet.motion.playing() == &"", "a round that ends elsewhere leaves it alone, it did %s" % mascot._puppet.motion.playing())
	mascot.free()


func _show() -> void:
	var show: RefCounted = load("res://front/stage/home_show.gd").new()
	var home := Node3D.new()
	root.add_child(home)
	show.add_to(home)
	var blows := [0]
	show.on_blow = func(_at: Vector3) -> void: blows[0] += 1
	var everyone: Array = show.cast.values()
	for mascot: Node in everyone:
		mascot.set_process(false)
	for scene: Callable in [show._hello, show._groove, show._fight, show._sneeze, show._dance]:
		show.begin(scene)
		var closest := [9.0]
		_live(everyone, 13.0, func() -> void:
			if not show._script.is_empty():
				show.step(DT)
			closest[0] = minf(closest[0], everyone[0].global_spot().distance_to(everyone[1].global_spot())))
		_check(show._script.is_empty(), "%s comes to an end" % scene.get_method())
		_check(closest[0] > 0.8, "%s: pup and bunny run through each other, %.2f m" % [scene.get_method(), closest[0]])
		for mascot: Node3D in everyone:
			_check(_strayed(mascot) < 0.12, "%s: animal %d goes home, %.2f m off" % [scene.get_method(), mascot.animal, _strayed(mascot)])
			_check(mascot.mode == &"idle", "%s: animal %d idles after" % [scene.get_method(), mascot.animal])
	_check(blows[0] == 1, "one kick lands in the play fight, not %d" % blows[0])
	home.free()


## Everybody who played stands somewhere, nobody in somebody else, for two to eight animals.
func _podium() -> void:
	var stage: Node3D = load("res://front/stage/stage.gd").new()
	root.add_child(stage)
	for count in range(2, 9):
		var order: Array[int] = []
		for animal in count:
			order.append(animal)
		stage.show_podium(order)
		_check(stage._podium.size() == count, "%d on the podium, not %d" % [count, stage._podium.size()])
		_check(stage._podium[0].mode == &"dance", "the winner of %d dances" % count)
		_check(stage._podium[count - 1].mode == &"sulk", "the last of %d sulks" % count)
		for one: Node3D in stage._podium:
			for other: Node3D in stage._podium:
				_check(one == other or one.position.distance_to(other.position) > 0.95, "%d and %d share a spot" % [one.animal, other.animal])
	stage.free()
