extends SceneTree
## The animals have a life of their own, and it never gets in the way of the player: idles come and are cut the
## tick somebody touches a button, the winner's own dance survives the match's bow, and swimming follows the water.

const DT := 1.0 / 120.0
const SURFACE := 0.85

var _failed := 0
var _moves: GDScript
var _states: Dictionary


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_moves = load("res://motion/moves.gd")
	_states = load("res://fighter/fighter.gd").State
	_everyone_has_their_own()
	for animal: int in [0, 4, 7, 10]:
		_boredom(animal)
		_bow(animal)
		_swims(animal)
	_reacts()
	_steps_big()
	print("motion_alive: ", "%d failed" % _failed if _failed else "all well")
	quit(1 if _failed else 0)


func _check(good: bool, what: String) -> void:
	if not good:
		_failed += 1
		printerr("FAIL ", what)


func _make(animal: int) -> Node3D:
	var actor: Node3D = load("res://motion/stand_in.gd").new()
	actor.animal = animal
	root.add_child(actor)
	return actor


func _everyone_has_their_own() -> void:
	var flavours: GDScript = load("res://motion/flavour.gd")
	var moods: Dictionary = load("res://animals/moods.gd").ALL
	var seen := {}
	for animal in 12:
		var flavour: RefCounted = flavours.of(animal)
		_check(not seen.has(flavour.id), "%s shares its flavour" % flavour.id)
		seen[flavour.id] = true
		for kind: String in ["victory_", "fidget_", "antic_"]:
			_check(_moves.names().has(kind + String(flavour.id)), "no %s%s" % [kind, flavour.id])
		_check(_moves.names().has(String(flavour.loses)), "%s loses with an unknown %s" % [flavour.id, flavour.loses])
		for face: StringName in [flavour.wins, flavour.idle_face]:
			_check(moods.has(face), "%s has no face %s" % [flavour.id, face])
	for move: String in _moves.names():
		for face: Array in _moves.find(StringName(move)).faces:
			_check(moods.has(StringName(face[1])), "%s pulls an unknown face %s" % [move, face[1]])


## Left alone it fidgets, then does something bigger. Any button ends that within the same tick.
func _boredom(animal: int) -> void:
	var actor := _make(animal)
	var small := false
	var big := false
	var cuts := 0
	var buttons := ["move", "jump", "punch", "kick", "headbutt", "grab", "guard"]
	for tick in 120 * 60:
		actor.tick(DT)
		var move := String(actor.motion.playing())
		small = small or move.begins_with("fidget_")
		big = big or move.begins_with("antic_")
		if big and cuts < buttons.size() and move != "" and actor.motion.clip_time() > 0.3:
			var button: String = buttons[cuts]
			actor.intent.set(button, Vector2(0, 0.2) if button == "move" else true)
			actor.tick(DT)
			_check(not actor.motion.clip() or not actor.motion.clip().soft, "%s goes on with %s while %s is pressed" % [actor.motion.flavour.id, move, button])
			actor.intent.set(button, Vector2.ZERO if button == "move" else false)
			cuts += 1
		if cuts == buttons.size():
			break
		if big and move == "":
			actor.motion.play(&"antic" if cuts % 2 else &"fidget")
	_check(small, "animal %d never fidgets" % animal)
	_check(big, "animal %d never does anything bigger" % animal)
	_check(cuts == buttons.size(), "animal %d: only %d buttons tried" % [animal, cuts])
	actor.free()


## Match makes the winner dance with the plain dance emote. The animal's own dance is meant.
func _bow(animal: int) -> void:
	var actor := _make(animal)
	var rival := _make((animal + 1) % 12)
	for tick in 60:
		actor.tick(DT)
		rival.tick(DT)
	var bus := root.get_node("Bus")
	bus.round_ended.emit(actor)
	for tick in 120:
		if tick == 90:
			actor.motion.play(&"dance")
			rival.motion.play(&"dance")
		actor.tick(DT)
		rival.tick(DT)
	_check(actor.motion.playing().begins_with("victory_"), "the winner does %s" % actor.motion.playing())
	_check(rival.motion.playing() == rival.motion.flavour.loses, "the loser does %s" % rival.motion.playing())
	bus.round_started.emit(2)
	_check(actor.motion.playing() == &"", "still dancing in the next round")
	actor.motion.play(&"dance")
	_check(actor.motion.playing() == &"dance", "the dance emote does %s in a fight" % actor.motion.playing())
	actor.free()
	rival.free()


