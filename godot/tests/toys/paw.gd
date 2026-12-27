extends ToyRig
## Picking up, carrying, throwing, dropping and running out, the same for every toy.


func run() -> void:
	for kind in Toy.KINDS:
		await _live(kind)
	await _swap()
	await _knocked_out()
	await _no_toy_is_as_before()
	done()


func _live(kind: StringName) -> void:
	await scene()
	var f := fighter(Vector3.ZERO)
	var toy := lay(kind, Vector3(0, 0.1, 0.8))
	await step(0.8)
	var stood := toy.global_position.y > -0.1 and toy.global_position.y < 0.4 and toy.global_basis.y.y > 0.7
	var hint := f.hand.prompt()
	await press(f, Fighter.GRAB)
	check(hint == &"grab" and f.hand.prompt() == (&"" if toy.frees_paws() else &"punch"), "%s: the right buttons are shown" % kind)
	check(stood and f.hand.toy == toy, "%s stands on the floor and a tap of grab picks it up" % kind)
	await step(0.8)
	check(f.hand.toy == toy, "%s stays in the paw without holding the button" % kind)
	var paw := f.body.bone_at(Ragdoll.PAW_R).origin
	check(toy.global_position.distance_to(paw) < 0.9, "%s sits at the paw (%.2f m)" % [kind, toy.global_position.distance_to(paw)])
	# Walk, jump and kick with it.
	f.intent.move = Vector2(0, 1)
	await step(0.6)
	f.intent.move = Vector2.ZERO
	var walked := f.global_position.z
	var kicks := [0]
	var count := func(who: Fighter, move: StringName) -> void: kicks[0] += int(who == f and move == &"kick")
	Bus.swung.connect(count)
	await press(f, Fighter.KICK)
	await step(0.8)
	Bus.swung.disconnect(count)
	check(walked > 1.0 and kicks[0] == 1 and f.hand.toy == toy, "%s: walks %.1f m and kicks with it" % [kind, walked])
	if toy.frees_paws():
		await step(ToyTuning.IN_HAND)
		check(not is_instance_valid(toy) and f.hand.toy == null and heard.has(&"toy_break"), "%s falls apart after its time" % kind)
		return
	f.intent.grab = true
	await step(0.1)
	await press(f, Fighter.PUNCH)
	f.intent.grab = false
	await step(0.1)
	var speed := Vector2(toy.linear_velocity.x, toy.linear_velocity.z).length()
	check(f.hand.toy == null and toy.where == Toy.Where.LOOSE and speed > 5.0, "%s: grab and punch throw it (%.1f m/s)" % [kind, speed])
	await step(1.0)
	f.hand.take(toy)
	await step(ToyTuning.IN_HAND + 0.6)
	check(not is_instance_valid(toy) and f.hand.toy == null and heard.has(&"toy_break"), "%s falls apart after its time" % kind)


func _swap() -> void:
	await scene()
	var f := await holder(&"glove")
	var old := f.hand.toy
	var other := lay(&"pie", f.global_position + f.forward() * 0.7)
	await step(0.4)
	await press(f, Fighter.GRAB)
	await step(0.2)
	check(f.hand.toy == other and old.where == Toy.Where.LOOSE, "a second toy is swapped in, the first is put down")
	# With somebody right there, the same press is for them.
	await scene()
	f = await holder(&"glove")
	old = f.hand.toy
	other = lay(&"pie", f.global_position + f.left() * 0.7)
	var rival := fighter(f.global_position + f.forward() * 0.95, f.facing + PI)
	await step(0.4)
	f.intent.grab = true
	await step(0.7)
	check(f.holding() == rival and f.hand.toy == old and other.is_free(), "a rival in reach comes before another toy")
	f.intent.grab = false


func _knocked_out() -> void:
	await scene()
	var f := await holder(&"mallet")
	var toy := f.hand.toy
	var by := fighter(Vector3(0, 0, -1.2))
	f.take_hit(by, &"haymaker", 11.0, f.center(), Vector3(0, 0.3, 1).normalized())
	await step(0.6)
	check(f.state == Fighter.State.KNOCKED_OUT and f.hand.toy == null and toy.is_free(), "a knock-out drops it")
	var time := toy.left
	by.hand.take(toy)
	await step(0.2)
	check(by.hand.toy == toy and time < ToyTuning.IN_HAND and toy.left < time, "somebody else can have it, for the time that is left")


func _no_toy_is_as_before() -> void:
	await scene()
	var f := fighter(Vector3.ZERO)
	await step(0.3)
	var push := Vector3(3, 1, -2)
	check(f.hand.pace() == 1.0 and f.hand.agility() == 1.0 and f.hand.sheltered(push) == push and f.hand.steer(push) == push and not f.hand.shields(null, 9.0, push, push), "with empty paws nothing is different")
