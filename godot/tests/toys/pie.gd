extends ToyRig
## Cream pie: in the face, eyes shut, and a perfect guard sends it home.


func run() -> void:
	await _face()
	await _guard()
	await _return()
	done()


func _face() -> void:
	await scene()
	var f := await holder(&"pie")
	var b := fighter(Vector3(0, 0, 4.0), PI)
	await step(0.3)
	await press(f, Fighter.PUNCH)
	await step(0.9)
	check(hits_by(&"toy_pie") == 1 and hits[0].by == f, "hits a face 4 m away")
	check(b.hand.creamed > 1.0 and heard.has(&"toy_pie_splat"), "blinded for a while")
	check(b.state == Fighter.State.ACTIVE, "but not knocked down")
	b.intent.move = Vector2(0, 1)
	var from := b.global_position
	var bend := [0.0]
	await step(1.0, func(_t: float) -> void: bend[0] = maxf(bend[0], absf(b.global_position.x - from.x)))
	check(bend[0] > 0.3, "stumbles %.1f m off the straight" % bend[0])
	b.intent.move = Vector2.ZERO
	await step(2.0)
	check(b.hand.creamed <= 0.0 and f.hand.toy.uses == ToyTuning.PIE.uses - 1, "wiped off again, pies left")


func _guard() -> void:
	await scene()
	var f := await holder(&"pie")
	var b := fighter(Vector3(0, 0, 4.0), PI)
	b.intent.guard = true
	await step(0.6)
	await press(f, Fighter.PUNCH)
	await step(0.9)
	check(b.hand.creamed <= 0.0 and heard.has(&"toy_pie_splat"), "a guard takes it on the paws")


func _return() -> void:
	await scene()
	var f := await holder(&"pie")
	var b := fighter(Vector3(0, 0, 4.0), PI)
	await step(0.3)
	await press(f, Fighter.PUNCH)
	await step(1.6, func(_t: float) -> void:
		for bit in get_tree().get_nodes_in_group(&"toy_bits"):
			b.intent.guard = (bit as Node3D).global_position.z > 2.3)
	check(f.hand.creamed > 0.0 and b.hand.creamed <= 0.0, "a perfect guard sends it back")