func _swims(animal: int) -> void:
	var actor := _make(animal)
	var motion: Node = actor.motion
	var bases: Dictionary = motion.Base
	actor.float_free = true
	actor.grounded = false
	motion.inputs.water = SURFACE
	var hips: int = motion.rig.bone("hips")
	_float_for(actor, 1.0, 0.0)
	_check(motion.base == bases.SWIM, "does not swim")
	_check(motion.swim.lay < 0.15, "lies down to tread water")
	_check(motion.pose[hips].basis.y.y > 0.85, "treads water lying down")
	_float_for(actor, 1.2, 2.4)
	_check(motion.swim.lay > 0.8, "does not stretch out to swim")
	_check(motion.pose[hips].basis.y.z > 0.6, "swims standing up")
	var before: int = motion.swim.strokes()
	_float_for(actor, 1.0, 2.4)
	_check(motion.swim.strokes() - before in range(2, 9), "%d strokes a second" % (motion.swim.strokes() - before))
	# Swimming as hard as it can and still going backwards.
	motion.inputs.current = Vector3(0, 0, -4)
	motion.inputs.peril = 1.0
	_float_for(actor, 1.0, 2.4)
	_check(motion.swim.panic > 0.8, "keeps calm at the brink")
	_check(actor.skin.feeling == &"scared", "looks %s at the brink" % actor.skin.feeling)
	motion.inputs.water = 0.0
	motion.inputs.peril = 0.0
	motion.inputs.current = Vector3.ZERO
	actor.intent.move = Vector2.ZERO
	actor.speed = Vector3.ZERO
	actor.float_free = false
	actor.grounded = true
	var shook := false
	for tick in 120:
		actor.tick(DT)
		shook = shook or motion.playing() == &"shake"
	_check(motion.base == bases.GROUND, "still swims on land")
	_check(shook, "does not shake the water off")
	actor.free()


func _float_for(actor: Node3D, seconds: float, ahead: float) -> void:
	actor.intent.move = Vector2(0, 1 if ahead > 0.0 else 0)
	actor.speed = Vector3(0, 0, ahead)
	for tick in int(seconds / DT):
		actor.tick(DT)


func _reacts() -> void:
	var actor := _make(3)
	var rival := _make(8)
	var motion: Node = actor.motion
	var bus := root.get_node("Bus")
	rival.global_position = Vector3(2.0, 0, 0.5)
	for tick in 40:
		actor.tick(DT)
		rival.tick(DT)
	bus.hit.emit(actor, rival, &"punch", 5.0, Vector3.ZERO, Vector3(-1, 0, 0))
	for tick in 30:
		actor.tick(DT)
	var usual := Vector3(-9, 0, 9)
	var seen: Vector3 = motion.wits.look(usual)
	_check(Vector2(seen.x - 2.0, seen.z - 0.5).length() < 0.6, "looks at %s after a hit from %s" % [seen, rival.global_position])
	for tick in 600:
		actor.tick(DT)
	bus.arena_moment.emit(&"crash", Vector3(1, 0, 1), 1.0)
	actor.tick(DT)
	_check(motion.playing() == &"startle", "stands there like a stone when something crashes down")
	for tick in 300:
		actor.tick(DT)
	motion.stop()
	# Somebody takes the floor away.
	actor.global_position.y = 9.0
	actor.grounded = false
	for tick in 40:
		actor.tick(DT)
	_check(motion.fright > 0.5, "falls without a care, %.2f" % motion.fright)
	_check(actor.skin.feeling == &"scared", "falls looking %s" % actor.skin.feeling)
	actor.free()
	rival.free()


## Poses run up to 8 ticks apart on a slow machine. Nothing may come apart in steps that long.
func _steps_big() -> void:
	var actor := _make(5)
	var motion: Node = actor.motion
	for tick in 600:
		if tick % 60 == 0:
			motion.inputs.dizzy = 1.0 if tick % 120 else 0.0
			motion.inputs.water = SURFACE if tick % 180 == 0 else 0.0
			actor.grounded = motion.inputs.water == 0.0
			actor.float_free = not actor.grounded
			motion.inputs.peril = 1.0
			motion.play([&"startle", &"shake", &"antic", &"victory"][tick / 60 % 4])
		actor.tick(8.0 / 120.0)
		for bone in ["hips", "head", "hand_L", "foot_R"]:
			var at: Transform3D = motion.pose[motion.rig.bone(bone)]
			if not at.is_finite() or at.origin.length() > 3.0:
				_check(false, "%s flies off at tick %d" % [bone, tick])
				return
	actor.free()
