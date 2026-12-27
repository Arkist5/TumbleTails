extends ToyRig
## Boxing glove on a spring: long reach, kicks back, rockets off a wall, and a perfect guard laughs at it.


func run() -> void:
	await _far()
	await _too_far()
	await _wall()
	await _side_step()
	done()


func _far() -> void:
	await scene()
	var f := await holder(&"glove")
	var b := fighter(Vector3(0, 0, 4.0), PI)
	await step(0.3)
	var from := b.center().z
	await press(f, Fighter.PUNCH)
	await step(1.0)
	check(hits_by(&"toy_glove") == 1 and hits[0].by == f, "hits somebody 4 m away once")
	check(b.center().z - from > 0.8, "pushes them %.1f m" % (b.center().z - from))
	check(f.global_position.z < -0.1, "and the shooter %.2f m back" % -f.global_position.z)
	check(not f.hand.toy.busy and f.hand.toy.uses == ToyTuning.GLOVE.uses - 1, "back in its box")


func _too_far() -> void:
	await scene()
	var f := await holder(&"glove")
	fighter(Vector3(0, 0, 7.0), PI)
	await step(0.3)
	await press(f, Fighter.PUNCH)
	await step(1.0)
	check(hits_by(&"toy_glove") == 0, "7 m is out of reach")


func _wall() -> void:
	await scene()
	var f := await holder(&"glove")
	block(Vector3(0, 1.5, 2.6), Vector3(6, 3, 1))
	await step(0.1)
	await press(f, Fighter.PUNCH)
	await step(1.2)
	check(f.global_position.z < -1.5 and heard.has(&"toy_glove_wall"), "off a wall it is a rocket: %.1f m" % -f.global_position.z)
	check(f.state == Fighter.State.ACTIVE, "still on their feet")


func _side_step() -> void:
	await scene()
	var f := await holder(&"glove")
	var b := fighter(Vector3(0, 0, 4.0), PI / 2)
	await step(0.3)
	b.intent.move = Vector2(1, 0)
	b.intent.run = true
	await press(f, Fighter.PUNCH)
	await step(1.0)
	check(hits_by(&"toy_glove") == 0, "somebody running across is missed")
