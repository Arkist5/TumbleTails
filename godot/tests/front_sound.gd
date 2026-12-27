extends SceneTree
## Eight animals at once must sound like a fight and not like a drawer of cutlery.

const LENGTH := 35.0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var kit: RefCounted = load("res://tests/front_kit.gd").new(self, "sound")
	await kit.open_game()
	var main: Node = kit.main
	var mixer: Node = main.sound.mixer
	await kit.fight([0, 1], [2, 3, 4, 5, 6, 7], {wins = 9, level = 2}, true)
	var before: int = mixer.played
	var busiest := 0
	var worst := 0
	var second: Array[int] = []
	for tick in int(LENGTH * 60.0):
		await process_frame
		busiest = maxi(busiest, mixer.live())
		second.append(mixer.played)
		if second.size() > 60:
			worst = maxi(worst, mixer.played - second[-61])
	var rate: float = (mixer.played - before) / LENGTH
	var talk: Node = main.sound.announcer
	print("  %.1f sounds a second, busiest second %d, most at once %d, held back %d" % [rate, worst, busiest, mixer.dropped])
	print("  announcer: %d lines, %d cut short: %s" % [talk.said.size(), talk.cut, talk.said])
	kit.check(rate > 4.0, "the fight can be heard")
	kit.check(busiest <= 24, "never more than %d voices" % busiest)
	kit.check(worst <= 48, "no floods")
	kit.check(talk.said.size() >= 4 and talk.said.size() < LENGTH / 1.6, "the announcer speaks, but not all the time")
	kit.check(talk.cut <= talk.said.size() / 5 + 1, "and is rarely cut short")
	mixer.live()
	for burst in 40:
		mixer.play("punch_heavy", 1.0, &"impact", Vector3.ZERO)
	await kit.frames(2)
	kit.check(mixer.live(&"impact") <= 9, "forty punches in one tick are held to a few")
	await kit.finish()
