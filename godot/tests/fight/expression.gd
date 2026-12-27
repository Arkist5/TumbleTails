extends FightRig
## Use actual fighters. Throttling is applied only as their bodies are drawn.


func run() -> void:
	await fresh()
	var one := fighter(Vector3.ZERO)
	var other := fighter(Vector3(0, 0, 2.4), PI)
	await step(0.2)
	for level in range(Overload.MOST + 1):
		Overload.level = level
		one.skin.set_mood(&"hurt", 0.4)
		await step(0.23)
		check(one.skin.mood == &"hurt", "load %d still shows a hit during the wince" % level)
		await step(0.22)
		check(one.skin.mood == &"calm", "load %d releases the face on time" % level)
	one.skin.set_mood(&"dizzy", 4.0)
	one.motion.play(&"dance")
	one.motion.wits.angry = 1.0
	one.skin.look_at_point(other.center())
	one.spawn(Vector3.ZERO, 0.0)
	check(one.motion.playing() == &"" and one.skin._face.daze == 0.0, "even the first frame at the same spawn is fresh")
	check(one.skin._look_left <= 0.0 and one.motion.inputs.look_at == Vector3.INF, "no stale look before the other bodies have moved")
	await step(0.1)
	check(one.skin.mood == &"calm" and one.motion.wits.angry == 0.0, "a new life clears the previous one")
	Overload.level = 0
	one.hurt.knock_out(0.72, other)
	await step(0.55)
	check(one.skin.mood == &"dizzy", "a real knockout has priority")
	one.hurt.thrown(other, Vector3.UP, Vector3.ZERO, 0.0)
	await step(0.35)
	check(one.skin.mood == &"dizzy", "a toss that prolongs the knockout also prolongs its expression")
	# An early wake can happen while still high above the ground.
	one.hurt.ko_left = 0.01
	await step(0.12)
	check(one.skin.mood == &"calm" and one.skin.feeling == &"queasy", "recovering shows the groggy face without a stale override")
	Overload.reset()
	_replay_face(other.skin)
	done()


func _replay_face(skin: AnimalSkin) -> void:
	var tape := ReplayTape.FaceStrip.new(skin, 2)
	skin.set_mood(&"wink", 1.0)
	skin._animate(0.0)
	skin._face.gaze = Vector2(0.6, 0.2)
	skin._blink = 0.0
	tape.record(0)
	skin.set_mood(&"roar", 0.2)
	skin._animate(0.0)
	skin._face.gaze = Vector2(-0.6, 0.4)
	skin._blink = 1.0
	tape.record(1)
	skin.feeling = &"smug"
	skin.set_mood(&"hurt", 0.35)
	skin._animate(0.1)
	skin._blink = 0.72
	skin._springs.active = false
	var teeth: float = skin._face.teeth
	var jaw: float = skin._shapes.jaw.value
	var glance := skin._next_glance
	tape.park()
	tape.show(0, 1, 0.5)
	skin._animate(2.0)
	check(skin._face.gaze.is_equal_approx(Vector2(0.0, 0.3)), "slow motion follows the recorded glance")
	check(skin._blink < 0.01 and skin._next_glance == glance, "playing the tape never invents an eye movement")
	check(is_equal_approx(skin._face.open, 0.5) and is_equal_approx(skin._shapes.jaw.value, 0.5), "the mouth and its blend shapes have the same timing")
	check(skin._springs.active and skin._face.right_lids != skin._face.lids, "the wink and ears are there even on a struggling machine")
	tape.resume()
	check(is_equal_approx(skin._mood_left, 0.25) and skin.mood == &"hurt" and skin.feeling == &"smug", "leaving the tape restores the live mood and its clock")
	check(is_equal_approx(skin._face.teeth, teeth) and is_equal_approx(skin._shapes.jaw.value, jaw) and skin._blink == 0.72, "the original expression returns without a jump")
	check(not skin._springs.active and not skin._on_tape, "the live detail budget returns")
	skin._springs.active = true
